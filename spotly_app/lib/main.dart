import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'screens/admin_dashboard_screen.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell.dart';
import 'services/auth_service.dart';

void main() {
  runApp(const SpotlyApp());
}

class SpotlyApp extends StatelessWidget {
  const SpotlyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Spotly',
      theme: ThemeData(
        fontFamily: 'Roboto',
        primarySwatch: Colors.indigo,
      ),
      home: const StartupGate(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class StartupGate extends StatefulWidget {
  const StartupGate({super.key});

  @override
  State<StartupGate> createState() => _StartupGateState();
}

class _StartupGateState extends State<StartupGate> {
  final _storage = const FlutterSecureStorage();
  final _authService = AuthService();
  bool _checking = true;
  bool _hasSession = false;
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    try {
      final token = await _storage.read(key: 'accessToken');
      if (token != null && token.isNotEmpty) {
        final role = await _authService.getUserRole();
        if (mounted) {
          setState(() {
            _hasSession = true;
            _isAdmin = _authService.isAdminRole(role);
            _checking = false;
          });
        }
      } else {
        if (mounted) setState(() => _checking = false);
      }
    } catch (_) {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: Colors.black26),
        ),
      );
    }
    if (!_hasSession) return const LoginScreen();
    return _isAdmin ? const AdminDashboardScreen() : const MainShell();
  }
}