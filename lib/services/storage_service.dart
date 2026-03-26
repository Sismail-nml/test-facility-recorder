import 'package:hive_flutter/hive_flutter.dart';

class StorageService {
  static const _boxName = 'recordings';

  static Box get _box => Hive.box(_boxName);

  static Future<void> save(Map<String, dynamic> recording) async {
    await _box.put(recording['id'], recording);
  }

  static List<Map<String, dynamic>> getAll() {
    return _box.values
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList()
      ..sort((a, b) => DateTime.parse(b['recordedAt'] as String)
          .compareTo(DateTime.parse(a['recordedAt'] as String)));
  }

  static Future<void> delete(String id) async {
    await _box.delete(id);
  }
}
