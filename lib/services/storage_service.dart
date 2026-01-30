import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';

class StorageService {
  static const String _answerKeysKey = 'answer_keys';

  static Future<List<AnswerKey>> getAnswerKeys() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_answerKeysKey);

    if (jsonString == null || jsonString.isEmpty) {
      return [];
    }

    try {
      final List<dynamic> jsonList = jsonDecode(jsonString);
      return jsonList.map((json) => AnswerKey.fromJson(json)).toList();
    } catch (e) {
      return [];
    }
  }

  static Future<void> saveAnswerKeys(List<AnswerKey> keys) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = keys.map((key) => key.toJson()).toList();
    await prefs.setString(_answerKeysKey, jsonEncode(jsonList));
  }

  static Future<void> addAnswerKey(AnswerKey key) async {
    final keys = await getAnswerKeys();
    keys.add(key);
    await saveAnswerKeys(keys);
  }

  static Future<void> updateAnswerKey(AnswerKey key) async {
    final keys = await getAnswerKeys();
    final index = keys.indexWhere((k) => k.id == key.id);
    if (index != -1) {
      keys[index] = key;
      await saveAnswerKeys(keys);
    }
  }

  static Future<void> deleteAnswerKey(String id) async {
    final keys = await getAnswerKeys();
    keys.removeWhere((k) => k.id == id);
    await saveAnswerKeys(keys);
  }

  static Future<AnswerKey?> getAnswerKeyById(String id) async {
    final keys = await getAnswerKeys();
    try {
      return keys.firstWhere((k) => k.id == id);
    } catch (e) {
      return null;
    }
  }
} 