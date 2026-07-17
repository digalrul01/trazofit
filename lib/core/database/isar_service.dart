import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';

import 'app_cache_entry.dart';

abstract final class IsarService {
  static const _instanceName = 'trazofit';

  static Future<Isar> open() async {
    final existing = Isar.getInstance(_instanceName);
    if (existing != null && existing.isOpen) {
      return existing;
    }

    final directory = await getApplicationDocumentsDirectory();

    return Isar.open(
      const [
        AppCacheEntrySchema,
      ],
      directory: directory.path,
      name: _instanceName,
      inspector: false,
    );
  }
}
