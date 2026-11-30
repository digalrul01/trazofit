import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'okok_ble_scale_parser.dart';

enum OkokScaleStatus {
  idle,
  waiting,
  measuring,
  stabilized,
  saved,
  bluetoothDisabled,
  permissionDenied,
  error,
}

class OkokScaleState {
  const OkokScaleState({
    this.status = OkokScaleStatus.idle,
    this.currentReading,
    this.savedMacAddress,
    this.errorMessage,
    this.isListening = false,
  });

  final OkokScaleStatus status;
  final OkokScaleReading? currentReading;
  final String? savedMacAddress;
  final String? errorMessage;
  final bool isListening;

  OkokScaleState copyWith({
    OkokScaleStatus? status,
    OkokScaleReading? currentReading,
    bool clearReading = false,
    String? savedMacAddress,
    bool clearSavedMac = false,
    String? errorMessage,
    bool clearError = false,
    bool? isListening,
  }) {
    return OkokScaleState(
      status: status ?? this.status,
      currentReading: clearReading ? null : (currentReading ?? this.currentReading),
      savedMacAddress: clearSavedMac ? null : (savedMacAddress ?? this.savedMacAddress),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isListening: isListening ?? this.isListening,
    );
  }
}

final okokScaleServiceProvider =
    StateNotifierProvider<OkokScaleNotifier, OkokScaleState>((ref) {
  return OkokScaleNotifier();
});

class OkokScaleNotifier extends StateNotifier<OkokScaleState> {
  OkokScaleNotifier({
    SharedPreferences? prefs,
  }) : super(const OkokScaleState()) {
    _init(prefs);
  }

  static const _prefKeySavedMac = 'okok_scale_saved_mac';
  StreamSubscription<List<ScanResult>>? _scanSub;
  StreamSubscription<BluetoothAdapterState>? _adapterSub;

  double? _lastStabilizedWeight;
  DateTime? _lastStabilizedTime;

  Future<void> _init(SharedPreferences? prefs) async {
    try {
      final p = prefs ?? await SharedPreferences.getInstance();
      if (!mounted) return;
      final mac = p.getString(_prefKeySavedMac);
      if (mac != null && mac.trim().isNotEmpty) {
        state = state.copyWith(savedMacAddress: mac.trim());
      }
    } catch (e) {
      debugPrint('OkokScaleNotifier _init error: $e');
    }
  }

  Future<bool> _requestPermissions() async {
    try {
      if (!kIsWeb && Platform.isAndroid) {
        // En Android 12+ se requiere bluetoothScan y bluetoothConnect
        final scan = await Permission.bluetoothScan.request();
        final connect = await Permission.bluetoothConnect.request();

        if (scan.isGranted && connect.isGranted) {
          return true;
        }

        // En Android <= 11 se requiere bluetooth y location
        final bt = await Permission.bluetooth.request();
        final loc = await Permission.location.request();
        return (scan.isGranted || bt.isGranted) && (loc.isGranted || loc.isLimited);
      } else if (!kIsWeb && Platform.isIOS) {
        final bt = await Permission.bluetooth.request();
        return bt.isGranted;
      }
      return true;
    } catch (e) {
      debugPrint('Error solicitando permisos BLE: $e');
      return true;
    }
  }

  Future<void> toggleListening() async {
    if (state.isListening) {
      await stopListening();
    } else {
      await startListening();
    }
  }

  Future<void> startListening() async {
    try {
      // 1. Permisos
      final hasPerm = await _requestPermissions();
      if (!mounted) return;
      if (!hasPerm) {
        state = state.copyWith(
          status: OkokScaleStatus.permissionDenied,
          isListening: false,
        );
        return;
      }

      // 2. Estado de Bluetooth
      try {
        final isSupported = await FlutterBluePlus.isSupported.timeout(
          const Duration(seconds: 3),
          onTimeout: () => false,
        );
        if (!mounted) return;
        if (!isSupported) {
          state = state.copyWith(
            status: OkokScaleStatus.error,
            errorMessage: 'BLE no soportado en este dispositivo.',
            isListening: false,
          );
          return;
        }

        final adapterState = await FlutterBluePlus.adapterState.first.timeout(
          const Duration(seconds: 3),
          onTimeout: () => BluetoothAdapterState.unknown,
        );
        if (!mounted) return;
        if (adapterState != BluetoothAdapterState.on) {
          state = state.copyWith(
            status: OkokScaleStatus.bluetoothDisabled,
            isListening: false,
          );
          return;
        }
      } catch (e) {
        debugPrint('BLE check error: $e');
      }

      // 3. Iniciar escucha
      await _stopScanInternal();
      if (!mounted) return;

      state = state.copyWith(
        status: OkokScaleStatus.waiting,
        isListening: true,
        clearReading: true,
        clearError: true,
      );

      _scanSub = FlutterBluePlus.onScanResults.listen(
        _handleScanResults,
        onError: (err) {
          debugPrint('OkokScale onScanResults error: $err');
          if (mounted) {
            state = state.copyWith(
              status: OkokScaleStatus.error,
              errorMessage: err.toString(),
            );
          }
        },
      );

      await FlutterBluePlus.startScan(
        continuousUpdates: true,
        androidUsesFineLocation: false,
      );
    } catch (e) {
      debugPrint('FlutterBluePlus.startScan error: $e');
      if (mounted) {
        state = state.copyWith(
          status: OkokScaleStatus.error,
          errorMessage: e.toString(),
          isListening: false,
        );
      }
    }
  }

  void _handleScanResults(List<ScanResult> results) {
    if (!mounted) return;
    for (final result in results) {
      final mfgData = result.advertisementData.manufacturerData;
      if (mfgData.isEmpty) continue;

      final reading = OkokBleScaleParser.parseManufacturerData(mfgData);
      if (reading == null) continue;

      // Filtrar por MAC guardada si ya existe
      if (state.savedMacAddress != null &&
          state.savedMacAddress!.isNotEmpty &&
          reading.macAddress != state.savedMacAddress) {
        continue;
      }

      // Si no teníamos MAC guardada, vincular la primera detectada
      if (state.savedMacAddress == null || state.savedMacAddress!.isEmpty) {
        setSavedMacAddress(reading.macAddress);
      }

      // Procesar lectura
      if (reading.isStabilized) {
        // Debounce: evitar duplicados del mismo peso durante 15 segundos
        final now = DateTime.now();
        if (_lastStabilizedWeight == reading.weightKg &&
            _lastStabilizedTime != null &&
            now.difference(_lastStabilizedTime!).inSeconds < 15) {
          continue;
        }

        _lastStabilizedWeight = reading.weightKg;
        _lastStabilizedTime = now;

        state = state.copyWith(
          status: OkokScaleStatus.stabilized,
          currentReading: reading,
        );
      } else {
        state = state.copyWith(
          status: OkokScaleStatus.measuring,
          currentReading: reading,
        );
      }
    }
  }

  void markAsSaved() {
    if (mounted) {
      state = state.copyWith(status: OkokScaleStatus.saved);
    }
  }

  Future<void> setSavedMacAddress(String mac) async {
    if (mounted) {
      state = state.copyWith(savedMacAddress: mac);
    }
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_prefKeySavedMac, mac);
    } catch (e) {
      debugPrint('Error guardando MAC de báscula: $e');
    }
  }

  Future<void> clearSavedMacAddress() async {
    if (mounted) {
      state = state.copyWith(clearSavedMac: true);
    }
    try {
      final p = await SharedPreferences.getInstance();
      await p.remove(_prefKeySavedMac);
    } catch (e) {
      debugPrint('Error borrando MAC de báscula: $e');
    }
  }

  Future<void> _stopScanInternal() async {
    try {
      await _scanSub?.cancel();
    } catch (_) {}
    _scanSub = null;
    try {
      await FlutterBluePlus.stopScan();
    } catch (_) {}
  }

  Future<void> stopListening() async {
    await _stopScanInternal();
    if (mounted) {
      state = state.copyWith(
        status: OkokScaleStatus.idle,
        isListening: false,
      );
    }
  }

  @override
  void dispose() {
    try {
      _scanSub?.cancel();
      _adapterSub?.cancel();
      FlutterBluePlus.stopScan();
    } catch (_) {}
    super.dispose();
  }
}
