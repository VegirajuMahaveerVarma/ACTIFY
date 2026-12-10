import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiService {
  final String baseUrl;
  final http.Client _client;

  ApiService({required this.baseUrl, http.Client? client})
      : _client = client ?? http.Client();

  Future<Map<String, dynamic>> extractTask(String input) async {
    final response = await _client.post(
      Uri.parse('$baseUrl/api/ai/extract-task'),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({'input': input}),
    );
    return _decodeResponse(response, 'Task extraction');
  }

  Future<List<Map<String, dynamic>>> fetchTasks() async {
    final response = await _client.get(Uri.parse('$baseUrl/api/tasks/'));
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
      headers: const {'Content-Type': 'application/json'},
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
      headers: const {'Content-Type': 'application/json'},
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
    final response = await _client.delete(Uri.parse('$baseUrl/api/tasks/$taskId'));
    _decodeResponse(response, 'Deleting task');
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
}
