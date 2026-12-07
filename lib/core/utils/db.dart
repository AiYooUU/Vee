import 'package:shared_preferences/shared_preferences.dart';

class DB {
  late SharedPreferencesWithCache _prefs;
  // 单例模式
  static final DB _instance = DB._internal();
  factory DB() => _instance;
  DB._internal();

  /// 初始化SharedPreferences
  Future<void> init() async {
    _prefs = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(),
    );
  }

  /// 保存数据
  Future<void> save<T>(String key, T value) async {
    if (value is String) {
      return _prefs.setString(key, value);
    } else if (value is int) {
      return _prefs.setInt(key, value);
    } else if (value is double) {
      return _prefs.setDouble(key, value);
    } else if (value is bool) {
      return _prefs.setBool(key, value);
    } else if (value is List<String>) {
      return _prefs.setStringList(key, value);
    } else {
      throw UnsupportedError(T.toString());
    }
  }

  /// 读取数据
  T? get<T>(String key, {T? defaultValue}) {
    dynamic value;
    if (T == String) {
      value = _prefs.getString(key);
    } else if (T == int) {
      value = _prefs.getInt(key);
    } else if (T == double) {
      value = _prefs.getDouble(key);
    } else if (T == bool) {
      value = _prefs.getBool(key);
    } else if (T == List<String>) {
      value = _prefs.getStringList(key);
    } else {
      throw UnsupportedError(T.toString());
    }
    return value ?? defaultValue;
  }

  /// 删除数据
  Future<void> remove(String key) async {
    return await _prefs.remove(key);
  }

  /// 清空所有数据
  Future<void> clear() async {
    return await _prefs.clear();
  }

  /// 检查是否存在key
  bool containsKey(String key) {
    return _prefs.containsKey(key);
  }
}
