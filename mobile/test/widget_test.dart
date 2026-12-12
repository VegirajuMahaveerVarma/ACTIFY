import 'dart:convert';

import 'package:actify/models/task.dart';
import 'package:actify/screens/home/home_screen.dart';
import 'package:actify/services/api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('dashboard displays the live empty state', (tester) async {
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/api/tasks/');
      return http.Response(jsonEncode({'tasks': []}), 200);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(
          apiService: ApiService(baseUrl: 'http://localhost:8000', client: client),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('actify'), findsOneWidget);
    expect(find.text('Make room\nfor what matters.'), findsOneWidget);
    expect(find.text('Capture something'), findsOneWidget);
    expect(find.text('A clear starting point.'), findsOneWidget);
  });

  test('task model parses API fields', () {
    final task = Task.fromJson({
      'id': 'task-1',
      'title': 'Prepare demo',
      'description': 'Finish the project demo',
      'priority_label': 'high',
      'priority_score': 82,
      'estimated_minutes': 45,
      'status': 'in_progress',
      'progress': 40,
      'source': 'text',
    });

    expect(task.title, 'Prepare demo');
    expect(task.priority, TaskPriority.high);
    expect(task.status, TaskStatus.inProgress);
    expect(task.priorityScore, 82);
    expect(task.estimatedMinutes, 45);
  });
}
