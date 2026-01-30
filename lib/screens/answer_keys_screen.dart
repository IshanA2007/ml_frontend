import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';
import '../models/models.dart';
import '../services/storage_service.dart';

class AnswerKeysScreen extends StatefulWidget {
  const AnswerKeysScreen({super.key});

  @override
  State<AnswerKeysScreen> createState() => _AnswerKeysScreenState();
}

class _AnswerKeysScreenState extends State<AnswerKeysScreen> {
  List<AnswerKey> _answerKeys = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAnswerKeys();
  }

  Future<void> _loadAnswerKeys() async {
    setState(() => _isLoading = true);
    final keys = await StorageService.getAnswerKeys();
    setState(() {
      _answerKeys = keys;
      _isLoading = false;
    });
  }

  Future<void> _deleteAnswerKey(AnswerKey key) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Answer Key'),
        content: Text('Are you sure you want to delete "${key.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await StorageService.deleteAnswerKey(key.id);
      _loadAnswerKeys();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Deleted "${key.name}"')),
        );
      }
    }
  }

  void _createNewKey() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const CreateAnswerKeyScreen(),
      ),
    ).then((_) => _loadAnswerKeys());
  }

  void _editKey(AnswerKey key) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EditAnswerKeyScreen(answerKey: key),
      ),
    ).then((_) => _loadAnswerKeys());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBackground,
      appBar: AppBar(
        title: const Text('Answer Keys'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            onPressed: _createNewKey,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.uvaOrange),
            )
          : _answerKeys.isEmpty
              ? EmptyState(
                  icon: Icons.key_off_rounded,
                  title: 'No Answer Keys',
                  subtitle: 'Create an answer key to start grading scanned images',
                  action: ElevatedButton.icon(
                    onPressed: _createNewKey,
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Create Answer Key'),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(20),
                  itemCount: _answerKeys.length,
                  itemBuilder: (context, index) {
                    final key = _answerKeys[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AnswerKeyTile(
                        answerKey: key,
                        onTap: () => _editKey(key),
                        onDelete: () => _deleteAnswerKey(key),
                      ),
                    );
                  },
                ),
      floatingActionButton: _answerKeys.isNotEmpty
          ? FloatingActionButton.extended(
              onPressed: _createNewKey,
              backgroundColor: AppTheme.uvaOrange,
              icon: const Icon(Icons.add_rounded),
              label: const Text('New Key'),
            )
          : null,
    );
  }
}

// Create New Answer Key Screen
class CreateAnswerKeyScreen extends StatefulWidget {
  const CreateAnswerKeyScreen({super.key});

  @override
  State<CreateAnswerKeyScreen> createState() => _CreateAnswerKeyScreenState();
}

class _CreateAnswerKeyScreenState extends State<CreateAnswerKeyScreen> {
  final _nameController = TextEditingController();
  QuestionType _selectedType = QuestionType.grid;
  int _gridSize = 9;

  bool _isSaving = false;

  Future<void> _createKey() async {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a name')),
      );
      return;
    }

    setState(() => _isSaving = true);

    final key = AnswerKey(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: _nameController.text.trim(),
      type: _selectedType,
      createdAt: DateTime.now(),
      answers: _selectedType == QuestionType.grid
          ? List.generate(_gridSize, (_) => List.generate(_gridSize, (_) => 0))
          : [[], []],
    );

    await StorageService.addAnswerKey(key);

    if (mounted) {
      Navigator.pop(context);
      // Open editor for the new key
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => EditAnswerKeyScreen(answerKey: key),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBackground,
      appBar: AppBar(
        title: const Text('Create Answer Key'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Name',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppTheme.darkText,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                hintText: 'e.g., Round 1 - Grid Questions',
              ),
            ),
            const SizedBox(height: 24),

            const Text(
              'Question Type',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppTheme.darkText,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                TypeChip(
                  type: QuestionType.grid,
                  selected: _selectedType == QuestionType.grid,
                  onTap: () => setState(() => _selectedType = QuestionType.grid),
                ),
                const SizedBox(width: 12),
                TypeChip(
                  type: QuestionType.polynomial,
                  selected: _selectedType == QuestionType.polynomial,
                  onTap: () =>
                      setState(() => _selectedType = QuestionType.polynomial),
                ),
              ],
            ),

            if (_selectedType == QuestionType.grid) ...[
              const SizedBox(height: 24),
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
                ),
                child: Slider(
                  value: _gridSize.toDouble(),
                  min: 4,
                  max: 16,
                  divisions: 12,
                  onChanged: (value) => setState(() => _gridSize = value.toInt()),
                ),
              ),
            ],

            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _createKey,
                child: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Create & Edit'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }
}

// Edit Answer Key Screen
class EditAnswerKeyScreen extends StatefulWidget {
  final AnswerKey answerKey;

  const EditAnswerKeyScreen({super.key, required this.answerKey});

  @override
  State<EditAnswerKeyScreen> createState() => _EditAnswerKeyScreenState();
}

class _EditAnswerKeyScreenState extends State<EditAnswerKeyScreen> {
  late List<dynamic> _answers;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    // Deep copy the answers
    if (widget.answerKey.type == QuestionType.grid) {
      _answers = (widget.answerKey.answers as List)
          .map((row) => List<dynamic>.from(row))
          .toList();
    } else {
      _answers = [
        List<dynamic>.from(widget.answerKey.answers[0]),
        List<dynamic>.from(widget.answerKey.answers[1]),
      ];
    }
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);

    final updatedKey = AnswerKey(
      id: widget.answerKey.id,
      name: widget.answerKey.name,
      type: widget.answerKey.type,
      createdAt: widget.answerKey.createdAt,
      answers: _answers,
    );

    await StorageService.updateAnswerKey(updatedKey);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Answer key saved')),
      );
      Navigator.pop(context);
    }
  }

  void _updateGridValue(int row, int col, String value) {
    final intValue = int.tryParse(value) ?? 0;
    setState(() {
      _answers[row][col] = intValue;
    });
  }

  void _addPolynomialTerm() {
    setState(() {
      (_answers[0] as List).add(0); // Exponent
      (_answers[1] as List).add(0); // Coefficient
    });
  }

  void _removePolynomialTerm(int index) {
    setState(() {
      (_answers[0] as List).removeAt(index);
      (_answers[1] as List).removeAt(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBackground,
      appBar: AppBar(
        title: Text(widget.answerKey.name),
        actions: [
          TextButton.icon(
            onPressed: _isSaving ? null : _save,
            icon: const Icon(Icons.save_rounded),
            label: const Text('Save'),
          ),
        ],
      ),
      body: widget.answerKey.type == QuestionType.grid
          ? _buildGridEditor()
          : _buildPolynomialEditor(),
    );
  }

  Widget _buildGridEditor() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tap a cell to edit the expected value (0 = ignored)',
            style: TextStyle(
              fontSize: 14,
              color: AppTheme.darkTextSecondary,
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Column(
                children: List.generate(_answers.length, (row) {
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(_answers[row].length, (col) {
                      final value = _answers[row][col];
                      return GestureDetector(
                        onTap: () => _showCellEditor(row, col),
                        child: Container(
                          width: 44,
                          height: 44,
                          margin: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: value == 0
                                ? AppTheme.darkSurface
                                : AppTheme.uvaOrange.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: value == 0
                                  ? AppTheme.darkBorder
                                  : AppTheme.uvaOrange.withOpacity(0.5),
                            ),
                          ),
                          child: Center(
                            child: Text(
                              value == 0 ? '-' : value.toString(),
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: value == 0
                                    ? AppTheme.darkTextSecondary
                                    : AppTheme.uvaOrange,
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showCellEditor(int row, int col) {
    final controller =
        TextEditingController(text: _answers[row][col].toString());

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Cell (${row + 1}, ${col + 1})'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Enter value (0 = ignored)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              _updateGridValue(row, col, controller.text);
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Widget _buildPolynomialEditor() {
    final exponents = _answers[0] as List;
    final coefficients = _answers[1] as List;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Define the polynomial terms (coefficient × x^exponent)',
            style: TextStyle(
              fontSize: 14,
              color: AppTheme.darkTextSecondary,
            ),
          ),
          const SizedBox(height: 16),

          if (coefficients.isEmpty)
            const EmptyState(
              icon: Icons.functions_rounded,
              title: 'No Terms',
              subtitle: 'Add polynomial terms below',
            )
          else
            ...List.generate(coefficients.length, (index) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AppCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            _buildTermInput(
                              label: 'Coef',
                              value: coefficients[index],
                              onChanged: (v) {
                                setState(() {
                                  coefficients[index] = int.tryParse(v) ?? 0;
                                });
                              },
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              '× x',
                              style: TextStyle(
                                fontSize: 18,
                                color: AppTheme.darkText,
                              ),
                            ),
                            _buildTermInput(
                              label: 'Exp',
                              value: exponents[index],
                              onChanged: (v) {
                                setState(() {
                                  exponents[index] = int.tryParse(v) ?? 0;
                                });
                              },
                              isSuperscript: true,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        color: AppTheme.error,
                        onPressed: () => _removePolynomialTerm(index),
                      ),
                    ],
                  ),
                ),
              );
            }),

          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _addPolynomialTerm,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add Term'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTermInput({
    required String label,
    required dynamic value,
    required ValueChanged<String> onChanged,
    bool isSuperscript = false,
  }) {
    return SizedBox(
      width: 60,
      child: TextField(
        controller: TextEditingController(text: value.toString()),
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: isSuperscript ? 14 : 18,
          fontWeight: FontWeight.bold,
          color: AppTheme.uvaOrange,
        ),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(fontSize: 12),
          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        ),
        onChanged: onChanged,
      ),
    );
  }
}