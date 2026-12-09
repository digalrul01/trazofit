import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/formatting/app_number_format.dart';
import '../../../../core/localization/app_translations.dart';
import '../../../../core/models/app_models.dart';
import '../../../../core/nutrition/barcode_cache_service.dart';
import '../../../../shared/widgets/app_components.dart';
import '../../data/local_food_catalog.dart';
import '../../data/nutrition_ocr_service.dart';
import '../../data/open_food_facts_service.dart';
import '../../../home/presentation/controllers/app_controller.dart';
import '../widgets/food_quality_card.dart';

/// Creates the default [MobileScannerController] configured for food barcodes.
MobileScannerController createFoodScannerController() {
  return MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    formats: const [
      BarcodeFormat.ean13,
      BarcodeFormat.ean8,
      BarcodeFormat.upcA,
      BarcodeFormat.upcE,
      BarcodeFormat.code128,
    ],
  );
}

class FoodScannerPage extends ConsumerStatefulWidget {
  const FoodScannerPage({
    super.key,
    this.rateOnly = false,
    this.returnProduct = false,
    this.scannerController,
    this.scannerBuilder,
    this.pickGalleryImageOverride,
  });

  final bool rateOnly;
  final bool returnProduct;
  final MobileScannerController? scannerController;
  final Widget Function(
    BuildContext context,
    MobileScannerController controller,
    Future<void> Function(BarcodeCapture) onDetect,
  )?
  scannerBuilder;
  final Future<String?> Function()? pickGalleryImageOverride;

  @override
  ConsumerState<FoodScannerPage> createState() => _FoodScannerPageState();
}

class _FoodScannerPageState extends ConsumerState<FoodScannerPage> {
  late final MobileScannerController _scanner;
  late final bool _ownsScannerController;
  bool _isHandlingBarcode = false;
  bool _lastLookupFailed = false;
  bool _didPauseScanner = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _ownsScannerController = widget.scannerController == null;
    _scanner = widget.scannerController ?? createFoodScannerController();
  }

  @override
  void dispose() {
    if (_ownsScannerController) {
      _scanner.dispose();
    }
    super.dispose();
  }

  Future<void> _safePauseScanner() async {
    if (!_scanner.value.isRunning) {
      _didPauseScanner = false;
      return;
    }
    try {
      await _scanner.pause();
      _didPauseScanner = true;
    } catch (_) {
      _didPauseScanner = false;
    }
  }

  Future<void> _safeResumeScanner() async {
    if (!mounted || !_didPauseScanner || _scanner.value.isRunning) {
      _didPauseScanner = false;
      return;
    }
    _didPauseScanner = false;
    try {
      await _scanner.start();
    } catch (_) {
      // Ignore camera lifecycle errors when headless or unavailable.
    }
  }

  @override
  Widget build(BuildContext context) {
    final tr = ref.watch(appTranslationsProvider);
    final scannerWidget = widget.scannerBuilder != null
        ? widget.scannerBuilder!(context, _scanner, _onDetect)
        : MobileScanner(controller: _scanner, onDetect: _onDetect);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (widget.returnProduct) {
              Navigator.of(context).pop();
            } else if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.nutrition);
            }
          },
        ),
        title: Text(
          widget.rateOnly
              ? tr.rateProduct
              : (tr.isEnglish ? 'Scan food' : 'Escanear alimento'),
        ),
        actions: [
          IconButton(
            key: const ValueKey('scan_from_gallery_appbar_button'),
            tooltip: tr.scanFromGalleryTooltip,
            onPressed: _isHandlingBarcode ? null : _scanFromGallery,
            icon: const Icon(Icons.photo_library_outlined),
          ),
        ],
      ),
      body: Stack(
        children: [
          scannerWidget,
          Positioned.fill(
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.58),
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.68),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Center(
            child: Container(
              width: 260,
              height: 180,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: _isHandlingBarcode
                      ? AppDecorations.accentInk(context)
                      : Colors.white,
                  width: 3,
                ),
              ),
            ),
          ),
          Positioned(
            left: AppSpacing.lg,
            right: AppSpacing.lg,
            bottom: AppSpacing.xl,
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(
                  color: AppDecorations.tokens(context).border,
                  width: 1,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.rateOnly ? tr.rateProduct : tr.pointAtBarcodeTitle,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    _message ??
                        (widget.rateOnly
                            ? tr.rateScannerHint
                            : tr.scannerLookupHint),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: _lastLookupFailed
                          ? AppColors.error
                          : Theme.of(context).colorScheme.onSurfaceVariant,
                      fontWeight: _lastLookupFailed || _isHandlingBarcode
                          ? FontWeight.w700
                          : null,
                    ),
                  ),
                  if (_isHandlingBarcode) ...[
                    const SizedBox(height: AppSpacing.md),
                    const LinearProgressIndicator(),
                  ],
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: [
                      TextButton.icon(
                        key: const ValueKey('scan_from_gallery_button'),
                        onPressed: _isHandlingBarcode ? null : _scanFromGallery,
                        icon: const Icon(Icons.photo_library_outlined),
                        label: Text(tr.galleryLabel),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          await context.push(AppRoutes.newFoodProduct);
                          if (mounted) {
                            setState(() {
                              _isHandlingBarcode = false;
                              _lastLookupFailed = false;
                              _message = null;
                            });
                            await _safeResumeScanner();
                          }
                        },
                        icon: const Icon(Icons.add_a_photo_outlined),
                        label: Text(tr.createManualFoodAction),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _scanFromGallery() async {
    if (_isHandlingBarcode) return;
    final tr = ref.read(appTranslationsProvider);
    String? pickedPath;
    try {
      if (widget.pickGalleryImageOverride != null) {
        pickedPath = await widget.pickGalleryImageOverride!();
      } else {
        final picked = await ImagePicker().pickImage(
          source: ImageSource.gallery,
        );
        pickedPath = picked?.path;
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(tr.imagePickFailedSnack)));
      return;
    }

    if (!mounted || pickedPath == null || pickedPath.trim().isEmpty) {
      return;
    }

    setState(() {
      _isHandlingBarcode = true;
      _lastLookupFailed = false;
      _message = tr.scanningGalleryImageNotice;
    });
    await _safePauseScanner();

    try {
      final capture = await _scanner.analyzeImage(
        pickedPath,
        formats: const [
          BarcodeFormat.ean13,
          BarcodeFormat.ean8,
          BarcodeFormat.upcA,
          BarcodeFormat.upcE,
          BarcodeFormat.code128,
        ],
      );
      if (!mounted) return;
      final hasBarcode =
          capture != null &&
          capture.barcodes.any((b) => (b.rawValue ?? '').trim().isNotEmpty);
      if (!hasBarcode) {
        setState(() {
          _isHandlingBarcode = false;
          _lastLookupFailed = true;
          _message = tr.barcodeNotFoundInImageNotice;
        });
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text(tr.barcodeNotFoundInImageNotice)),
          );
        await _safeResumeScanner();
        return;
      }

      _isHandlingBarcode = false;
      await _onDetect(capture);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isHandlingBarcode = false;
        _lastLookupFailed = true;
        _message = tr.barcodeNotFoundInImageNotice;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(tr.barcodeNotFoundInImageNotice)));
      await _safeResumeScanner();
    }
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_isHandlingBarcode) {
      return;
    }
    final barcode = capture.barcodes
        .map((item) => item.rawValue?.trim() ?? '')
        .where((value) => value.isNotEmpty)
        .firstOrNull;
    if (barcode == null) {
      return;
    }
    final tr = ref.read(appTranslationsProvider);
    setState(() {
      _isHandlingBarcode = true;
      _lastLookupFailed = false;
      _message = tr.lookingUpBarcode(barcode);
    });
    unawaited(HapticFeedback.selectionClick());
    await _safePauseScanner();
    try {
      final lookup = await ref
          .read(barcodeCacheServiceProvider)
          .lookupByBarcode(barcode);
      if (!mounted) return;
      final product = lookup?.product;
      if (lookup == null || product == null) {
        final notFoundMessage = tr.barcodeNotFoundNotice(barcode);
        setState(() {
          _isHandlingBarcode = false;
          _lastLookupFailed = true;
          _message = notFoundMessage;
        });
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(notFoundMessage)));
        await _safeResumeScanner();
        return;
      }

      unawaited(HapticFeedback.mediumImpact());
      if (widget.returnProduct) {
        Navigator.of(context).pop<FoodProduct>(product);
        return;
      }

      if (widget.rateOnly) {
        await _showRateProductSheet(lookup);
      } else {
        await context.push(AppRoutes.foodLog, extra: lookup);
      }

      if (!mounted) return;
      setState(() {
        _isHandlingBarcode = false;
        _lastLookupFailed = false;
        _message = null;
      });
      await _safeResumeScanner();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isHandlingBarcode = false;
        _lastLookupFailed = true;
        _message = tr.barcodeLookupErrorNotice;
      });
      await _safeResumeScanner();
    }
  }

  Future<void> _showRateProductSheet(BarcodeLookupResult lookup) async {
    final product = lookup.product;
    final theme = Theme.of(context);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: theme.scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (bottomContext) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.onSurfaceVariant.withValues(
                      alpha: 0.3,
                    ),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  _FoodImage(food: product, size: 56),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.name,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (product.brand.trim().isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            product.brand,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                        if (lookup.isFromCache) ...[
                          const SizedBox(height: 6),
                          _BarcodeCacheSourceBadge(
                            source: lookup.source,
                            isUserCorrected: lookup.isUserCorrected,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              FoodQualityCard(product: product),
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest.withValues(
                    alpha: 0.35,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _MacroInfoItem(
                      label: 'kcal',
                      value: '${product.caloriesPer100g.round()}',
                    ),
                    _MacroInfoItem(
                      label: context.tr.protein,
                      value:
                          '${formatLocaleDecimal(product.proteinPer100g, isEnglish: context.tr.isEnglish)}g',
                    ),
                    _MacroInfoItem(
                      label: context.tr.carbs,
                      value:
                          '${formatLocaleDecimal(product.carbsPer100g, isEnglish: context.tr.isEnglish)}g',
                    ),
                    _MacroInfoItem(
                      label: context.tr.fat,
                      value:
                          '${formatLocaleDecimal(product.fatPer100g, isEnglish: context.tr.isEnglish)}g',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(bottomContext).pop();
                        context.push(AppRoutes.foodLog, extra: lookup);
                      },
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(context.tr.addToDiary),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => Navigator.of(bottomContext).pop(),
                      icon: const Icon(Icons.qr_code_scanner, size: 18),
                      label: Text(context.tr.scanAnother),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );

    if (mounted) {
      setState(() {
        _isHandlingBarcode = false;
        _lastLookupFailed = false;
        _message = null;
      });
      await _safeResumeScanner();
    }
  }
}

class FoodSearchPage extends ConsumerStatefulWidget {
  const FoodSearchPage({super.key});

  @override
  ConsumerState<FoodSearchPage> createState() => _FoodSearchPageState();
}

class _FoodSearchPageState extends ConsumerState<FoodSearchPage> {
  final _search = TextEditingController();
  Timer? _debounce;
  List<FoodProduct> _results = const [];
  final Map<String, BarcodeLookupResult> _barcodeLookupById = {};
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(trazofitControllerProvider);
    final query = _search.text.trim().toLowerCase();
    final customFoods = state.customFoods.where((food) {
      if (query.isEmpty) {
        return true;
      }
      return food.name.toLowerCase().contains(query) ||
          food.brand.toLowerCase().contains(query);
    }).toList();
    final localFoods = LocalFoodCatalog.search(_search.text).where((food) {
      return !customFoods.any((custom) => custom.id == food.id) &&
          !_results.any((remote) => remote.id == food.id);
    }).toList();
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AppRoutes.nutrition),
        ),
        title: const Text('Buscar alimento'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            TextField(
              controller: _search,
              autofocus: true,
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                labelText: 'Nombre del alimento',
              ),
              onChanged: _onQueryChanged,
              onSubmitted: _searchNow,
            ),
            const SizedBox(height: AppSpacing.lg),
            OutlinedButton.icon(
              onPressed: () => context.push(AppRoutes.newFoodProduct),
              icon: const Icon(Icons.add_a_photo_outlined),
              label: const Text('Crear producto con cámara'),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (customFoods.isNotEmpty) ...[
              const AppSectionHeader(title: 'Mis productos'),
              const SizedBox(height: AppSpacing.sm),
              ...customFoods.take(8).map(_FoodResultTile.new),
              const SizedBox(height: AppSpacing.lg),
            ],
            if (state.favoriteFoods.isNotEmpty) ...[
              const AppSectionHeader(title: 'Favoritos'),
              const SizedBox(height: AppSpacing.sm),
              ...state.favoriteFoods.take(5).map(_FoodResultTile.new),
              const SizedBox(height: AppSpacing.lg),
            ],
            if (state.recentFoods.isNotEmpty) ...[
              const AppSectionHeader(title: 'Recientes'),
              const SizedBox(height: AppSpacing.sm),
              ...state.recentFoods.take(5).map(_FoodResultTile.new),
              const SizedBox(height: AppSpacing.lg),
            ],
            if (_loading) const LinearProgressIndicator(),
            if (_error != null)
              _OfflineSearchNotice(
                message: _error!,
                onCreateStandard: () => _showStandardFoodSheet(),
              ),
            if (localFoods.isNotEmpty) ...[
              const AppSectionHeader(
                title: 'Alimentos frecuentes',
                subtitle: 'Valores medios para registrar rápido sin conexión.',
              ),
              const SizedBox(height: AppSpacing.sm),
              ...localFoods.take(10).map(_FoodResultTile.new),
              const SizedBox(height: AppSpacing.lg),
            ],
            if (!_loading &&
                _results.isEmpty &&
                customFoods.isEmpty &&
                localFoods.isEmpty &&
                _error == null &&
                query.length >= 2)
              EmptyState(
                title: 'No aparece ese alimento',
                message:
                    'Puedes crear una estimación rápida por categoría o usar dos fotos de la etiqueta.',
                action: Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  alignment: WrapAlignment.center,
                  children: [
                    FilledButton.icon(
                      onPressed: _showStandardFoodSheet,
                      icon: const Icon(Icons.auto_awesome),
                      label: const Text('Usar estándar'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => context.push(AppRoutes.newFoodProduct),
                      icon: const Icon(Icons.add_a_photo_outlined),
                      label: const Text('Con cámara'),
                    ),
                  ],
                ),
              ),
            if (_results.isNotEmpty) ...[
              const AppSectionHeader(title: 'Resultados'),
              const SizedBox(height: AppSpacing.sm),
              ..._results.map(
                (item) => _FoodResultTile(
                  item,
                  lookupResult: _barcodeLookupById[item.id],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 420), () {
      _searchNow(value);
    });
  }

  Future<void> _searchNow(String query) async {
    final clean = query.trim();
    if (clean.length < 2) {
      setState(() {
        _results = const [];
        _error = null;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (isLikelyBarcode(clean)) {
        final lookup = await ref
            .read(barcodeCacheServiceProvider)
            .lookupByBarcode(clean);
        if (!mounted) return;
        if (lookup != null) {
          setState(() {
            _barcodeLookupById[lookup.product.id] = lookup;
            _results = [lookup.product];
            _loading = false;
          });
          return;
        }
      }
      final results = await ref
          .read(foodApiServiceProvider)
          .searchByName(clean);
      if (!mounted) return;
      setState(() {
        _results = results;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _results = const [];
        _error =
            'No hay conexión con la base externa. Puedes usar alimentos frecuentes o crear una estimación estándar.';
      });
    }
  }

  Future<void> _showStandardFoodSheet() async {
    final query = _search.text.trim();
    final product = await showModalBottomSheet<FoodProduct>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.xl,
            ),
            children: [
              Text(
                'Crear con valores estándar',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Elige la categoría más parecida. Luego podrás ajustar gramos y guardar el alimento.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.md),
              ...LocalFoodCatalog.categories.map(
                (category) => Card(
                  child: ListTile(
                    title: Text(category.label),
                    subtitle: Text(
                      '${category.caloriesPer100g.round()} kcal · P ${formatLocaleDecimal(category.proteinPer100g, isEnglish: context.tr.isEnglish)} · C ${formatLocaleDecimal(category.carbsPer100g, isEnglish: context.tr.isEnglish)} · G ${formatLocaleDecimal(category.fatPer100g, isEnglish: context.tr.isEnglish)} / 100 g',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.of(context).pop(
                        LocalFoodCatalog.standardProductFor(
                          name: query,
                          category: category,
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );

    if (product == null) {
      return;
    }
    final saved = await ref
        .read(trazofitControllerProvider.notifier)
        .saveCustomFood(product);
    if (mounted) {
      context.push(AppRoutes.foodLog, extra: saved);
    }
  }
}

class _OfflineSearchNotice extends StatelessWidget {
  const _OfflineSearchNotice({
    required this.message,
    required this.onCreateStandard,
  });

  final String message;
  final VoidCallback onCreateStandard;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppDecorations.accentInk(context).withValues(alpha: 0.08),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.wifi_off_outlined,
              color: AppDecorations.accentInk(context),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Usando modo rápido',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(message, style: Theme.of(context).textTheme.bodyMedium),
                  const SizedBox(height: AppSpacing.sm),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: onCreateStandard,
                      icon: const Icon(Icons.auto_awesome),
                      label: const Text('Crear estimación'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CreateFoodProductPage extends ConsumerStatefulWidget {
  const CreateFoodProductPage({super.key, this.pickImageOverride});

  final Future<String?> Function({
    required bool front,
    required ImageSource source,
  })?
  pickImageOverride;

  @override
  ConsumerState<CreateFoodProductPage> createState() =>
      _CreateFoodProductPageState();
}

class _CreateFoodProductPageState extends ConsumerState<CreateFoodProductPage> {
  final _picker = ImagePicker();
  final _name = TextEditingController();
  final _brand = TextEditingController();
  final _serving = TextEditingController(text: '100');
  final _calories = TextEditingController();
  final _fat = TextEditingController();
  final _carbs = TextEditingController();
  final _sugars = TextEditingController();
  final _fiber = TextEditingController();
  final _protein = TextEditingController();
  final _salt = TextEditingController();
  final _sodium = TextEditingController();
  String _frontImagePath = '';
  String _nutritionImagePath = '';
  bool _extracting = false;

  @override
  void dispose() {
    _name.dispose();
    _brand.dispose();
    _serving.dispose();
    _calories.dispose();
    _fat.dispose();
    _carbs.dispose();
    _sugars.dispose();
    _fiber.dispose();
    _protein.dispose();
    _salt.dispose();
    _sodium.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final canExtract =
        _frontImagePath.isNotEmpty && _nutritionImagePath.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AppRoutes.nutrition),
        ),
        title: Text(tr.newProductTitle),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            AppSectionHeader(
              title: tr.myProductsHeader,
              subtitle: tr.newProductSubtitle,
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: _PhotoCaptureCard(
                    key: const ValueKey('create_product_front_card'),
                    title: tr.frontLabelTitle,
                    subtitle: tr.frontLabelSubtitle,
                    changeLabel: tr.changePhotoBadge,
                    imagePath: _frontImagePath,
                    onTap: () => _pickImage(front: true),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _PhotoCaptureCard(
                    key: const ValueKey('create_product_nutrition_card'),
                    title: tr.nutritionLabelTitle,
                    subtitle: tr.nutritionLabelSubtitle,
                    changeLabel: tr.changePhotoBadge,
                    imagePath: _nutritionImagePath,
                    onTap: () => _pickImage(front: false),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton.icon(
              key: const ValueKey('extract_product_data_button'),
              onPressed: canExtract && !_extracting ? _extractFromImages : null,
              icon: _extracting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.document_scanner_outlined),
              label: Text(
                _extracting ? tr.readingLabelBtn : tr.extractDataBtn,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            AppTextField(controller: _name, label: tr.productNameFieldLabel),
            const SizedBox(height: AppSpacing.md),
            AppTextField(controller: _brand, label: tr.brandFieldLabel),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _serving,
              label: tr.servingGramsFieldLabel,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: AppSpacing.xl),
            Text(
              tr.valuesPer100gTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            _MacroFieldGrid(
              isEnglish: tr.isEnglish,
              fields: [
                _MacroFieldData('kcal', _calories),
                _MacroFieldData(tr.fat, _fat),
                _MacroFieldData(tr.carbs, _carbs),
                _MacroFieldData(tr.sugarsLabel, _sugars),
                _MacroFieldData(tr.fiberLabel, _fiber),
                _MacroFieldData(tr.protein, _protein),
                _MacroFieldData(tr.saltLabel, _salt),
                _MacroFieldData(tr.sodiumLabel, _sodium),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _saveProduct,
                icon: const Icon(Icons.check),
                label: Text(tr.saveAndLogBtn),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImage({required bool front}) async {
    final source = await _showImageSourceSheet();
    if (source == null || !mounted) {
      return;
    }

    try {
      String? pickedPath;
      if (widget.pickImageOverride != null) {
        pickedPath = await widget.pickImageOverride!(
          front: front,
          source: source,
        );
      } else {
        final picked = await _picker.pickImage(
          source: source,
          imageQuality: 88,
          maxWidth: 1600,
        );
        pickedPath = picked?.path;
      }

      if (pickedPath == null || pickedPath.trim().isEmpty || !mounted) {
        return;
      }

      var resolvedPath = pickedPath;
      if (widget.pickImageOverride == null) {
        final directory = await getApplicationDocumentsDirectory();
        final prefix = front ? 'front' : 'nutrition';
        final saved = await File(pickedPath).copy(
          '${directory.path}/trazofit_food_${prefix}_${DateTime.now().microsecondsSinceEpoch}.jpg',
        );
        resolvedPath = saved.path;
      }

      if (!mounted) return;
      setState(() {
        if (front) {
          _frontImagePath = resolvedPath;
        } else {
          _nutritionImagePath = resolvedPath;
        }
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr.imagePickFailedSnack)),
      );
    }
  }

  Future<ImageSource?> _showImageSourceSheet() {
    return showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        final tr = ctx.tr;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.xs,
                    AppSpacing.lg,
                    AppSpacing.sm,
                  ),
                  child: Text(
                    tr.chooseImageSourceTitle,
                    style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                ListTile(
                  key: const ValueKey('pick_image_camera_option'),
                  leading: const Icon(Icons.camera_alt_outlined),
                  title: Text(tr.cameraLabel),
                  onTap: () => Navigator.of(ctx).pop(ImageSource.camera),
                ),
                ListTile(
                  key: const ValueKey('pick_image_gallery_option'),
                  leading: const Icon(Icons.photo_library_outlined),
                  title: Text(tr.galleryLabel),
                  onTap: () => Navigator.of(ctx).pop(ImageSource.gallery),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _extractFromImages() async {
    setState(() => _extracting = true);
    try {
      final draft = await ref
          .read(nutritionOcrServiceProvider)
          .extractDraft(
            frontImagePath: _frontImagePath,
            nutritionImagePath: _nutritionImagePath,
          );
      final hasAnyExtracted =
          draft.name.trim().isNotEmpty ||
          draft.brand.trim().isNotEmpty ||
          draft.calories > 0 ||
          draft.proteinG > 0 ||
          draft.carbsG > 0 ||
          draft.fatG > 0 ||
          draft.sugarsG > 0 ||
          draft.fiberG > 0 ||
          draft.saltG > 0 ||
          draft.sodiumG > 0;

      if (!hasAnyExtracted) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr.ocrNoDataReadableSnack)),
        );
        return;
      }

      _applyDraft(draft);
      unawaited(HapticFeedback.selectionClick());
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr.ocrReadFailedSnack)),
      );
    } finally {
      if (mounted) {
        setState(() => _extracting = false);
      }
    }
  }

  void _applyDraft(NutritionOcrDraft draft) {
    setState(() {
      if (_name.text.trim().isEmpty) _name.text = draft.name;
      if (_brand.text.trim().isEmpty) _brand.text = draft.brand;
      _setIfPositive(_serving, draft.servingQuantityG);
      _setIfPositive(_calories, draft.calories);
      _setIfPositive(_fat, draft.fatG);
      _setIfPositive(_carbs, draft.carbsG);
      _setIfPositive(_sugars, draft.sugarsG);
      _setIfPositive(_fiber, draft.fiberG);
      _setIfPositive(_protein, draft.proteinG);
      _setIfPositive(_salt, draft.saltG);
      _setIfPositive(_sodium, draft.sodiumG);
    });
  }

  void _setIfPositive(TextEditingController controller, double value) {
    if (value > 0) {
      controller.text = value.toStringAsFixed(value % 1 == 0 ? 0 : 1);
    }
  }

  Future<void> _saveProduct() async {
    final name = _name.text.trim();
    if (name.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr.invalidProductNameSnack)),
      );
      return;
    }

    final serving = _number(_serving.text, fallback: 100);
    final product = FoodProduct(
      id: 'custom-${DateTime.now().microsecondsSinceEpoch}',
      barcode: '',
      name: name,
      brand: _brand.text.trim(),
      imageUrl: '',
      caloriesPer100g: _number(_calories.text),
      proteinPer100g: _number(_protein.text),
      carbsPer100g: _number(_carbs.text),
      fatPer100g: _number(_fat.text),
      servingQuantityG: serving <= 0 ? 100 : serving,
      servingLabel: '${(serving <= 0 ? 100 : serving).toStringAsFixed(0)} g',
      sugarsPer100g: _optionalNumber(_sugars.text),
      fiberPer100g: _number(_fiber.text),
      saltPer100g: _optionalNumber(_salt.text),
      sodiumPer100g: _number(_sodium.text),
      isUserCreated: true,
      localFrontImagePath: _frontImagePath,
      localNutritionImagePath: _nutritionImagePath,
    );
    final saved = await ref
        .read(trazofitControllerProvider.notifier)
        .saveCustomFood(product);
    await HapticFeedback.mediumImpact();
    if (mounted) {
      context.go(AppRoutes.foodLog, extra: saved);
    }
  }

  double _number(String value, {double fallback = 0}) {
    return double.tryParse(value.trim().replaceAll(',', '.')) ?? fallback;
  }

  double? _optionalNumber(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    return double.tryParse(trimmed.replaceAll(',', '.'));
  }
}

class _PhotoCaptureCard extends StatelessWidget {
  const _PhotoCaptureCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.changeLabel,
    required this.imagePath,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String changeLabel;
  final String imagePath;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: Ink(
        height: 152,
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: AppDecorations.subtleBox(context, radius: AppRadius.lg),
        child: imagePath.isNotEmpty
            ? Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: Image.file(
                      File(imagePath),
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.photo_outlined,
                              color: AppDecorations.accentInk(context),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 6,
                    bottom: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AppDecorations.tokens(context).border,
                        ),
                      ),
                      child: Text(
                        changeLabel,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.add_a_photo_outlined,
                    color: AppDecorations.accentInk(context),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _MacroFieldData {
  const _MacroFieldData(this.label, this.controller);

  final String label;
  final TextEditingController controller;
}

class _MacroFieldGrid extends StatelessWidget {
  const _MacroFieldGrid({required this.fields, required this.isEnglish});

  final List<_MacroFieldData> fields;
  final bool isEnglish;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: fields.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisExtent: 76,
        crossAxisSpacing: AppSpacing.sm,
        mainAxisSpacing: AppSpacing.sm,
      ),
      itemBuilder: (context, index) {
        final field = fields[index];
        return TextField(
          controller: field.controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: field.label,
            hintText: isEnglish ? '0.0' : '0,0',
          ),
        );
      },
    );
  }
}

class FoodLogEditorPage extends ConsumerStatefulWidget {
  const FoodLogEditorPage({
    super.key,
    required this.product,
    this.initialMealType,
    this.initialDate,
    this.barcodeSource,
    this.isUserCorrected = false,
  });

  final FoodProduct? product;
  final MealType? initialMealType;
  final DateTime? initialDate;
  final BarcodeProductSource? barcodeSource;
  final bool isUserCorrected;

  @override
  ConsumerState<FoodLogEditorPage> createState() => _FoodLogEditorPageState();
}

class _FoodLogEditorPageState extends ConsumerState<FoodLogEditorPage> {
  final _grams = TextEditingController();
  final _gramsFocusNode = FocusNode();
  final _servings = TextEditingController(text: '1');
  final _nameCtrl = TextEditingController();
  final _calPer100 = TextEditingController();
  final _protPer100 = TextEditingController();
  final _carbsPer100 = TextEditingController();
  final _fatPer100 = TextEditingController();

  late MealType _mealType;
  late DateTime _loggedDate;
  bool _editNutriments = false;
  BarcodeProductSource? _barcodeSource;
  bool _isUserCorrected = false;
  bool _savingCache = false;
  String _baselineName = '';
  String _baselineCal = '';
  String _baselineProt = '';
  String _baselineCarbs = '';
  String _baselineFat = '';

  FoodProduct get product => widget.product!;

  @override
  void initState() {
    super.initState();
    _mealType = widget.initialMealType ?? MealType.lunch;
    _loggedDate = widget.initialDate ?? DateTime.now();
    _barcodeSource = widget.barcodeSource;
    _isUserCorrected = widget.isUserCorrected;
    final p = widget.product;
    final serving = p?.servingQuantityG ?? 100;
    final isEnglish = ref.read(appTranslationsProvider).isEnglish;
    _grams.text = formatCompactLocaleNumber(serving, isEnglish: isEnglish);

    if (p != null) {
      _nameCtrl.text = p.name;
      _calPer100.text = formatLocaleDecimal(
        p.caloriesPer100g,
        decimals: 0,
        isEnglish: isEnglish,
      );
      _protPer100.text = formatLocaleDecimal(
        p.proteinPer100g,
        isEnglish: isEnglish,
      );
      _carbsPer100.text = formatLocaleDecimal(
        p.carbsPer100g,
        isEnglish: isEnglish,
      );
      _fatPer100.text = formatLocaleDecimal(p.fatPer100g, isEnglish: isEnglish);
      _syncBaselines();
      // Si faltan macros o son 0 en Open Food Facts, activar edición por defecto
      if (p.caloriesPer100g == 0 && p.proteinPer100g == 0) {
        _editNutriments = true;
      }
    }
  }

  void _syncBaselines() {
    _baselineName = _nameCtrl.text.trim();
    _baselineCal = _calPer100.text.trim();
    _baselineProt = _protPer100.text.trim();
    _baselineCarbs = _carbsPer100.text.trim();
    _baselineFat = _fatPer100.text.trim();
  }

  bool get _hasPendingCacheEdits {
    return _nameCtrl.text.trim() != _baselineName ||
        _calPer100.text.trim() != _baselineCal ||
        _protPer100.text.trim() != _baselineProt ||
        _carbsPer100.text.trim() != _baselineCarbs ||
        _fatPer100.text.trim() != _baselineFat;
  }

  FoodProduct _buildEffectiveProduct(FoodProduct base) {
    final calPer100 =
        double.tryParse(_calPer100.text.replaceAll(',', '.')) ??
        base.caloriesPer100g;
    final protPer100 =
        double.tryParse(_protPer100.text.replaceAll(',', '.')) ??
        base.proteinPer100g;
    final carbsPer100 =
        double.tryParse(_carbsPer100.text.replaceAll(',', '.')) ??
        base.carbsPer100g;
    final fatPer100 =
        double.tryParse(_fatPer100.text.replaceAll(',', '.')) ??
        base.fatPer100g;
    final editedName = _nameCtrl.text.trim();
    return FoodProduct(
      id: base.id,
      barcode: base.barcode,
      name: editedName.isEmpty ? base.name : editedName,
      brand: base.brand,
      imageUrl: base.imageUrl,
      caloriesPer100g: max<double>(0, calPer100),
      proteinPer100g: max<double>(0, protPer100),
      carbsPer100g: max<double>(0, carbsPer100),
      fatPer100g: max<double>(0, fatPer100),
      servingQuantityG: base.servingQuantityG,
      servingLabel: base.servingLabel,
      sugarsPer100g: base.sugarsPer100g,
      fiberPer100g: base.fiberPer100g,
      saltPer100g: base.saltPer100g,
      sodiumPer100g: base.sodiumPer100g,
      isUserCreated: _hasPendingCacheEdits ? true : base.isUserCreated,
      localFrontImagePath: base.localFrontImagePath,
      localNutritionImagePath: base.localNutritionImagePath,
      novaGroup: base.novaGroup,
      nutriscoreGrade: base.nutriscoreGrade,
      nutriscoreScore: base.nutriscoreScore,
      additivesCount: base.additivesCount,
      saturatedFatPer100g: base.saturatedFatPer100g,
    );
  }

  Future<void> _saveBarcodeCacheCorrection(FoodProduct base) async {
    if (!base.hasBarcode || _savingCache) {
      return;
    }
    setState(() => _savingCache = true);
    final updated = _buildEffectiveProduct(base);
    final syncedRemote = await ref
        .read(barcodeCacheServiceProvider)
        .saveCorrectedProduct(updated, isUserCorrected: true);
    if (!mounted) return;
    setState(() {
      _savingCache = false;
      _barcodeSource = syncedRemote
          ? BarcodeProductSource.supabaseCache
          : BarcodeProductSource.localCache;
      _isUserCorrected = true;
      _syncBaselines();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          syncedRemote
              ? context.tr.barcodeCacheUpdatedSnack
              : context.tr.barcodeCacheSavedLocalOnlySnack,
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  void dispose() {
    _grams.dispose();
    _gramsFocusNode.dispose();
    _servings.dispose();
    _nameCtrl.dispose();
    _calPer100.dispose();
    _protPer100.dispose();
    _carbsPer100.dispose();
    _fatPer100.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    if (product == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Registrar alimento')),
        body: const EmptyState(
          title: 'Alimento no disponible',
          message: 'Vuelve a escanear o buscar el alimento.',
        ),
      );
    }

    final grams = _currentGrams();
    final servings = grams / max(1, product.servingQuantityG);
    final factor = grams / 100;
    final calPer100 =
        double.tryParse(_calPer100.text.replaceAll(',', '.')) ??
        product.caloriesPer100g;
    final protPer100 =
        double.tryParse(_protPer100.text.replaceAll(',', '.')) ??
        product.proteinPer100g;
    final carbsPer100 =
        double.tryParse(_carbsPer100.text.replaceAll(',', '.')) ??
        product.carbsPer100g;
    final fatPer100 =
        double.tryParse(_fatPer100.text.replaceAll(',', '.')) ??
        product.fatPer100g;
    final calories = calPer100 * factor;
    final protein = protPer100 * factor;
    final carbs = carbsPer100 * factor;
    final fat = fatPer100 * factor;
    final isFavorite = ref
        .watch(trazofitControllerProvider)
        .favoriteFoods
        .any((food) => food.id == product.id);

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.darkSurface : Colors.white;
    final cardBorder = isDark ? AppColors.darkBorder : AppColors.ink;
    final trackBg = AppDecorations.progressTrack(context);

    final dailyGoal = ref.watch(trazofitControllerProvider).nutritionGoal;
    final goalCal = dailyGoal.calories > 0 ? dailyGoal.calories : 2000.0;
    final goalProt = dailyGoal.proteinG > 0
        ? dailyGoal.proteinG.toDouble()
        : 120.0;
    final goalCarbs = dailyGoal.carbsG > 0
        ? dailyGoal.carbsG.toDouble()
        : 250.0;
    final goalFat = dailyGoal.fatG > 0 ? dailyGoal.fatG.toDouble() : 65.0;

    final calRatio = (calories / goalCal).clamp(0.0, 1.0);
    final protRatio = (protein / goalProt).clamp(0.0, 1.0);
    final carbsRatio = (carbs / goalCarbs).clamp(0.0, 1.0);
    final fatRatio = (fat / goalFat).clamp(0.0, 1.0);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AppRoutes.nutrition),
        ),
        title: Text(
          context.tr.isEnglish ? 'Log food' : 'Registrar alimento',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: isFavorite
                ? context.tr.removeFavoriteTooltip
                : context.tr.saveFavoriteTooltip,
            onPressed: () async {
              await HapticFeedback.selectionClick();
              await ref
                  .read(trazofitControllerProvider.notifier)
                  .toggleFavoriteFood(product);
            },
            icon: Icon(isFavorite ? Icons.star : Icons.star_border),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            // Cabecera limpia con imagen, nombre y macros por 100g
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _FoodImage(food: product, size: 76),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _nameCtrl.text.trim().isEmpty
                            ? product.name
                            : _nameCtrl.text.trim(),
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      if (product.brand.trim().isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          product.brand,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Text(
                        '${calPer100.round()} kcal · P ${formatLocaleDecimal(protPer100, isEnglish: context.tr.isEnglish)} · C ${formatLocaleDecimal(carbsPer100, isEnglish: context.tr.isEnglish)} · G ${formatLocaleDecimal(fatPer100, isEnglish: context.tr.isEnglish)} / 100 g',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurfaceVariant,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      if (_barcodeSource ==
                              BarcodeProductSource.supabaseCache ||
                          _barcodeSource ==
                              BarcodeProductSource.localCache) ...[
                        const SizedBox(height: 6),
                        _BarcodeCacheSourceBadge(
                          source: _barcodeSource!,
                          isUserCorrected: _isUserCorrected,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),

            // Selector de cantidad: Stepper [- 1 +] y Badge editable [490 g]
            Row(
              children: [
                // Stepper pill [- 1 +]
                Container(
                  decoration: BoxDecoration(
                    color: trackBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: cardBorder, width: 1),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 2,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_rounded, size: 18),
                        splashRadius: 18,
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          _decrementServings();
                        },
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          formatCompactLocaleNumber(
                            _servingsCount,
                            isEnglish: context.tr.isEnglish,
                          ),
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_rounded, size: 18),
                        splashRadius: 18,
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          _incrementServings();
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),

                // Badge editable con los gramos (ej. 100 g)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _gramsFocusNode.requestFocus(),
                    child: Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: trackBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: cardBorder, width: 1),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          ConstrainedBox(
                            constraints: const BoxConstraints(
                              minWidth: 32,
                              maxWidth: 110,
                            ),
                            child: IntrinsicWidth(
                              child: TextField(
                                key: const ValueKey('food_editor_grams_field'),
                                controller: _grams,
                                focusNode: _gramsFocusNode,
                                enableInteractiveSelection: false,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                textAlign: TextAlign.center,
                                textAlignVertical: TextAlignVertical.center,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                  color: theme.colorScheme.onSurface,
                                ),
                                decoration: const InputDecoration(
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  disabledBorder: InputBorder.none,
                                  filled: false,
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(
                                    vertical: 10,
                                    horizontal: 2,
                                  ),
                                ),
                                onChanged: (val) {
                                  final g =
                                      double.tryParse(
                                        val.replaceAll(',', '.'),
                                      ) ??
                                      0;
                                  final servingG = max(
                                    1.0,
                                    product.servingQuantityG,
                                  );
                                  final s = g / servingG;
                                  final isEnglish = ref
                                      .read(appTranslationsProvider)
                                      .isEnglish;
                                  _servings.text = formatCompactLocaleNumber(
                                    s,
                                    isEnglish: isEnglish,
                                  );
                                  setState(() {});
                                },
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'g',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),

            // Chips rápidos de cantidad
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                _QuickAmount(label: '100 g', onTap: () => _setGrams(100)),
                Builder(
                  builder: (context) {
                    final localizedServing = formatServingLabel(
                      product.servingLabel,
                      fallbackGrams: product.servingQuantityG,
                      isEnglish: context.tr.isEnglish,
                    );
                    if (localizedServing.toLowerCase().replaceAll(' ', '') ==
                        '100g') {
                      return const SizedBox.shrink();
                    }
                    return _QuickAmount(
                      label: localizedServing,
                      onTap: () => _setGrams(product.servingQuantityG),
                    );
                  },
                ),
                _QuickAmount(label: '200 g', onTap: () => _setGrams(200)),
              ],
            ),
            const SizedBox(height: AppSpacing.md),

            // Tarjeta de Calidad Nutricional
            FoodQualityCard(product: product),
            const SizedBox(height: AppSpacing.lg),

            // Selector de Comida
            Text(
              context.tr.isEnglish ? 'Meal' : 'Comida',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w800,
                fontSize: 15,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: MealTypeLabel.inDayOrder.map((meal) {
                final isSelected = _mealType == meal;
                final t = AppDecorations.tokens(context);
                return ChoiceChip(
                  label: Text(context.tr.mealTypeName(meal)),
                  selected: isSelected,
                  showCheckmark: false,
                  backgroundColor: t.surface,
                  selectedColor: t.limeFill,
                  side: BorderSide(
                    color: isSelected ? t.limeFill : t.border,
                    width: 1.0,
                  ),
                  labelStyle: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w700,
                    color: isSelected ? t.onLime : t.textPrimary,
                  ),
                  onSelected: (_) => setState(() => _mealType = meal),
                );
              }).toList(),
            ),
            const SizedBox(height: AppSpacing.lg),

            // Bloque "Macronutrientes" estilo Micron
            Text(
              context.tr.macronutrients,
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w800,
                fontSize: 16,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),

            // Tarjeta superior a ancho completo para las Calorías
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: cardBorder, width: 1),
                boxShadow: isDark
                    ? []
                    : [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${calories.round()} kcal',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          context.tr.calories,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 54,
                    height: 54,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 50,
                          height: 50,
                          child: CircularProgressIndicator(
                            value: calRatio,
                            strokeWidth: 5,
                            strokeCap: StrokeCap.round,
                            backgroundColor: trackBg,
                            color: AppDecorations.accentInk(context),
                          ),
                        ),
                        Icon(
                          Icons.local_fire_department_rounded,
                          color: AppDecorations.accentInk(context),
                          size: 22,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // Fila de 3 tarjetas tipo Bento de igual tamaño
            Row(
              children: [
                Expanded(
                  child: _BentoMacroCard(
                    title: context.tr.protein,
                    amountG: protein,
                    ratio: protRatio,
                    color: AppDecorations.tokens(context).carbs,
                    isDark: isDark,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _BentoMacroCard(
                    title: context.tr.carbohydrates,
                    amountG: carbs,
                    ratio: carbsRatio,
                    color: AppDecorations.tokens(context).fat,
                    isDark: isDark,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _BentoMacroCard(
                    title: context.tr.fat,
                    amountG: fat,
                    ratio: fatRatio,
                    color: AppDecorations.tokens(context).carbs,
                    isDark: isDark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),

            // Opción de ajustar valores por cada 100g (inspirado en OpenNutriTracker)
            Row(
              children: [
                if (product.caloriesPer100g == 0 && product.proteinPer100g == 0)
                  Expanded(
                    child: Text(
                      context.tr.incompleteOpenFoodFactsHint,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.warning,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  )
                else
                  const Spacer(),
                TextButton.icon(
                  onPressed: () =>
                      setState(() => _editNutriments = !_editNutriments),
                  icon: Icon(
                    _editNutriments ? Icons.check : Icons.tune_rounded,
                    size: 16,
                  ),
                  label: Text(
                    _editNutriments
                        ? context.tr.done
                        : context.tr.adjustValuesPer100g,
                  ),
                ),
              ],
            ),
            if (_editNutriments) ...[
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.darkSurface
                      : AppColors.lightSurface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: isDark
                        ? AppColors.darkBorder
                        : AppColors.lightBorder,
                    width: 1.5,
                  ),
                  boxShadow: isDark
                      ? const []
                      : const [
                          BoxShadow(
                            color: AppColors.lightBorder,
                            offset: Offset(2, 2),
                          ),
                        ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr.editProductAndMacrosTitle,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _nameCtrl,
                      decoration: InputDecoration(
                        labelText: context.tr.productNameLabel,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _calPer100,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Kcal / 100g',
                              hintText: context.tr.isEnglish ? '0.0' : '0,0',
                              suffixText: 'kcal',
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: TextField(
                            controller: _protPer100,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: context.tr.protein,
                              hintText: context.tr.isEnglish ? '0.0' : '0,0',
                              suffixText: 'g',
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _carbsPer100,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: context.tr.carbs,
                              hintText: context.tr.isEnglish ? '0.0' : '0,0',
                              suffixText: 'g',
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: TextField(
                            controller: _fatPer100,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: context.tr.fat,
                              hintText: context.tr.isEnglish ? '0.0' : '0,0',
                              suffixText: 'g',
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                      ],
                    ),
                    if (product.hasBarcode) ...[
                      const SizedBox(height: AppSpacing.md),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _savingCache
                              ? null
                              : () => _saveBarcodeCacheCorrection(product),
                          icon: _savingCache
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(
                                  Icons.cloud_upload_outlined,
                                  size: 18,
                                ),
                          label: Text(context.tr.updateBarcodeCacheAction),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: _hasPendingCacheEdits
                                ? AppDecorations.accentInk(context)
                                : null,
                            foregroundColor: _hasPendingCacheEdits
                                ? AppDecorations.onLime(context)
                                : null,
                            side: const BorderSide(
                              color: AppColors.lightBorder,
                              width: 1.5,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            const SizedBox(height: AppSpacing.xl),

            // Botón inferior de confirmación tipo píldora de alto contraste
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton.icon(
                onPressed: grams <= 0
                    ? null
                    : () async {
                        await HapticFeedback.mediumImpact();
                        final effectiveProduct = _buildEffectiveProduct(
                          product,
                        );
                        if (product.hasBarcode && _hasPendingCacheEdits) {
                          unawaited(
                            ref
                                .read(barcodeCacheServiceProvider)
                                .saveCorrectedProduct(
                                  effectiveProduct,
                                  isUserCorrected: true,
                                ),
                          );
                        }
                        await ref
                            .read(trazofitControllerProvider.notifier)
                            .logFood(
                              product: effectiveProduct,
                              mealType: _mealType,
                              quantityGrams: grams,
                              servings: servings,
                              loggedAt: _loggedDate,
                              customCalories: calories,
                              customProtein: protein,
                              customCarbs: carbs,
                              customFat: fat,
                            );
                        if (context.mounted) {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go(AppRoutes.nutrition);
                          }
                        }
                      },
                icon: const Icon(Icons.check, size: 20),
                label: Text(
                  context.tr.isEnglish
                      ? 'Add to ${context.tr.mealTypeName(_mealType)}'
                      : 'Añadir a ${context.tr.mealTypeName(_mealType)}',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                style: FilledButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  double get _servingsCount {
    final s = double.tryParse(_servings.text.replaceAll(',', '.')) ?? 1.0;
    return s > 0 ? s : 1.0;
  }

  void _decrementServings() {
    final servingG = max(1.0, product.servingQuantityG);
    final current = _servingsCount;
    final next = current > 1.0 ? current - 1.0 : (current > 0.5 ? 0.5 : 0.5);
    final isEnglish = ref.read(appTranslationsProvider).isEnglish;
    setState(() {
      _servings.text = formatCompactLocaleNumber(next, isEnglish: isEnglish);
      _grams.text = formatCompactLocaleNumber(
        (next * servingG).round(),
        decimals: 0,
        isEnglish: isEnglish,
      );
    });
  }

  void _incrementServings() {
    final servingG = max(1.0, product.servingQuantityG);
    final current = _servingsCount;
    final next = current + 1.0;
    final isEnglish = ref.read(appTranslationsProvider).isEnglish;
    setState(() {
      _servings.text = formatCompactLocaleNumber(next, isEnglish: isEnglish);
      _grams.text = formatCompactLocaleNumber(
        (next * servingG).round(),
        decimals: 0,
        isEnglish: isEnglish,
      );
    });
  }

  double _currentGrams() {
    return double.tryParse(_grams.text.replaceAll(',', '.')) ?? 0;
  }

  void _setGrams(double grams) {
    final servingG = max(1.0, product.servingQuantityG);
    final s = grams / servingG;
    final isEnglish = ref.read(appTranslationsProvider).isEnglish;
    setState(() {
      _grams.text = formatCompactLocaleNumber(grams, isEnglish: isEnglish);
      _servings.text = formatCompactLocaleNumber(s, isEnglish: isEnglish);
    });
  }
}

/// Tarjeta individual tipo Bento para un macronutriente
class _BentoMacroCard extends StatelessWidget {
  const _BentoMacroCard({
    required this.title,
    required this.amountG,
    required this.ratio,
    required this.color,
    required this.isDark,
  });

  final String title;
  final double amountG;
  final double ratio;
  final Color color;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cardBg = isDark ? AppColors.darkSurface : Colors.white;
    final trackBg = AppDecorations.progressTrack(context);

    final percent = (ratio * 100).round();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      decoration: AppDecorations.primaryCard(
        context,
        color: cardBg,
        radius: 18,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${amountG.round()} g',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: 38,
            height: 38,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 36,
                  height: 36,
                  child: CircularProgressIndicator(
                    value: ratio,
                    strokeWidth: 3.5,
                    strokeCap: StrokeCap.round,
                    backgroundColor: trackBg,
                    color: color,
                  ),
                ),
                Text(
                  '$percent%',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FoodResultTile extends StatelessWidget {
  const _FoodResultTile(this.food, {this.lookupResult});

  final FoodProduct food;
  final BarcodeLookupResult? lookupResult;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        onTap: () =>
            context.push(AppRoutes.foodLog, extra: lookupResult ?? food),
        leading: _FoodImage(food: food, size: 48),
        title: Text(food.name),
        subtitle: Text(
          '${food.caloriesPer100g.round()} kcal · P ${formatLocaleDecimal(food.proteinPer100g, isEnglish: context.tr.isEnglish)} g · ${formatServingLabel(food.servingLabel, fallbackGrams: food.servingQuantityG, isEnglish: context.tr.isEnglish)}',
        ),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}

class _BarcodeCacheSourceBadge extends StatelessWidget {
  const _BarcodeCacheSourceBadge({
    required this.source,
    required this.isUserCorrected,
  });

  final BarcodeProductSource source;
  final bool isUserCorrected;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final label = isUserCorrected
        ? tr.barcodeCorrectedCacheBadge
        : (source == BarcodeProductSource.localCache
              ? tr.barcodeLocalCacheBadge
              : tr.barcodeFromCacheBadge);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppDecorations.tokens(context).surfaceElevated,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.lightBorder, width: 1.3),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isUserCorrected
                ? Icons.edit_note_rounded
                : (source == BarcodeProductSource.localCache
                      ? Icons.offline_bolt_outlined
                      : Icons.bolt_rounded),
            size: 13,
            color: Theme.of(context).colorScheme.onSurface,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickAmount extends StatelessWidget {
  const _QuickAmount({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppDecorations.tokens(context);
    return ActionChip(
      backgroundColor: t.surface,
      side: BorderSide(color: t.border, width: 1.0),
      labelStyle: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: t.textPrimary,
      ),
      label: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 160),
        child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      onPressed: onTap,
      avatar: Icon(Icons.add, size: 16, color: t.textPrimary),
    );
  }
}

class _FoodImage extends StatelessWidget {
  const _FoodImage({required this.food, required this.size});

  final FoodProduct food;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.28),
      child: food.localFrontImagePath.isNotEmpty
          ? Image.file(
              File(food.localFrontImagePath),
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _fallback(context),
            )
          : food.hasImage
          ? Image.network(
              food.imageUrl,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _fallback(context),
            )
          : _fallback(context),
    );
  }

  Widget _fallback(BuildContext context) {
    return Container(
      width: size,
      height: size,
      color: AppDecorations.accentInk(context).withValues(alpha: 0.1),
      child: Icon(Icons.restaurant, color: AppDecorations.accentInk(context)),
    );
  }
}

class _MacroInfoItem extends StatelessWidget {
  const _MacroInfoItem({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
