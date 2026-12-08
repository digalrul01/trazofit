// ignore_for_file: invalid_use_of_protected_member

import 'package:isar/isar.dart';

class AppCacheEntry {
  AppCacheEntry({
    this.id = Isar.autoIncrement,
    required this.cacheKey,
    required this.payloadJson,
    required this.updatedAt,
  });

  Id id;
  String cacheKey;
  String payloadJson;
  DateTime updatedAt;
}

// Preserves generated-style Isar collection schema identifier referenced by IsarService.
// ignore: constant_identifier_names
const AppCacheEntrySchema = CollectionSchema<AppCacheEntry>(
  id: 420109001,
  name: 'AppCacheEntry',
  idName: 'id',
  properties: {
    'cacheKey': PropertySchema(
      id: 0,
      name: 'cacheKey',
      type: IsarType.string,
    ),
    'payloadJson': PropertySchema(
      id: 1,
      name: 'payloadJson',
      type: IsarType.string,
    ),
    'updatedAt': PropertySchema(
      id: 2,
      name: 'updatedAt',
      type: IsarType.dateTime,
    ),
  },
  estimateSize: _appCacheEntryEstimateSize,
  serialize: _appCacheEntrySerialize,
  deserialize: _appCacheEntryDeserialize,
  deserializeProp: _appCacheEntryDeserializeProp,
  indexes: {},
  links: {},
  embeddedSchemas: {},
  getId: _appCacheEntryGetId,
  getLinks: _appCacheEntryGetLinks,
  attach: _appCacheEntryAttach,
  version: Isar.version,
);

int _appCacheEntryEstimateSize(
  AppCacheEntry object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  bytesCount += 3 + object.cacheKey.length * 3;
  bytesCount += 3 + object.payloadJson.length * 3;
  return bytesCount;
}

void _appCacheEntrySerialize(
  AppCacheEntry object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeString(offsets[0], object.cacheKey);
  writer.writeString(offsets[1], object.payloadJson);
  writer.writeDateTime(offsets[2], object.updatedAt);
}

AppCacheEntry _appCacheEntryDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  return AppCacheEntry(
    id: id,
    cacheKey: reader.readString(offsets[0]),
    payloadJson: reader.readString(offsets[1]),
    updatedAt: reader.readDateTime(offsets[2]),
  );
}

dynamic _appCacheEntryDeserializeProp(
  IsarReader reader,
  int propertyId,
  int offset,
  Map<Type, List<int>> allOffsets,
) {
  return switch (propertyId) {
    0 => reader.readString(offset),
    1 => reader.readString(offset),
    2 => reader.readDateTime(offset),
    _ => throw IsarError('Unknown property id $propertyId'),
  };
}

Id _appCacheEntryGetId(AppCacheEntry object) => object.id;

List<IsarLinkBase<dynamic>> _appCacheEntryGetLinks(AppCacheEntry object) {
  return const [];
}

void _appCacheEntryAttach(
  IsarCollection<dynamic> collection,
  Id id,
  AppCacheEntry object,
) {
  object.id = id;
}
