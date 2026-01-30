import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final ImagePicker _picker = ImagePicker();

  QuestionType _selectedType = QuestionType.unknown;
  int _gridSize = 9;
  File? _capturedImage;
  ScanResult? _scanResult;
  GradingResult? _gradingResult;
  AnswerKey? _selectedAnswerKey;
  List<AnswerKey> _answerKeys = [];

  bool _isScanning = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAnswerKeys();
  }

  Future<void> _loadAnswerKeys() async {
    final keys = await StorageService.getAnswerKeys();
    setState(() {
      _answerKeys = keys;
    });
  }

  Future<void> _takePicture() async {
    try {
      final pickedFile = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 90,
      );

      if (pickedFile != null) {
        setState(() {
          _capturedImage = File(pickedFile.path);
          _scanResult = null;
          _gradingResult = null;
          _error = null;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Failed to capture image: $e';
      });
    }
  }

  Future<void> _pickFromGallery() async {
    try {
      final pickedFile = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 90,
      );

      if (pickedFile != null) {
        setState(() {
          _capturedImage = File(pickedFile.path);
          _scanResult = null;
          _gradingResult = null;
          _error = null;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Failed to pick image: $e';
      });
    }
  }

  Future<void> _scanImage() async {
    if (_capturedImage == null) return;

    setState(() {
      _isScanning = true;
      _error = null;
    });

    try {
      final result = await ApiService.scanImage(
        _capturedImage!,
        type: _selectedType,
        gridSize: _gridSize,
      );

      setState(() {
        _scanResult = result;
        _isScanning = false;
      });

      // Auto-grade if answer key is selected
      if (_selectedAnswerKey != null && result != null) {
        _gradeResult();
      }
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isScanning = false;
      });
    }
  }

  void _gradeResult() {
    if (_scanResult == null || _selectedAnswerKey == null) return;

    final result = ApiService.gradeResult(_scanResult!, _selectedAnswerKey!);
    setState(() {
      _gradingResult = result;
    });
  }

  void _reset() {
    setState(() {
      _capturedImage = null;
      _scanResult = null;
      _gradingResult = null;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Type Selection
              const Text(
                'Question Type',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.darkText,
                ),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: QuestionType.values.map((type) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: TypeChip(
                        type: type,
                        selected: _selectedType == type,
                        onTap: () => setState(() => _selectedType = type),
                      ),
                    );
                  }).toList(),
                ),
              ),

              // Grid Size (only for grid type)
              if (_selectedType == QuestionType.grid ||
                  _selectedType == QuestionType.unknown) ...[
                const SizedBox(height: 20),
                Row(
                  children: [
                    const Text(
                      'Grid Size: ',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.darkText,
                      ),
                    ),
                    Text(
                      '$_gridSize × $_gridSize',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.uvaOrange,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: AppTheme.uvaOrange,
                    inactiveTrackColor: AppTheme.darkBorder,
                    thumbColor: AppTheme.uvaOrange,
                    overlayColor: AppTheme.uvaOrange.withOpacity(0.2),
                  ),
                  child: Slider(
                    value: _gridSize.toDouble(),
                    min: 4,
                    max: 16,
                    divisions: 12,
                    onChanged: (value) {
                      setState(() => _gridSize = value.toInt());
                    },
                  ),
                ),
              ],

              // Answer Key Selection
              const SizedBox(height: 20),
              const Text(
                'Answer Key (Optional)',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.darkText,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: AppTheme.darkSurface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.darkBorder),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<AnswerKey?>(
                    value: _selectedAnswerKey,
                    isExpanded: true,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    dropdownColor: AppTheme.darkCard,
                    hint: const Text(
                      'Select an answer key for grading',
                      style: TextStyle(color: AppTheme.darkTextSecondary),
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: null,
                        child: Text('None - Just scan'),
                      ),
                      ..._answerKeys.map((key) => DropdownMenuItem(
                            value: key,
                            child: Text(key.name),
                          )),
                    ],
                    onChanged: (value) {
                      setState(() => _selectedAnswerKey = value);
                      if (_scanResult != null && value != null) {
                        _gradeResult();
                      }
                    },
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Image Preview / Capture Area
              if (_capturedImage == null)
                _buildCaptureArea()
              else
                _buildImagePreview(),

              // Error Display
              if (_error != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.error.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.error.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: AppTheme.error),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _error!,
                          style: const TextStyle(color: AppTheme.error),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // Results
              if (_scanResult != null) ...[
                const SizedBox(height: 24),
                _buildResults(),
              ],

              const SizedBox(height: 100), // Space for bottom buttons
            ],
          ),
        ),

        // Bottom Action Buttons
        if (_capturedImage != null)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.darkBackground,
                border: Border(
                  top: BorderSide(color: AppTheme.darkBorder),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _reset,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Reset'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: _scanResult == null ? _scanImage : null,
                      icon: const Icon(Icons.document_scanner_rounded),
                      label: Text(_scanResult == null ? 'Scan Image' : 'Scanned'),
                    ),
                  ),
                ],
              ),
            ),
          ),

        // Loading Overlay
        if (_isScanning)
          const LoadingOverlay(message: 'Scanning image...'),
      ],
    );
  }

  Widget _buildCaptureArea() {
    return AppCard(
      child: Column(
        children: [
          Container(
            height: 200,
            decoration: BoxDecoration(
              color: AppTheme.darkSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppTheme.darkBorder,
                style: BorderStyle.solid,
              ),
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.add_a_photo_rounded,
                    size: 48,
                    color: AppTheme.darkTextSecondary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Capture or select an image',
                    style: TextStyle(
                      color: AppTheme.darkTextSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickFromGallery,
                  icon: const Icon(Icons.photo_library_rounded),
                  label: const Text('Gallery'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _takePicture,
                  icon: const Icon(Icons.camera_alt_rounded),
                  label: const Text('Camera'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildImagePreview() {
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.file(
              _capturedImage!,
              height: 200,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.check_circle_rounded,
                color: AppTheme.success,
                size: 20,
              ),
              const SizedBox(width: 8),
              const Text(
                'Image captured',
                style: TextStyle(
                  color: AppTheme.darkText,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: _takePicture,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Retake'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildResults() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Results',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppTheme.darkText,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.success.withOpacity(0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                _scanResult!.detectedType.displayName,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.success,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Score Display (if graded)
        if (_gradingResult != null) ...[
          AppCard(
            child: Row(
              children: [
                ScoreDisplay(result: _gradingResult!, large: true),
                const SizedBox(width: 24),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Graded against',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppTheme.darkTextSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _selectedAnswerKey!.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.darkText,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Extracted Values Grid
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Extracted Values',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.darkTextSecondary,
                ),
              ),
              const SizedBox(height: 12),
              _buildExtractedGrid(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildExtractedGrid() {
    if (_scanResult == null) return const SizedBox();

    final values = _scanResult!.extractedValues;

    if (_scanResult!.detectedType == QuestionType.grid) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Column(
          children: List.generate(values.length, (row) {
            return Row(
              children: List.generate(values[row].length, (col) {
                final value = values[row][col];
                final isCorrect = _gradingResult?.gridCorrectness?[row][col];

                Color bgColor = AppTheme.darkSurface;
                if (isCorrect == true) {
                  bgColor = AppTheme.success.withOpacity(0.2);
                } else if (isCorrect == false) {
                  bgColor = AppTheme.error.withOpacity(0.2);
                }

                return Container(
                  width: 36,
                  height: 36,
                  margin: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: isCorrect == true
                          ? AppTheme.success.withOpacity(0.5)
                          : isCorrect == false
                              ? AppTheme.error.withOpacity(0.5)
                              : AppTheme.darkBorder,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      value.toString() == '-' ? '' : value.toString(),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: value.toString() == '-'
                            ? AppTheme.darkTextSecondary
                            : AppTheme.darkText,
                      ),
                    ),
                  ),
                );
              }),
            );
          }),
        ),
      );
    } else {
      // Polynomial display
      if (values.isEmpty || values.length < 2) {
        return const Text('No polynomial data extracted');
      }

      final exponents = values[0] as List;
      final coefficients = values[1] as List;

      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: List.generate(coefficients.length, (index) {
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.darkSurface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppTheme.darkBorder),
            ),
            child: RichText(
              text: TextSpan(
                style: const TextStyle(
                  fontSize: 16,
                  color: AppTheme.darkText,
                ),
                children: [
                  TextSpan(
                    text: '${coefficients[index]}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const TextSpan(text: 'x'),
                  WidgetSpan(
                    child: Transform.translate(
                      offset: const Offset(0, -6),
                      child: Text(
                        '${exponents.length > index ? exponents[index] : '?'}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.uvaOrange,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      );
    }
  }
}