import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../services/api_service.dart';
import '../../services/voice_service.dart';

class CaptureScreen extends StatefulWidget {
  const CaptureScreen({super.key, this.apiService});

  final ApiService? apiService;

  @override
  State<CaptureScreen> createState() => _CaptureScreenState();
}

class _CaptureScreenState extends State<CaptureScreen> {
  late final ApiService _api;
  final TextEditingController _inputController = TextEditingController();
  final VoiceService _voice = VoiceService();
  bool _isListening = false;
  bool _isSubmitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _api = widget.apiService ??
        ApiService(
          baseUrl: const String.fromEnvironment(
            'ACTIFY_API_URL',
            defaultValue: 'http://10.0.2.2:8000',
          ),
        );
  }

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Capture'),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          Text('Start anywhere.',
              style: Theme.of(context).textTheme.headlineLarge),
          const SizedBox(height: 10),
          Text(
            'Write what is on your mind. ACTIFY will turn it into a draft for you to review.',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: ActifyTheme.textMuted,
                ),
          ),
          const SizedBox(height: 24),
          TextField(
            key: const Key('capture_input'),
            controller: _inputController,
            minLines: 5,
            maxLines: 8,
            decoration: const InputDecoration(
              hintText: 'e.g. Finish the ML assignment by Friday...',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _isListening || _isSubmitting ? null : _recordVoice,
            icon: _isListening
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.mic_none_rounded),
            label: Text(_isListening ? 'Listening for 5 seconds...' : 'Dictate a task'),
          ),
          const SizedBox(height: 14),
          if (_error != null) ...[
            Text(
              _error!,
              key: const Key('capture_error'),
              style: const TextStyle(color: ActifyTheme.danger, fontSize: 12),
            ),
            const SizedBox(height: 12),
          ],
          FilledButton.icon(
            key: const Key('extract_task_button'),
            onPressed: _isSubmitting ? null : _extractTask,
            icon: _isSubmitting
                ? const SizedBox(
                    width: 17,
                    height: 17,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.auto_awesome_rounded, size: 18),
            label: Text(_isSubmitting ? 'Understanding...' : 'Understand note'),
          ),
          const SizedBox(height: 24),
          const _CaptureInfo(
            icon: Icons.shield_outlined,
            text: 'Nothing is saved until you review and confirm the task.',
          ),
        ],
      ),
    );
  }

  Future<void> _recordVoice() async {
    setState(() {
      _isListening = true;
      _error = null;
    });
    try {
      final transcript = await _voice.listenOnce();
      if (!mounted) return;
      if (transcript.trim().isEmpty) {
        setState(() => _error = 'No speech was detected. Try again or type your note.');
      } else {
        final current = _inputController.text.trim();
        _inputController.text = current.isEmpty
            ? transcript.trim()
            : '$current ${transcript.trim()}';
        _inputController.selection = TextSelection.fromPosition(
          TextPosition(offset: _inputController.text.length),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Voice input is unavailable. Check microphone permission or type your note.');
      }
    } finally {
      if (mounted) setState(() => _isListening = false);
    }
  }

  Future<void> _extractTask() async {
    final input = _inputController.text.trim();
    if (input.isEmpty) {
      setState(() => _error = 'Write a note before continuing.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    try {
      final result = await _api.extractTask(input);
      if (!mounted) return;
      final extracted = result['task'] is Map
          ? Map<String, dynamic>.from(result['task'] as Map)
          : result;
      final title = (extracted['title'] ?? extracted['task'] ?? input)
          .toString()
          .trim();
      if (title.isEmpty) {
        throw const FormatException(
          'No task title was found. Please edit your note.',
        );
      }
      await _reviewAndSave({
        'title': title,
        if (extracted['description'] != null)
          'description': extracted['description'].toString(),
        if (extracted['deadline'] != null)
          'deadline': extracted['deadline'].toString(),
        'estimated_minutes':
            (extracted['estimated_minutes'] as num?)?.toInt() ?? 30,
        'importance': (extracted['importance'] as num?)?.toInt() ?? 50,
        'source': 'text',
      });
    } catch (error) {
      if (mounted) {
        setState(() => _error = 'Could not understand this note. $error');
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _reviewAndSave(Map<String, dynamic> draft) async {
    final titleController =
        TextEditingController(text: draft['title'] as String);
    final descriptionController = TextEditingController(
      text: draft['description'] as String? ?? '',
    );
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Review task'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                key: const Key('review_title'),
                controller: titleController,
                decoration: const InputDecoration(labelText: 'Task title'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descriptionController,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
              const SizedBox(height: 8),
              const Text(
                'Check the details. You can edit them before saving.',
                style: TextStyle(color: ActifyTheme.textMuted, fontSize: 12),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('confirm_save_task'),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Confirm and save'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final title = titleController.text.trim();
      if (title.isEmpty) {
        setState(() => _error = 'A task title cannot be empty.');
      } else {
        final payload = Map<String, dynamic>.from(draft)
          ..['title'] = title
          ..['description'] = descriptionController.text.trim().isEmpty
              ? null
              : descriptionController.text.trim();
        try {
          await _api.createTask(payload);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Task saved.')),
            );
            Navigator.pop(context, true);
          }
        } catch (error) {
          if (mounted) setState(() => _error = 'Could not save task. $error');
        }
      }
    }
    titleController.dispose();
    descriptionController.dispose();
  }
}

class _CaptureInfo extends StatelessWidget {
  const _CaptureInfo({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: ActifyTheme.surface,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: ActifyTheme.outline),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: ActifyTheme.textMuted, size: 19),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: ActifyTheme.textMuted,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
