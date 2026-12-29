import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../screens/auth/auth_gate.dart';
import '../screens/home/home_screen.dart';
import '../services/api_service.dart';
import 'theme.dart';

class ActifyApp extends StatelessWidget {
  const ActifyApp({super.key, this.supabaseEnabled = false});

  final bool supabaseEnabled;

  @override
  Widget build(BuildContext context) {
    const apiUrl = String.fromEnvironment(
      'ACTIFY_API_URL',
      defaultValue: 'http://10.0.2.2:8000',
    );
    final api = ApiService(
      baseUrl: apiUrl,
      accessTokenProvider: supabaseEnabled
          ? () async =>
              Supabase.instance.client.auth.currentSession?.accessToken
          : null,
    );

    return MaterialApp(
      title: 'ACTIFY',
      debugShowCheckedModeBanner: false,
      theme: ActifyTheme.dark(),
      home: supabaseEnabled
          ? AuthGate(apiService: api)
          : HomeScreen(apiService: api),
    );
  }
}
