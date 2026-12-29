import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../models/task.dart';
import '../../services/api_service.dart';
import '../capture/capture_screen.dart';
import '../schedule/schedule_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.apiService, this.onSignOut});

  final ApiService? apiService;
  final Future<void> Function()? onSignOut;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final ApiService _api;
  List<Task> _tasks = [];
  bool _isLoading = true;
  String? _error;
  final Set<String> _busyTaskIds = {};

  int get _completedTasks =>
      _tasks.where((task) => task.status == TaskStatus.completed).length;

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
    _loadTasks();
  }

  Future<void> _loadTasks() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final records = await _api.fetchTasks();
      if (!mounted) return;
      setState(() {
        _tasks = records.map(Task.fromJson).toList()
          ..sort((a, b) {
            if (a.status == TaskStatus.completed &&
                b.status != TaskStatus.completed) return 1;
            if (b.status == TaskStatus.completed &&
                a.status != TaskStatus.completed) return -1;
            return b.priorityScore.compareTo(a.priorityScore);
          });
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _toggleTask(Task task, bool completed) async {
    setState(() => _busyTaskIds.add(task.id));
    try {
      final updated = await _api.updateTask(task.id, {
        'progress': completed ? 100 : 0,
        'status': completed ? 'completed' : 'pending',
      });
      if (!mounted) return;
      final replacement = Task.fromJson(updated);
      setState(() {
        final index = _tasks.indexWhere((item) => item.id == task.id);
        if (index != -1) _tasks[index] = replacement;
        _busyTaskIds.remove(task.id);
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _busyTaskIds.remove(task.id));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update task: $error')),
      );
    }
  }

  Future<void> _deleteTask(Task task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete task?'),
        content: Text('“${task.title}” will be permanently deleted.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _busyTaskIds.add(task.id));
    try {
      await _api.deleteTask(task.id);
      if (!mounted) return;
      setState(() {
        _tasks.removeWhere((item) => item.id == task.id);
        _busyTaskIds.remove(task.id);
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _busyTaskIds.remove(task.id));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete task: $error')),
      );
    }
  }

  Future<void> _openSchedule() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => ScheduleScreen(apiService: _api),
      ),
    );
  }

  Future<void> _openCapture() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => CaptureScreen(apiService: _api),
      ),
    );
    if (saved == true && mounted) _loadTasks();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final dateLabel = _weekday(now.weekday).toUpperCase();
    final activeTasks = _tasks.length - _completedTasks;

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _BrandMark(),
            SizedBox(width: 10),
            Text('actify'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Plan my day',
            onPressed: () => _openSchedule(),
            icon: const Icon(Icons.calendar_month_rounded),
          ),
          IconButton(
            tooltip: 'Refresh tasks',
            onPressed: _isLoading ? null : _loadTasks,
            icon: const Icon(Icons.refresh_rounded),
          ),
          if (widget.onSignOut != null)
            IconButton(
              tooltip: 'Sign out',
              onPressed: widget.onSignOut,
              icon: const Icon(Icons.logout_rounded),
            ),
          const Padding(
            padding: EdgeInsets.only(right: 18),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _StatusDot(),
                SizedBox(width: 7),
                Text(
                  'LIVE',
                  style: TextStyle(
                    color: ActifyTheme.textMuted,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final horizontal = constraints.maxWidth > 650 ? 32.0 : 20.0;
            return RefreshIndicator(
              onRefresh: _loadTasks,
              child: ListView(
                padding: EdgeInsets.fromLTRB(horizontal, 20, horizontal, 32),
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 680),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$dateLabel, YOUR WAY',
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                  color: ActifyTheme.textMuted,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.5,
                                ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Make room\nfor what matters.',
                            style: Theme.of(context).textTheme.headlineLarge,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Gather your tasks, find your focus, and take the next step.',
                            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                  color: ActifyTheme.textMuted,
                                ),
                          ),
                          const SizedBox(height: 28),
                          _ProgressCard(
                            completed: _completedTasks,
                            total: _tasks.length,
                            active: activeTasks,
                            isLoading: _isLoading,
                            error: _error,
                            tasks: _tasks,
                            busyTaskIds: _busyTaskIds,
                            onToggle: _toggleTask,
                            onDelete: _deleteTask,
                            onRetry: _loadTasks,
                          ),
                          const SizedBox(height: 30),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Capture something',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const Icon(Icons.arrow_downward_rounded, size: 17),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Start with what is on your mind.',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 16),
                          const _CaptureChoice(
                            icon: Icons.edit_note_rounded,
                            title: 'Write a note',
                            subtitle: 'An idea, task, or reminder',
                          ),
                          const _CaptureChoice(
                            icon: Icons.mic_none_rounded,
                            title: 'Record a voice note',
                            subtitle: 'Coming soon',
                          ),
                          const _CaptureChoice(
                            icon: Icons.image_outlined,
                            title: 'Add an image',
                            subtitle: 'Coming soon',
                          ),
                          const SizedBox(height: 18),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              onPressed: _openCapture,
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text('Start capturing'),
                                  SizedBox(width: 8),
                                  Icon(Icons.arrow_forward_rounded, size: 18),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          const Center(
                            child: Text(
                              'LESS NOISE. MORE INTENTION.',
                              style: TextStyle(
                                color: ActifyTheme.textMuted,
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.6,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  String _weekday(int weekday) {
    const days = [
      'Monday', 'Tuesday', 'Wednesday', 'Thursday',
      'Friday', 'Saturday', 'Sunday',
    ];
    return days[weekday - 1];
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) => Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: ActifyTheme.accent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(Icons.bolt_rounded,
            color: ActifyTheme.background, size: 19),
      );
}

class _StatusDot extends StatelessWidget {
  const _StatusDot();

  @override
  Widget build(BuildContext context) => Container(
        width: 6,
        height: 6,
        decoration: const BoxDecoration(
          color: ActifyTheme.accent,
          shape: BoxShape.circle,
        ),
      );
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({
    required this.completed,
    required this.total,
    required this.active,
    required this.isLoading,
    required this.error,
    required this.tasks,
    required this.busyTaskIds,
    required this.onToggle,
    required this.onDelete,
    required this.onRetry,
  });

  final int completed;
  final int total;
  final int active;
  final bool isLoading;
  final String? error;
  final List<Task> tasks;
  final Set<String> busyTaskIds;
  final void Function(Task, bool) onToggle;
  final ValueChanged<Task> onDelete;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final progress = total == 0 ? 0.0 : completed / total;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: ActifyTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: ActifyTheme.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.center_focus_strong_rounded,
                  color: ActifyTheme.accent, size: 18),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'YOUR TASKS',
                  style: TextStyle(
                    color: ActifyTheme.textMuted,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.3,
                  ),
                ),
              ),
              Text(
                '$completed / $total DONE',
                style: const TextStyle(
                  color: ActifyTheme.accent,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 5,
              backgroundColor: ActifyTheme.surfaceRaised,
              valueColor: const AlwaysStoppedAnimation<Color>(
                ActifyTheme.accent,
              ),
            ),
          ),
          const SizedBox(height: 18),
          if (isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(18),
                child: CircularProgressIndicator(),
              ),
            )
          else if (error != null)
            _MessageState(
              icon: Icons.cloud_off_outlined,
              title: 'Could not load your tasks',
              message: error!,
              actionLabel: 'Try again',
              onAction: onRetry,
            )
          else if (tasks.isEmpty)
            _MessageState(
              icon: Icons.inbox_outlined,
              title: 'A clear starting point.',
              message: 'Capture your first task and it will appear here.',
            )
          else ...[
            Text(
              active == 0 ? 'You showed up today.' : '$active tasks to focus on.',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontSize: 21,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              active == 0
                  ? 'Your list is clear. Take a moment to reset.'
                  : 'Small steps make a meaningful day.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            ...tasks.map((task) {
              final done = task.status == TaskStatus.completed;
              final busy = busyTaskIds.contains(task.id);
              return ListTile(
                key: ValueKey(task.id),
                contentPadding: EdgeInsets.zero,
                leading: busy
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Checkbox(
                        value: done,
                        onChanged: (value) =>
                            onToggle(task, value ?? false),
                        activeColor: ActifyTheme.accent,
                        checkColor: ActifyTheme.background,
                      ),
                title: Text(
                  task.title,
                  style: TextStyle(
                    color: done
                        ? ActifyTheme.textMuted
                        : ActifyTheme.textPrimary,
                    fontSize: 13,
                    decoration: done ? TextDecoration.lineThrough : null,
                  ),
                ),
                subtitle: Text(
                  '${task.priority.name.toUpperCase()}  ·  ${task.estimatedMinutes} min',
                  style: const TextStyle(
                    color: ActifyTheme.textMuted,
                    fontSize: 10,
                  ),
                ),
                trailing: PopupMenuButton<String>(
                  enabled: !busy,
                  onSelected: (value) {
                    if (value == 'delete') onDelete(task);
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'delete',
                      child: Text('Delete task'),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

class _MessageState extends StatelessWidget {
  const _MessageState({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          children: [
            Icon(icon, color: ActifyTheme.textMuted, size: 28),
            const SizedBox(height: 10),
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 5),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      );
}

class _CaptureChoice extends StatelessWidget {
  const _CaptureChoice({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 9),
        decoration: BoxDecoration(
          color: ActifyTheme.surface,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: ActifyTheme.outline),
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 5,
          ),
          leading: Icon(icon, size: 22, color: ActifyTheme.textMuted),
          title: Text(title,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              subtitle,
              style: const TextStyle(
                color: ActifyTheme.textMuted,
                fontSize: 11,
              ),
            ),
          ),
          trailing: const Icon(Icons.arrow_forward_rounded,
              size: 17, color: ActifyTheme.textMuted),
        ),
      );
}
