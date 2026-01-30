import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';

class ApiService {
  static const String _baseUrlKey = 'baseUrl';

  static Future<String?> getBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_baseUrlKey);
  }

  static Future<void> setBaseUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_baseUrlKey, url);
  }

  static Future<bool> hasBaseUrl() async {
    final url = await getBaseUrl();
    return url != null && url.isNotEmpty;
  }

  static Future<bool> testConnection() async {
    try {
      final baseUrl = await getBaseUrl();
      if (baseUrl == null) return false;

      final response = await http
          .get(Uri.parse('$baseUrl/health'))
          .timeout(const Duration(seconds: 5));

      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  /// Scans an image and returns the result
  /// If [autoDetect] is true, the backend will determine the type (placeholder)
  static Future<ScanResult?> scanImage(
    File imageFile, {
    QuestionType type = QuestionType.unknown,
    int gridSize = 9,
  }) async {
    try {
      final baseUrl = await getBaseUrl();
      if (baseUrl == null) {
        throw Exception('Server URL not configured');
      }

      // Determine endpoint based on type
      // TODO: When auto-detect is implemented, use a unified endpoint
      String endpoint;
      if (type == QuestionType.unknown) {
        // Placeholder: default to grid for now
        // In the future, this will call an auto-detect endpoint
        endpoint = '/api/sudoku/scan';
      } else if (type == QuestionType.grid) {
        endpoint = '/api/sudoku/scan';
      } else {
        endpoint = '/api/polynomial/scan';
      }

      final uri = Uri.parse('$baseUrl$endpoint');

      var request = http.MultipartRequest('POST', uri)
        ..files.add(await http.MultipartFile.fromPath('image', imageFile.path));

      if (type == QuestionType.grid || type == QuestionType.unknown) {
        request.fields['grid_size'] = gridSize.toString();
      }

      final response = await request.send();
      final responseBody = await response.stream.bytesToString();

      if (response.statusCode != 200) {
        throw Exception('Server error: ${response.statusCode}');
      }

      final data = jsonDecode(responseBody);

      if (data.containsKey('error')) {
        throw Exception(data['error']);
      }

      // Parse response based on type
      QuestionType detectedType;
      List<dynamic> extractedValues;

      if (data.containsKey('grid')) {
        detectedType = QuestionType.grid;
        extractedValues = data['grid'];
      } else if (data.containsKey('polynomial')) {
        detectedType = QuestionType.polynomial;
        extractedValues = data['polynomial'];
      } else {
        throw Exception('Unknown response format');
      }

      return ScanResult(
        detectedType: detectedType,
        extractedValues: extractedValues,
        scannedAt: DateTime.now(),
        imagePath: imageFile.path,
      );
    } catch (e) {
      rethrow;
    }
  }

  /// Grades a scan result against an answer key
  static GradingResult gradeResult(ScanResult scanResult, AnswerKey answerKey) {
    int correct = 0;
    int total = 0;

    if (scanResult.detectedType == QuestionType.grid) {
      final grid = scanResult.extractedValues;
      final answers = answerKey.answers;
      List<List<bool>> correctness = [];

      for (int r = 0; r < grid.length && r < answers.length; r++) {
        List<bool> rowCorrectness = [];
        for (int c = 0; c < grid[r].length && c < answers[r].length; c++) {
          final scanned = grid[r][c];
          final expected = answers[r][c];

          // Skip empty cells (marked as "-" or 0 in answer key)
          if (expected == 0 || expected == '-') {
            rowCorrectness.add(true);
            continue;
          }

          total++;
          final isCorrect = scanned.toString() == expected.toString();
          if (isCorrect) correct++;
          rowCorrectness.add(isCorrect);
        }
        correctness.add(rowCorrectness);
      }

      return GradingResult(
        scanResult: scanResult,
        answerKey: answerKey,
        correctCount: correct,
        totalCount: total,
        gridCorrectness: correctness,
      );
    } else {
      // Polynomial grading
      final extracted = scanResult.extractedValues;
      final answers = answerKey.answers;
      List<bool> correctness = [];

      // Compare exponents and coefficients
      for (int i = 0; i < 2 && i < extracted.length && i < answers.length; i++) {
        for (int j = 0; j < extracted[i].length && j < answers[i].length; j++) {
          total++;
          final isCorrect =
              extracted[i][j].toString() == answers[i][j].toString();
          if (isCorrect) correct++;
          correctness.add(isCorrect);
        }
      }

      return GradingResult(
        scanResult: scanResult,
        answerKey: answerKey,
        correctCount: correct,
        totalCount: total,
        polynomialCorrectness: correctness,
      );
    }
  }
}