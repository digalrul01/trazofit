import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'hevy_csv_importer.dart';

/// Represents a CSV payload shared or opened directly into TrazoFit from Android.
class IncomingCsvPayload {
  const IncomingCsvPayload({
    required this.csvContent,
    this.filename = '',
  });

  final String csvContent;
  final String filename;

  bool get isNotEmpty => csvContent.trim().isNotEmpty;
}

/// Bridges Android `ACTION_SEND` / `ACTION_VIEW` CSV intents into Riverpod state.
class IncomingCsvController extends StateNotifier<IncomingCsvPayload?> {
  IncomingCsvController({
    MethodChannel? channel,
    bool autoInit = true,
  })  : _channel = channel ?? const MethodChannel(channelName),
        super(null) {
    if (autoInit) {
      Future<void>.microtask(init);
    }
  }

  static const channelName = 'com.example.trazofit/incoming_csv';
  final MethodChannel _channel;
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    try {
      _channel.setMethodCallHandler((call) async {
        if (call.method == 'onIncomingCsv') {
          _acceptPlatformPayload(call.arguments);
        }
      });
      final initial = await _channel.invokeMethod<dynamic>('consumeInitialCsv');
      if (initial != null) {
        _acceptPlatformPayload(initial);
      }
    } catch (_) {
      // Non-Android platforms & headless test bindings safely skip method channel calls.
    }
  }

  void _acceptPlatformPayload(dynamic raw) {
    if (raw is String) {
      receiveCsv(raw);
      return;
    }
    if (raw is Map) {
      final csv = raw['csv']?.toString() ?? '';
      final filename = raw['filename']?.toString() ?? '';
      receiveCsv(csv, filename: filename);
    }
  }

  void receiveCsv(String rawCsv, {String filename = ''}) {
    final normalized = normalizeCsvText(rawCsv);
    if (normalized.trim().isEmpty) {
      return;
    }
    state = IncomingCsvPayload(
      csvContent: normalized,
      filename: filename.trim(),
    );
  }

  IncomingCsvPayload? consume() {
    final current = state;
    if (current != null) {
      state = null;
    }
    return current;
  }

  void clear() {
    if (state != null) {
      state = null;
    }
  }
}

final incomingCsvProvider =
    StateNotifierProvider<IncomingCsvController, IncomingCsvPayload?>((ref) {
  return IncomingCsvController();
});
