import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../services/api_service.dart';
import '../../widgets/next_action_card.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key, required this.apiService});
  final ApiService apiService;

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  int _availableMinutes = 240;
  bool _loading = false;
  String? _error;
  Map<String, dynamic>? _result;

  List<Map<String, dynamic>> get _items {
    final raw = _result?['schedule'];
    if (raw is! List) return const [];
    return raw.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList();
  }

  List<Map<String, dynamic>> get _unscheduled {
    final raw = _result?['unscheduled_tasks'];
    if (raw is! List) return const [];
    return raw.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList();
  }

  Future<void> _buildPlan() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final previousIds = _items
          .map((item) => item['id']?.toString())
          .whereType<String>()
          .toList();
      final response = previousIds.isEmpty
          ? await widget.apiService.generateSchedule(
              startAt: DateTime.now(),
              availableMinutes: _availableMinutes,
            )
          : await widget.apiService.replanSchedule(
              startAt: DateTime.now(),
              availableMinutes: _availableMinutes,
              previousScheduleIds: previousIds,
            );
      if (!mounted) return;
      setState(() {
        _result = response;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  String _timeLabel(dynamic value) {
    final parsed = DateTime.tryParse(value?.toString() ?? '');
    if (parsed == null) return '--:--';
    final local = parsed.toLocal();
    final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    return '$hour:$minute ${local.hour < 12 ? 'AM' : 'PM'}';
  }

  String _reason(String? value) {
    switch (value) {
      case 'insufficient_time':
        return 'Does not fit in the available time';
      case 'deadline_conflict':
        return 'Would finish after its deadline';
      case 'invalid_duration':
        return 'Needs a valid time estimate';
      default:
        return 'Not scheduled';
    }
  }

  @override
  Widget build(BuildContext context) {
    final next = _result?['next_best_action'];
    final nextAction = next is Map ? Map<String, dynamic>.from(next) : null;
    final changes = _result?['changes'];
    final added = changes is Map && changes['added'] is List
        ? (changes['added'] as List).length
        : 0;
    final removed = changes is Map && changes['removed'] is List
        ? (changes['removed'] as List).length
        : 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Your plan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          Text('Make the next few hours count.',
              style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(
            'ACTIFY fits your highest-priority tasks into the time you have.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: ActifyTheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: ActifyTheme.outline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('AVAILABLE TIME',
                    style: TextStyle(
                      color: ActifyTheme.textMuted,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    )),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [60, 120, 180, 240, 360].map((minutes) {
                    return ChoiceChip(
                      label: Text(minutes < 60 ? '$minutes min' : '${minutes ~/ 60} hr'),
                      selected: _availableMinutes == minutes,
                      onSelected: _loading
                          ? null
                          : (_) => setState(() => _availableMinutes = minutes),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _loading ? null : _buildPlan,
                    icon: _loading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.auto_awesome_rounded, size: 18),
                    label: Text(_loading
                        ? 'Building your plan...'
                        : _items.isEmpty
                            ? 'Build my plan'
                            : 'Replan my time'),
                  ),
                ),
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 16),
            Text(_error!, style: const TextStyle(color: ActifyTheme.danger)),
          ],
          if (_result != null) ...[
            const SizedBox(height: 22),
            if (nextAction != null)
              NextActionCard(
                title: nextAction['title']?.toString() ?? 'Your next task',
                subtitle: (nextAction['priority_reason']?.toString().isNotEmpty ?? false)
                    ? nextAction['priority_reason'].toString()
                    : 'Selected using priority, deadline and available time.',
              )
            else
              const NextActionCard(
                title: 'No task fits right now.',
                subtitle: 'Add a task or increase the available time to build a plan.',
              ),
            if (changes is Map && (added > 0 || removed > 0)) ...[
              const SizedBox(height: 12),
              Text('Plan updated: $added added, $removed removed.',
                  style: Theme.of(context).textTheme.bodyMedium),
            ],
            const SizedBox(height: 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('SCHEDULE', style: Theme.of(context).textTheme.titleLarge),
                Text(
                  '${_result?['scheduled_minutes'] ?? 0} / $_availableMinutes MIN',
                  style: const TextStyle(
                    color: ActifyTheme.accent,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_items.isEmpty)
              const Text('Nothing could be scheduled in this time window.',
                  style: TextStyle(color: ActifyTheme.textMuted))
            else
              ..._items.map((item) {
                final title = item['title']?.toString() ?? 'Untitled task';
                final duration = item['estimated_minutes'] ?? 0;
                final priority = (item['priority_label'] ??
                        item['priority'] ??
                        'medium')
                    .toString()
                    .toUpperCase();
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: ActifyTheme.surface,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: ActifyTheme.outline),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 82,
                        child: Text(
                          '${_timeLabel(item['start'])}\n${_timeLabel(item['end'])}',
                          style: const TextStyle(
                            color: ActifyTheme.accent,
                            height: 1.55,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title,
                                style: const TextStyle(fontWeight: FontWeight.w700)),
                            const SizedBox(height: 4),
                            Text('$duration min · $priority',
                                style: const TextStyle(
                                  color: ActifyTheme.textMuted,
                                  fontSize: 10,
                                )),
                          ],
                        ),
                      ),
                      const Icon(Icons.check_circle_outline_rounded,
                          color: ActifyTheme.textMuted, size: 18),
                    ],
                  ),
                );
              }),
            if (_unscheduled.isNotEmpty) ...[
              const SizedBox(height: 18),
              Text('NOT IN THIS PLAN',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 10),
              ..._unscheduled.map((item) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(item['title']?.toString() ?? 'Untitled task'),
                    subtitle: Text(
                      _reason(item['schedule_reason']?.toString()),
                      style: const TextStyle(
                          color: ActifyTheme.textMuted, fontSize: 11),
                    ),
                    leading: const Icon(Icons.schedule_outlined, size: 19),
                  )),
            ],
          ],
        ],
      ),
    );
  }
}
