import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'app/config/app_config.dart';
import 'core/database/isar_service.dart';
import 'core/notifications/notification_service.dart';
import 'core/providers/app_providers.dart';
import 'core/supabase/supabase_service.dart';
import 'core/widgets/muscle_map_widget.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerMuscleMapLicense();

  const config = AppConfig.fromEnvironment();
  await SupabaseService.initialize(config);

  // Warm up heavy plugins (timezone DB & Isar) concurrently so runApp paints Frame 1 immediately.
  unawaited(
    NotificationService().initialize().catchError((Object error) {
      debugPrint('Notification init skipped: $error');
    }),
  );
  unawaited(
    IsarService.open().then<void>((_) {}).catchError((Object error) {
      debugPrint('Isar init skipped: $error');
    }),
  );

  runApp(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(config),
      ],
      child: const TrazofitApp(),
    ),
  );
}
