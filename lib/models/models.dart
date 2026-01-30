import 'package:flutter/material.dart';

enum QuestionType {
  grid,
  polynomial,
  unknown,
}

extension QuestionTypeExtension on QuestionType {
  String get displayName {
    switch (this) {
      case QuestionType.grid:
        return 'Grid';
      case QuestionType.polynomial:
        return 'Polynomial';
      case QuestionType.unknown:
        return 'Auto-Detect';
    }
  }

  String get description {
    switch (this) {
      case QuestionType.grid:
        return 'Sudoku-style digit grids';
      case QuestionType.polynomial:
        return 'Coefficient and exponent boxes';
      case QuestionType.unknown:
        return 'Automatically determine type';
    }
  }

  IconData get icon {
    switch (this) {
      case QuestionType.grid:
        return Icons.grid_on_rounded;
      case QuestionType.polynomial:
        return Icons.functions_rounded;
      case QuestionType.unknown:
        return Icons.auto_awesome_rounded;
    }
  }
}

class AnswerKey {
  final String id;
  final String name;
  final QuestionType type;
  final DateTime createdAt;
  final List<dynamic> answers; // Grid: List<List<int>>, Polynomial: List<List<int>>

  AnswerKey({
    required this.id,
    required this.name,
    required this.type,
    required this.createdAt,
    required this.answers,
  });

  factory AnswerKey.empty(String name, QuestionType type) {
    return AnswerKey(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      type: type,
      createdAt: DateTime.now(),
      answers: type == QuestionType.grid
          ? List.generate(9, (_) => List.generate(9, (_) => 0))
          : [[], []], // [exponents, coefficients]
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type.index,
        'createdAt': createdAt.toIso8601String(),
        'answers': answers,
      };

  factory AnswerKey.fromJson(Map<String, dynamic> json) => AnswerKey(
        id: json['id'],
        name: json['name'],
        type: QuestionType.values[json['type']],
        createdAt: DateTime.parse(json['createdAt']),
        answers: json['answers'],
      );
}

class ScanResult {
  final QuestionType detectedType;
  final List<dynamic> extractedValues;
  final DateTime scannedAt;
  final String? imagePath;
  final double? confidence;

  ScanResult({
    required this.detectedType,
    required this.extractedValues,
    required this.scannedAt,
    this.imagePath,
    this.confidence,
  });
}

class GradingResult {
  final ScanResult scanResult;
  final AnswerKey answerKey;
  final int correctCount;
  final int totalCount;
  final List<List<bool>>? gridCorrectness; // For grid type
  final List<bool>? polynomialCorrectness; // For polynomial type

  GradingResult({
    required this.scanResult,
    required this.answerKey,
    required this.correctCount,
    required this.totalCount,
    this.gridCorrectness,
    this.polynomialCorrectness,
  });

  double get percentage => totalCount > 0 ? (correctCount / totalCount) * 100 : 0;

  String get grade {
    if (percentage >= 90) return 'A';
    if (percentage >= 80) return 'B';
    if (percentage >= 70) return 'C';
    if (percentage >= 60) return 'D';
    return 'F';
  }
}