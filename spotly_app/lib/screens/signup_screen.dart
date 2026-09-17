import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import 'admin_dashboard_screen.dart';
import 'main_shell.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _authService = AuthService();

  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _errorMessage;
  Map<String, dynamic>? _fieldErrors;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleGoogleLogin() async {
    setState(() => _isLoading = true);
    try {
      final googleSignIn = GoogleSignIn(
        clientId: '649244593758-sr4cnbnb9iv4la7alv7teiho0bd2kbuv.apps.googleusercontent.com',
        scopes: ['email', 'profile'],
      );
      final account = await googleSignIn.signIn();
      if (account != null) {
        final auth = await account.authentication;
        await _authService.googleLogin(idToken: auth.idToken!);
        if (mounted) {
          final role = await _authService.getUserRole();
          final isAdmin = _authService.isAdminRole(role);
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => isAdmin ? const AdminDashboardScreen() : const MainShell()),
            (route) => false,
          );
        }
      }
    } catch (e) {
      if (mounted) setState(() => _errorMessage = 'Google sign-up failed: ${e.toString()}');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleSignup() async {
    if (!_validateForm()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _fieldErrors = null;
    });

    try {
      await _authService.register(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        displayName: _nameController.text.trim(),
      );
      if (mounted) {
        final role = await _authService.getUserRole();
        final isAdmin = _authService.isAdminRole(role);
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => isAdmin ? const AdminDashboardScreen() : const MainShell()),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          if (e is AuthException) {
            if (e.errors != null) {
              _fieldErrors = e.errors;
            } else {
              _errorMessage = e.message;
            }
          } else {
            _errorMessage = 'An error occurred';
          }
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  bool _validateForm() {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    Map<String, String> errors = {};

    if (name.isEmpty) errors['displayName'] = 'Full Name is required';
    if (email.isEmpty || !RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(email)) {
      errors['email'] = 'Valid email is required';
    }
    if (password.length < 8) errors['password'] = 'Password must be at least 8 characters';

    setState(() {
      _fieldErrors = errors.isNotEmpty ? errors : null;
    });

    return errors.isEmpty;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: SpotlyTheme.mainGradient,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'Spotly',
                    style: TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      color: SpotlyTheme.brandLavender,
                      letterSpacing: -1.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Join the community of vibe-seekers.',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.white.withOpacity(0.7),
                    ),
                  ),
                  const SizedBox(height: 48),

                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: SpotlyTheme.cardDecoration,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_errorMessage != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Text(
                              _errorMessage!,
                              style: const TextStyle(color: Colors.redAccent, fontSize: 14),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        
                        const Text('Full Name', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _nameController,
                          style: const TextStyle(color: Colors.white),
                          decoration: SpotlyTheme.inputDecoration(
                            hint: 'John Doe',
                            icon: Icons.person_outline,
                          ),
                        ),
                        if (_fieldErrors?['displayName'] != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(_fieldErrors!['displayName'][0] ?? _fieldErrors!['displayName'], style: const TextStyle(color: Colors.redAccent, fontSize: 12)),
                          ),
                        const SizedBox(height: 20),

                        const Text('Email Address', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _emailController,
                          style: const TextStyle(color: Colors.white),
                          keyboardType: TextInputType.emailAddress,
                          decoration: SpotlyTheme.inputDecoration(
                            hint: 'hello@spotly.app',
                            icon: Icons.mail_outline,
                          ),
                        ),
                        if (_fieldErrors?['email'] != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              _fieldErrors!['email'] is List ? _fieldErrors!['email'][0] : _fieldErrors!['email'], 
                              style: const TextStyle(color: Colors.redAccent, fontSize: 12)
                            ),
                          ),
                        const SizedBox(height: 20),

                        const Text('Password', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _passwordController,
                          style: const TextStyle(color: Colors.white),
                          obscureText: _obscurePassword,
                          decoration: SpotlyTheme.inputDecoration(
                            hint: '••••••••',
                            icon: Icons.lock_outline,
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                color: Colors.white.withOpacity(0.7),
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscurePassword = !_obscurePassword;
                                });
                              },
                            ),
                          ),
                        ),
                        if (_fieldErrors?['password'] != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              _fieldErrors!['password'] is List ? _fieldErrors!['password'][0] : _fieldErrors!['password'], 
                              style: const TextStyle(color: Colors.redAccent, fontSize: 12)
                            ),
                          ),
                        const SizedBox(height: 32),

                        ElevatedButton(
                          onPressed: _isLoading ? null : _handleSignup,
                          style: SpotlyTheme.primaryButton,
                          child: _isLoading 
                            ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: SpotlyTheme.textIndigo))
                            : const Text('Create Account'),
                        ),
                        const SizedBox(height: 24),

                        Row(
                          children: [
                            Expanded(child: Divider(color: Colors.white.withOpacity(0.2))),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: Text('Or continue with', style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12)),
                            ),
                            Expanded(child: Divider(color: Colors.white.withOpacity(0.2))),
                          ],
                        ),
                        const SizedBox(height: 24),

                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _isLoading ? null : _handleGoogleLogin,
                                style: SpotlyTheme.socialButton,
                                icon: const Icon(Icons.g_mobiledata, size: 24),
                                label: const Text('Google'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('Already have an account? ', style: TextStyle(color: Colors.white.withOpacity(0.7))),
                      GestureDetector(
                        onTap: () {
                          Navigator.of(context).pop();
                        },
                        child: const Text(
                          'Log In', 
                          style: TextStyle(color: SpotlyTheme.brandLavender, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
