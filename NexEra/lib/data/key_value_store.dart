/// Minimal synchronous-read key/value store (backed by shared_preferences
/// in the app, by a map in tests).
abstract class KeyValueStore {
  String? getString(String key);
  int? getInt(String key);
  bool containsKey(String key);
  Future<void> setString(String key, String value);
  Future<void> setInt(String key, int value);
}

class MemoryKeyValueStore implements KeyValueStore {
  final Map<String, Object> _map = <String, Object>{};

  @override
  String? getString(String key) => _map[key] as String?;

  @override
  int? getInt(String key) => _map[key] as int?;

  @override
  bool containsKey(String key) => _map.containsKey(key);

  @override
  Future<void> setString(String key, String value) async => _map[key] = value;

  @override
  Future<void> setInt(String key, int value) async => _map[key] = value;
}
