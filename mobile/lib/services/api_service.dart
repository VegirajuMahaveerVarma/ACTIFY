import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiService {
  final String baseUrl;
  final http.Client _client;
  final Future<String?> Function()? accessTokenProvider;

  ApiService({
    required this.baseUrl,
    http.Client? client,
    this.accessTokenProvider,
  }) : _client = client ?? http.Client();

  Future<Map<String, String>> _headers({bool json = false}) async {
    final headers = <String, String>{};
    if (json) headers['Content-Type'] = 'application/json';
    final token = await accessTokenProvider?.call();
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  Future<Map<String, dynamic>> extractTask(String input) async {
    final response = await _client.post(
      Uri.parse('$baseUrl/api/ai/extract-task'),
      headers: await _headers(json: true),
      body: jsonEncode({'input': input}),
    );
    return _decodeResponse(response, 'Task extraction');
  }

  Future<List<Map<String, dynamic>>> fetchTasks() async {
    final response = await _client.get(
      Uri.parse('$baseUrl/api/tasks/'),
      headers: await _headers(),
    );
    final body = _decodeResponse(response, 'Loading tasks');
    final tasks = body['tasks'];
    if (tasks is! List) {
      throw const FormatException('The tasks response is not a list.');
    }
    return tasks
        .whereType<Map>()
        .map((task) => Map<String, dynamic>.from(task))
        .toList(growable: false);
  }

  Future<Map<String, dynamic>> createTask(Map<String, dynamic> task) async {
    final response = await _client.post(
      Uri.parse('$baseUrl/api/tasks/'),
      headers: await _headers(json: true),
      body: jsonEncode(task),
    );
    final body = _decodeResponse(response, 'Saving task');
    final created = body['task'];
    if (created is! Map) {
      throw const FormatException('The create-task response is invalid.');
    }
    return Map<String, dynamic>.from(created);
  }

  Future<Map<String, dynamic>> updateTask(
    String taskId,
    Map<String, dynamic> changes,
  ) async {
    final response = await _client.patch(
      Uri.parse('$baseUrl/api/tasks/$taskId'),
      headers: await _headers(json: true),
      body: jsonEncode(changes),
    );
    final body = _decodeResponse(response, 'Updating task');
    final updated = body['task'];
    if (updated is! Map) {
      throw const FormatException('The update-task response is invalid.');
    }
    return Map<String, dynamic>.from(updated);
  }

  Future<void> deleteTask(String taskId) async {
    final response = await _client.delete(
      Uri.parse('$baseUrl/api/tasks/$taskId'),
      headers: await _headers(),
    );
    _decodeResponse(response, 'Deleting task');
  }

  Future<Map<String, dynamic>> generateSchedule({
    required DateTime startAt,
    required int availableMinutes,
  }) async {
    final response = await _client.post(
      Uri.parse('$baseUrl/api/schedule/generate'),
      headers: await _headers(json: true),
      body: jsonEncode({
        'start_at': startAt.toUtc().toIso8601String(),
        'available_minutes': availableMinutes,
      }),
    );
    return _decodeResponse(response, 'Generating your plan');
  }

  Future<Map<String, dynamic>> replanSchedule({
    required DateTime startAt,
    required int availableMinutes,
    required List<String> previousScheduleIds,
  }) async {
    final response = await _client.post(
      Uri.parse('$baseUrl/api/schedule/replan'),
      headers: await _headers(json: true),
      body: jsonEncode({
        'start_at': startAt.toUtc().toIso8601String(),
        'available_minutes': availableMinutes,
        'previous_schedule_ids': previousScheduleIds,
      }),
    );
    return _decodeResponse(response, 'Updating your plan');
  }

  Map<String, dynamic> _decodeResponse(http.Response response, String operation) {
    dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw FormatException('$operation returned an invalid response.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final detail = decoded is Map ? decoded['detail'] : null;
      throw Exception('$operation failed (${response.statusCode})'
          '${detail == null ? '' : ': $detail'}');
    }
    if (decoded is! Map<String, dynamic>) {
      throw FormatException('$operation returned an unexpected response.');
    }
    return decoded;
  }

  void close() => _client.close();
}
