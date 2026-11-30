import 'dart:io';
import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/ble/okok_scale_service.dart';
import '../../../../core/localization/app_translations.dart';
import '../../../../core/models/app_models.dart';
import '../../../../shared/widgets/app_components.dart';
import '../../../home/presentation/controllers/app_controller.dart';

class HistoryPage extends ConsumerStatefulWidget {
  const HistoryPage({super.key});

  @override
  ConsumerState<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends ConsumerState<HistoryPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr.historyTitle),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: 4),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(14),
            ),
            child: TabBar(
              controller: _tabController,
              indicator: BoxDecoration(
                color: theme.colorScheme.primary,
                borderRadius: BorderRadius.circular(12),
              ),
              indicatorSize: TabBarIndicatorSize.tab,
              labelColor: theme.colorScheme.onPrimary,
              unselectedLabelColor: theme.colorScheme.onSurfaceVariant,
              labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
              dividerColor: Colors.transparent,
              tabs: [
                Tab(
                  icon: const Icon(Icons.fitness_center_rounded, size: 18),
                  text: context.tr.tabWorkouts,
                ),
                Tab(
                  icon: const Icon(Icons.monitor_weight_rounded, size: 18),
                  text: context.tr.tabBodyWeight,
                ),
              ],
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: TabBarView(
          controller: _tabController,
          children: [
            // TAB 1: Historial de entrenamientos
            const _WorkoutsHistoryView(),

            // TAB 2: Evolución de peso corporal
            const _BodyWeightHistoryView(),
          ],
        ),
      ),
    );
  }
}

/// Vista de Entrenamientos
class _WorkoutsHistoryView extends ConsumerWidget {
  const _WorkoutsHistoryView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(trazofitControllerProvider);
    final sessions = state.completedSessions;
    final language = state.profile?.exerciseLanguage.code ?? 'es';

    if (sessions.isEmpty) {
      return EmptyState(
        title: context.tr.noWorkoutsTitle,
        message: context.tr.noWorkoutsMsg,
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        120,
      ),
      children: [
        Row(
          children: [
            Expanded(
              child: MetricCard(
                title: context.tr.weeklyWorkouts,
                value: '${state.weeklyWorkouts}',
                icon: Icons.calendar_month_outlined,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: MetricCard(
                title: context.tr.isEnglish ? 'Weekly volume' : 'Volumen semana',
                value: '${state.weeklyVolume.round()} kg',
                icon: Icons.bar_chart_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        AppSectionHeader(
          title: context.tr.isEnglish ? 'Your sessions' : 'Tus sesiones',
          subtitle: context.tr.isEnglish
              ? 'Every workout is saved with duration, volume and PRs.'
              : 'Cada entreno queda guardado con duración, volumen y PRs.',
        ),
        const SizedBox(height: AppSpacing.md),
        ...sessions.map(
          (session) => Card(
            margin: const EdgeInsets.only(bottom: AppSpacing.md),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => context.push('/workout/summary/${session.id}'),
              child: Column(
                children: [
                  if (session.photoPath.isNotEmpty)
                    Image.file(
                      File(session.photoPath),
                      height: 140,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ListTile(
                    title: Text(session.routineName),
                    subtitle: Text(
                      '${session.startedAt.day}/${session.startedAt.month}/${session.startedAt.year} · ${formatDuration(session.elapsed)} · ${session.totalVolume.round()} kg',
                    ),
                    trailing: Text(
                      '${session.personalRecords.length} PR',
                      style: const TextStyle(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  if (session.comment.trim().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        0,
                        AppSpacing.md,
                        AppSpacing.md,
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          session.comment,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        AppSectionHeader(
            title: context.tr.isEnglish ? 'Personal records' : 'Récords personales'),
        const SizedBox(height: AppSpacing.md),
        ...state.exercises.map((exercise) {
          final pr = ref
              .read(trazofitControllerProvider.notifier)
              .personalRecordForExercise(exercise.id);
          if (pr == null || pr.weightKg <= 0) {
            return const SizedBox.shrink();
          }
          return ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(exercise.nameForLanguage(language)),
            subtitle: Text(
              '${pr.weightKg.toStringAsFixed(1)} kg x ${pr.reps}',
            ),
            trailing: Text(
              '${pr.volume.round()} kg',
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
          );
        }),
      ],
    );
  }
}

/// Vista de Evolución de Peso Corporal con fl_chart
class _BodyWeightHistoryView extends ConsumerStatefulWidget {
  const _BodyWeightHistoryView();

  @override
  ConsumerState<_BodyWeightHistoryView> createState() =>
      _BodyWeightHistoryViewState();
}

class _BodyWeightHistoryViewState
    extends ConsumerState<_BodyWeightHistoryView> {
  String _rangeFilter = '1M'; // '1M', '3M', 'Todo'
  late OkokScaleNotifier _scaleNotifier;

  @override
  void initState() {
    super.initState();
    _scaleNotifier = ref.read(okokScaleServiceProvider.notifier);
  }

  @override
  void dispose() {
    try {
      _scaleNotifier.stopListening();
    } catch (_) {}
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final state = ref.watch(trazofitControllerProvider);
    final controller = ref.read(trazofitControllerProvider.notifier);
    final bleState = ref.watch(okokScaleServiceProvider);

    // Escuchar lecturas estabilizadas de la báscula BLE para guardado automático
    ref.listen<OkokScaleState>(okokScaleServiceProvider, (prev, next) async {
      if (!mounted) return;
      final tr = context.tr;
      final messenger = ScaffoldMessenger.of(context);

      if (next.status == OkokScaleStatus.stabilized && next.currentReading != null) {
        final weight = next.currentReading!.weightKg;
        await HapticFeedback.heavyImpact();
        await controller.addBodyWeight(
          weight,
          notes: tr.scaleBleNotes,
          date: DateTime.now(),
        );
        if (mounted) {
          _scaleNotifier.markAsSaved();
          messenger.showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                  Text(tr.scaleWeightSaved(weight.toStringAsFixed(1))),
                ],
              ),
              backgroundColor: const Color(0xFF10B981),
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 4),
            ),
          );
        }
      } else if (next.status == OkokScaleStatus.bluetoothDisabled &&
          prev?.status != OkokScaleStatus.bluetoothDisabled) {
        if (mounted) {
          messenger.showSnackBar(
            SnackBar(
              content: Text(tr.scaleBluetoothOff),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } else if (next.status == OkokScaleStatus.permissionDenied &&
          prev?.status != OkokScaleStatus.permissionDenied) {
        if (mounted) {
          messenger.showSnackBar(
            SnackBar(
              content: Text(tr.scalePermissionDenied),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    });

    // Métricas ordenadas cronológicamente
    final allMetrics = [...state.bodyMetrics]..sort((a, b) => a.day.compareTo(b.day));

    final double? currentWeight = () {
      if (allMetrics.isNotEmpty) {
        final lastW = allMetrics.last.weightKg;
        if (lastW > 0 && !lastW.isNaN && !lastW.isInfinite) return lastW;
      }
      final profileW = state.profile?.weightKg;
      if (profileW != null && profileW > 0 && !profileW.isNaN && !profileW.isInfinite) {
        return profileW;
      }
      return null;
    }();

    final weeklyChange = _calculateWeeklyChange(allMetrics);

    // Filtrar según el rango seleccionado
    final filteredMetrics = _filterByRange(allMetrics, _rangeFilter);

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        120,
      ),
      children: [
        // 1. Tarjeta resumen: Peso actual + Cambio semanal + Botón registrar + Botón Báscula BLE
        _WeightHeroCard(
          currentWeight: currentWeight,
          hasRecords: allMetrics.isNotEmpty,
          weeklyChange: weeklyChange,
          onAddWeight: () => _openWeightDialog(context, controller),
          isDark: isDark,
          isBleListening: bleState.isListening,
          onToggleBle: () => _scaleNotifier.toggleListening(),
        ),
        const SizedBox(height: AppSpacing.md),

        // 1.1 Banner de estado activo de la báscula BLE
        if (bleState.isListening) ...[
          _BleScaleBanner(
            bleState: bleState,
            onStop: () => _scaleNotifier.stopListening(),
            isDark: isDark,
          ),
          const SizedBox(height: AppSpacing.sm),
        ],

        // 2. Filtros de rango: 1M, 3M, Todo
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.tr.weightEvolution,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<String>(
                segments: [
                  const ButtonSegment(value: '1M', label: Text('1M')),
                  const ButtonSegment(value: '3M', label: Text('3M')),
                  ButtonSegment(
                    value: 'Todo',
                    label: Text(context.tr.isEnglish ? 'All' : 'Todo'),
                  ),
                ],
                selected: {_rangeFilter},
                onSelectionChanged: (val) {
                  setState(() => _rangeFilter = val.first);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),

        // 3. Gráfica de línea suavizada (LineChart)
        Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF131926) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDark ? const Color(0xFF1F2937) : const Color(0xFFE5E7EB),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(10, 24, 20, 16),
          height: 240,
          child: filteredMetrics.length < 2
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.show_chart_rounded,
                        size: 38,
                        color: theme.colorScheme.primary.withValues(alpha: 0.4),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        filteredMetrics.isEmpty
                            ? (context.tr.isEnglish
                                ? 'No weight records'
                                : 'No hay registros de peso')
                            : (context.tr.isEnglish
                                ? 'Log at least 2 weights to see the curve'
                                : 'Registra al menos 2 pesos para ver la curva'),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        context.tr.isEnglish
                            ? 'Tap "+ Manual" to start.'
                            : 'Pulsa "+ Manual" para empezar.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                )
              : _WeightLineChart(
                  metrics: filteredMetrics,
                  isDark: isDark,
                ),
        ),
        const SizedBox(height: AppSpacing.xl),

        // 4. Historial de registros (con opción de editar y borrar)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${context.tr.isEnglish ? 'Logged entries' : 'Registros guardados'} (${allMetrics.length})',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            TextButton.icon(
              onPressed: () => _openWeightDialog(context, controller),
              icon: const Icon(Icons.add, size: 16),
              label: Text(context.tr.isEnglish ? 'Add' : 'Añadir'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),

        if (allMetrics.isEmpty)
          const Padding(
            padding: EdgeInsets.all(AppSpacing.xl),
            child: Center(
              child: Text('Aún no has registrado ningún peso.'),
            ),
          )
        else
          ...allMetrics.reversed.map((metric) {
            return _WeightRecordTile(
              metric: metric,
              onEdit: () => _openWeightDialog(
                context,
                controller,
                initialWeight: metric.weightKg,
                initialDate: DateTime.tryParse(metric.day),
                initialNotes: metric.notes,
                isEditing: true,
              ),
              onDelete: () => _confirmDeleteWeight(context, controller, metric),
              isDark: isDark,
            );
          }),
      ],
    );
  }

  List<BodyMetric> _filterByRange(List<BodyMetric> metrics, String range) {
    if (range == 'Todo' || metrics.isEmpty) return metrics;
    try {
      final now = DateTime.now();
      final cutoffDays = range == '1M' ? 30 : 90;
      final cutoffDate = now.subtract(Duration(days: cutoffDays));

      return metrics.where((m) {
        final date = DateTime.tryParse(m.day);
        if (date == null) return false;
        return date.isAfter(cutoffDate) || date.isAtSameMomentAs(cutoffDate);
      }).toList();
    } catch (_) {
      return metrics;
    }
  }

  double? _calculateWeeklyChange(List<BodyMetric> sorted) {
    if (sorted.length < 2) return null;
    try {
      final latest = sorted.last;
      final latestDate = DateTime.tryParse(latest.day) ?? DateTime.now();
      final targetPastDate = latestDate.subtract(const Duration(days: 7));

      BodyMetric? bestMatch;
      int minDiff = 999999;
      for (final m in sorted) {
        if (m.day == latest.day) continue;
        final d = DateTime.tryParse(m.day);
        if (d == null) continue;
        final diff = (d.difference(targetPastDate).inDays).abs();
        if (diff < minDiff && diff <= 10) {
          minDiff = diff;
          bestMatch = m;
        }
      }

      if (bestMatch != null) {
        final change = latest.weightKg - bestMatch.weightKg;
        return (change.isNaN || change.isInfinite) ? null : change;
      }
      final change = latest.weightKg - sorted[sorted.length - 2].weightKg;
      return (change.isNaN || change.isInfinite) ? null : change;
    } catch (_) {
      return null;
    }
  }

  Future<void> _openWeightDialog(
    BuildContext context,
    TrazofitController controller, {
    double? initialWeight,
    DateTime? initialDate,
    String initialNotes = '',
    bool isEditing = false,
  }) async {
    final weightCtrl = TextEditingController(
      text: initialWeight?.toStringAsFixed(1) ?? '',
    );
    final notesCtrl = TextEditingController(text: initialNotes);
    DateTime selectedDate = initialDate ?? DateTime.now();

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final monthNamesEs = [
            'ene', 'feb', 'mar', 'abr', 'may', 'jun',
            'jul', 'ago', 'sep', 'oct', 'nov', 'dic'
          ];
          final monthNamesEn = [
            'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
            'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
          ];
          final monthNames = context.tr.isEnglish ? monthNamesEn : monthNamesEs;
          final dateStr =
              '${selectedDate.day} ${monthNames[selectedDate.month - 1]} ${selectedDate.year}';

          return AlertDialog(
            title: Text(isEditing
                ? (context.tr.isEnglish ? 'Edit weight' : 'Editar peso')
                : (context.tr.isEnglish
                    ? 'Log body weight'
                    : 'Registrar peso corporal')),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: weightCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    autofocus: true,
                    decoration: InputDecoration(
                      labelText: context.tr.isEnglish
                          ? 'Body weight *'
                          : 'Peso corporal *',
                      suffixText: 'kg',
                      hintText: 'Ej. 74.5',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: selectedDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2030),
                        locale: Locale(context.tr.language.code),
                      );
                      if (picked != null) {
                        setDialogState(() => selectedDate = picked);
                      }
                    },
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: Theme.of(ctx)
                            .colorScheme
                            .surfaceContainerHighest
                            .withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.calendar_today, size: 16),
                              const SizedBox(width: 8),
                              Text(dateStr,
                                  style: const TextStyle(fontWeight: FontWeight.w700)),
                            ],
                          ),
                          const Icon(Icons.edit, size: 16),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: notesCtrl,
                    decoration: InputDecoration(
                      labelText: context.tr.isEnglish
                          ? 'Notes (optional)'
                          : 'Notas (opcional)',
                      hintText: context.tr.isEnglish
                          ? 'E.g. Fasting, post-workout...'
                          : 'Ej. En ayunas, post-entreno...',
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(context.tr.cancel),
              ),
              FilledButton(
                onPressed: () async {
                  final weight =
                      double.tryParse(weightCtrl.text.replaceAll(',', '.')) ??
                          0;
                  if (weight <= 20 || weight >= 350) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(context.tr.isEnglish
                            ? 'Please enter a valid weight.'
                            : 'Por favor, indica un peso válido.'),
                      ),
                    );
                    return;
                  }

                  await HapticFeedback.mediumImpact();
                  await controller.addBodyWeight(
                    weight,
                    notes: notesCtrl.text.trim(),
                    date: selectedDate,
                  );

                  if (ctx.mounted) {
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          context.tr.isEnglish
                              ? 'Weight of ${weight.toStringAsFixed(1)} kg saved.'
                              : 'Peso de ${weight.toStringAsFixed(1)} kg registrado.',
                        ),
                      ),
                    );
                  }
                },
                child: Text(context.tr.isEnglish ? 'Save' : 'Guardar'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _confirmDeleteWeight(
    BuildContext context,
    TrazofitController controller,
    BodyMetric metric,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar registro'),
        content: Text(
          '¿Eliminar el registro de ${metric.weightKg.toStringAsFixed(1)} kg del día ${metric.day}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await HapticFeedback.selectionClick();
      await controller.deleteBodyMetric(metric.day);
    }
  }
}

/// Tarjeta principal de peso actual y cambio respecto a semana pasada
class _WeightHeroCard extends StatelessWidget {
  const _WeightHeroCard({
    required this.currentWeight,
    required this.hasRecords,
    required this.weeklyChange,
    required this.onAddWeight,
    required this.isDark,
    required this.isBleListening,
    required this.onToggleBle,
  });

  final double? currentWeight;
  final bool hasRecords;
  final double? weeklyChange;
  final VoidCallback onAddWeight;
  final bool isDark;
  final bool isBleListening;
  final VoidCallback onToggleBle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    String changeText;
    Color changeColor;
    IconData changeIcon;

    if (!hasRecords) {
      changeText = context.tr.isEnglish ? 'No records' : 'Sin registros';
      changeColor = theme.colorScheme.onSurfaceVariant;
      changeIcon = Icons.remove;
    } else if (weeklyChange == null) {
      changeText = context.tr.isEnglish ? 'First entry' : 'Primer registro';
      changeColor = theme.colorScheme.onSurfaceVariant;
      changeIcon = Icons.remove;
    } else if (weeklyChange! > 0) {
      changeText = context.tr.isEnglish
          ? '+${weeklyChange!.toStringAsFixed(1)} kg this wk'
          : '+${weeklyChange!.toStringAsFixed(1)} kg esta sem.';
      changeColor = const Color(0xFF3B82F6);
      changeIcon = Icons.arrow_upward_rounded;
    } else if (weeklyChange! < 0) {
      changeText = context.tr.isEnglish
          ? '${weeklyChange!.toStringAsFixed(1)} kg this wk'
          : '${weeklyChange!.toStringAsFixed(1)} kg esta sem.';
      changeColor = const Color(0xFF10B981);
      changeIcon = Icons.arrow_downward_rounded;
    } else {
      changeText =
          context.tr.isEnglish ? 'No weekly change' : 'Sin cambio semanal';
      changeColor = theme.colorScheme.onSurfaceVariant;
      changeIcon = Icons.remove;
    }

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF131926) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark ? const Color(0xFF1F2937) : const Color(0xFFE5E7EB),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── 1. Etiqueta ──────────────────────────────────────────────────
          Text(
            context.tr.currentWeight,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          // ── 2. Peso grande + badge de tendencia ──────────────────────────
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                currentWeight != null
                    ? currentWeight!.toStringAsFixed(1)
                    : '--',
                style: theme.textTheme.headlineLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                'kg',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 10),
              // Badge tendencia semanal
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: changeColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(changeIcon, size: 14, color: changeColor),
                    const SizedBox(width: 4),
                    Text(
                      changeText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: changeColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          // ── 3. Botones de acción ─────────────────────────────────────────
          Row(
            children: [
              // Botón Báscula BLE (izquierda)
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onToggleBle,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    side: BorderSide(
                      color: isBleListening
                          ? AppColors.water
                          : theme.colorScheme.outline,
                    ),
                    backgroundColor: isBleListening
                        ? AppColors.water.withValues(alpha: 0.12)
                        : null,
                  ),
                  icon: Icon(
                    isBleListening
                        ? Icons.bluetooth_connected_rounded
                        : Icons.bluetooth_rounded,
                    size: 18,
                    color: isBleListening
                        ? AppColors.water
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                  label: Text(
                    context.tr.scaleBle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      color: isBleListening
                          ? AppColors.water
                          : theme.colorScheme.onSurfaceVariant,
                      fontWeight:
                          isBleListening ? FontWeight.w700 : FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Botón Registrar peso (derecha)
              Expanded(
                child: FilledButton.icon(
                  onPressed: onAddWeight,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                  ),
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(
                    context.tr.logWeight,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Banner animado / informativo para la báscula BLE activa
class _BleScaleBanner extends StatelessWidget {
  const _BleScaleBanner({
    required this.bleState,
    required this.onStop,
    required this.isDark,
  });

  final OkokScaleState bleState;
  final VoidCallback onStop;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    Color statusColor;
    IconData statusIcon;
    String statusTitle;
    String? statusSubtitle;
    bool showProgress = false;

    switch (bleState.status) {
      case OkokScaleStatus.waiting:
        statusColor = AppColors.water;
        statusIcon = Icons.bluetooth_searching_rounded;
        statusTitle = context.tr.scaleWaiting;
        statusSubtitle = context.tr.isEnglish
            ? 'Step onto the scale to weigh in'
            : 'Súbete a la báscula para medirte';
        showProgress = true;
        break;
      case OkokScaleStatus.measuring:
        statusColor = AppColors.warning;
        statusIcon = Icons.scale_rounded;
        final weightStr =
            bleState.currentReading?.weightKg.toStringAsFixed(1) ?? '--';
        statusTitle = context.tr.scaleMeasuring(weightStr);
        statusSubtitle = context.tr.isEnglish
            ? 'Hold still while measuring...'
            : 'Quédate quieto mientras mide...';
        break;
      case OkokScaleStatus.stabilized:
      case OkokScaleStatus.saved:
        statusColor = AppColors.successGreen;
        statusIcon = Icons.check_circle_rounded;
        final weightStr =
            bleState.currentReading?.weightKg.toStringAsFixed(1) ?? '--';
        statusTitle = context.tr.scaleWeightSaved(weightStr);
        statusSubtitle = bleState.currentReading?.impedance != null &&
                bleState.currentReading!.impedance > 0
            ? 'Impedancia: ${bleState.currentReading!.impedance} Ω'
            : null;
        break;
      case OkokScaleStatus.bluetoothDisabled:
        statusColor = theme.colorScheme.error;
        statusIcon = Icons.bluetooth_disabled_rounded;
        statusTitle = context.tr.scaleBluetoothOff;
        break;
      case OkokScaleStatus.permissionDenied:
        statusColor = theme.colorScheme.error;
        statusIcon = Icons.security_rounded;
        statusTitle = context.tr.scalePermissionDenied;
        break;
      case OkokScaleStatus.error:
        statusColor = theme.colorScheme.error;
        statusIcon = Icons.error_outline_rounded;
        statusTitle = bleState.errorMessage ?? 'Error de conexión';
        break;
      case OkokScaleStatus.idle:
        statusColor = theme.colorScheme.onSurfaceVariant;
        statusIcon = Icons.bluetooth_rounded;
        statusTitle = context.tr.scaleBle;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: isDark ? 0.12 : 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: statusColor.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.18),
              shape: BoxShape.circle,
            ),
            child: showProgress
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: statusColor,
                    ),
                  )
                : Icon(statusIcon, size: 18, color: statusColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  statusTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : AppColors.lightTextPrimary,
                  ),
                ),
                if (statusSubtitle != null) ...[
                  const SizedBox(height: 1),
                  Text(
                    statusSubtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            onPressed: onStop,
            tooltip: context.tr.cancel,
            icon: Icon(
              Icons.close_rounded,
              size: 18,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// Gráfica de línea suavizada de peso con fl_chart
class _WeightLineChart extends StatelessWidget {
  const _WeightLineChart({
    required this.metrics,
    required this.isDark,
  });

  final List<BodyMetric> metrics;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final lineColor = Theme.of(context).colorScheme.primary;
    final weights = metrics
        .map((m) => m.weightKg)
        .where((w) => !w.isNaN && !w.isInfinite && w > 0)
        .toList();
    if (weights.length < 2) {
      return const SizedBox.shrink();
    }
    final minWeight = weights.reduce(min);
    final maxWeight = weights.reduce(max);
    final yMargin = max(0.5, (maxWeight - minWeight) * 0.2);

    final spots = metrics.asMap().entries.map((entry) {
      return FlSpot(entry.key.toDouble(), entry.value.weightKg);
    }).toList();

    return LineChart(
      LineChartData(
        minY: max(0, minWeight - yMargin),
        maxY: maxWeight + yMargin,
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            tooltipBorderRadius: BorderRadius.circular(8),
            getTooltipItems: (touchedSpots) {
              return touchedSpots.map((spot) {
                final index = spot.x.toInt();
                if (index < 0 || index >= metrics.length) return null;
                final m = metrics[index];
                return LineTooltipItem(
                  '${m.day}\n',
                  const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                  ),
                  children: [
                    TextSpan(
                      text: '${spot.y.toStringAsFixed(1)} kg',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                      ),
                    ),
                  ],
                );
              }).toList();
            },
          ),
        ),
        titlesData: FlTitlesData(
          show: true,
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 38,
              getTitlesWidget: (val, meta) {
                return Text(
                  val.toStringAsFixed(1),
                  style: const TextStyle(fontSize: 10, color: Colors.grey),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: max(1, (metrics.length / 5).floor()).toDouble(),
              getTitlesWidget: (val, meta) {
                final index = val.toInt();
                if (index < 0 || index >= metrics.length) {
                  return const SizedBox.shrink();
                }
                final day = metrics[index].day;
                // Mostrar solo "DD/MM"
                final parts = day.split('-');
                final label = parts.length >= 3 ? '${parts[2]}/${parts[1]}' : day;
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    label,
                    style: const TextStyle(fontSize: 10, color: Colors.grey),
                  ),
                );
              },
            ),
          ),
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (value) => FlLine(
            color: isDark ? Colors.white10 : Colors.black12,
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            curveSmoothness: 0.35,
            color: lineColor,
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, percent, barData, index) {
                return FlDotCirclePainter(
                  radius: 3.5,
                  color: isDark ? const Color(0xFF0B0F19) : Colors.white,
                  strokeWidth: 2,
                  strokeColor: lineColor,
                );
              },
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [
                  lineColor.withValues(alpha: isDark ? 0.28 : 0.18),
                  lineColor.withValues(alpha: 0.0),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Fila individual de registro de peso
class _WeightRecordTile extends StatelessWidget {
  const _WeightRecordTile({
    required this.metric,
    required this.onEdit,
    required this.onDelete,
    required this.isDark,
  });

  final BodyMetric metric;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final date = DateTime.tryParse(metric.day);
    final monthNames = [
      'ene', 'feb', 'mar', 'abr', 'may', 'jun',
      'jul', 'ago', 'sep', 'oct', 'nov', 'dic'
    ];
    final formattedDate = date != null
        ? '${date.day} ${monthNames[date.month - 1]} ${date.year}'
        : metric.day;

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF131926) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? const Color(0xFF1F2937) : const Color(0xFFE5E7EB),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              Icons.monitor_weight_outlined,
              size: 18,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  formattedDate,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
                if (metric.notes.trim().isNotEmpty)
                  Text(
                    metric.notes,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontSize: 11,
                    ),
                  ),
              ],
            ),
          ),
          Text(
            '${metric.weightKg.toStringAsFixed(1)} kg',
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
          ),
          const SizedBox(width: 4),
          IconButton(
            icon: const Icon(Icons.edit_outlined, size: 18),
            tooltip: 'Editar',
            onPressed: onEdit,
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
            tooltip: 'Eliminar',
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}
