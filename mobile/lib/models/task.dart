enum TaskPriority { low, medium, high }

enum TaskStatus { pending, inProgress, completed }

class Task {
  final String id;
  final String title;
  final String? description;
  final DateTime? deadline;
  final int estimatedMinutes;
  final TaskPriority priority;
  final TaskStatus status;
  final String source;
  final int progress;
  final int priorityScore;
  final String? priorityReason;

  const Task({
    required this.id,
    required this.title,
    this.description,
    this.deadline,
    this.estimatedMinutes = 30,
    this.priority = TaskPriority.medium,
    this.status = TaskStatus.pending,
    this.source = 'manual',
    this.progress = 0,
    this.priorityScore = 0,
    this.priorityReason,
  });

  factory Task.fromJson(Map<String, dynamic> json) {
    final rawDeadline = json['deadline'] as String?;
    return Task(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String?,
      deadline: rawDeadline == null ? null : DateTime.tryParse(rawDeadline),
      estimatedMinutes: (json['estimated_minutes'] as num?)?.toInt() ?? 30,
      priority: _parsePriority(
        (json['priority_label'] ?? json['priority']) as String?,
      ),
      status: _parseStatus(json['status'] as String?),
      source: json['source'] as String? ?? 'manual',
      progress: (json['progress'] as num?)?.toInt() ?? 0,
      priorityScore: (json['priority_score'] as num?)?.toInt() ?? 0,
      priorityReason: json['priority_reason'] as String?,
    );
  }

  Map<String, dynamic> toCreateJson() => {
        'title': title,
        if (description != null) 'description': description,
        if (deadline != null) 'deadline': deadline!.toUtc().toIso8601String(),
        'estimated_minutes': estimatedMinutes,
        'priority': priority.name,
        'source': source,
        'progress': progress,
      };

  static TaskPriority _parsePriority(String? value) =>
      TaskPriority.values.firstWhere(
        (item) => item.name == value,
        orElse: () => TaskPriority.medium,
      );

  static TaskStatus _parseStatus(String? value) {
    switch (value) {
      case 'in_progress':
        return TaskStatus.inProgress;
      case 'completed':
        return TaskStatus.completed;
      default:
        return TaskStatus.pending;
    }
  }
}
