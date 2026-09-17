import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../theme.dart';
import '../services/user_service.dart';
import 'admin_dashboard_screen.dart';
import 'login_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _storage = const FlutterSecureStorage();
  final UserService _userService = UserService();

  bool _isPublic = true;
  bool _notifications = true;
  String _role = 'user';
  Map<String, dynamic>? _profile;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final profile = await _userService.getMyProfile();
      setState(() {
        _profile = profile;
        _isPublic = profile['isProfilePublic'] as bool? ?? true;
        _role = profile['role'] as String? ?? 'user';
      });
    } catch (_) {
      setState(() => _profile = null);
    }
  }

  Future<void> _logout() async {
    await _storage.deleteAll();
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.redAccent : SpotlyTheme.backgroundNavy,
      ),
    );
  }

  Future<void> _showEditNameDialog(String currentValue) async {
    final controller = TextEditingController(text: currentValue);
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: SpotlyTheme.backgroundSlate,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Edit Profile Name', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white),
          decoration: SpotlyTheme.inputDecoration(hint: 'Profile Name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            style: SpotlyTheme.primaryButton,
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (result != null && result.isNotEmpty) {
      try {
        await _userService.updateProfile(displayName: result);
        _showSnack('Profile name updated');
        await _loadProfile();
      } catch (_) {
        _showSnack('Failed to update name', isError: true);
      }
    }
  }

  Future<void> _showPasswordDialog() async {
    final currentController = TextEditingController();
    final newController = TextEditingController();
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: SpotlyTheme.backgroundSlate,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Change Password', style: TextStyle(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: currentController,
              obscureText: true,
              style: const TextStyle(color: Colors.white),
              decoration: SpotlyTheme.inputDecoration(hint: 'Current password', icon: Icons.lock_outline),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: newController,
              obscureText: true,
              style: const TextStyle(color: Colors.white),
              decoration: SpotlyTheme.inputDecoration(hint: 'New password (min 6 chars)', icon: Icons.lock_reset),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: SpotlyTheme.primaryButton,
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (saved == true) {
      if (newController.text.length < 6) {
        _showSnack('New password must be at least 6 characters', isError: true);
        return;
      }
      try {
        await _userService.changePassword(
          currentPassword: currentController.text,
          newPassword: newController.text,
        );
        _showSnack('Password changed');
      } catch (_) {
        _showSnack('Failed to change password. Check your current password.', isError: true);
      }
    }
  }

  Future<void> _togglePublicProfile(bool value) async {
    setState(() => _isPublic = value);
    try {
      await _userService.updateProfile(isProfilePublic: value);
    } catch (_) {
      setState(() => _isPublic = !value);
      _showSnack('Failed to update privacy', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = _profile?['displayName'] ?? 'Spotly Explorer';
    final email = _profile?['email'] ?? 'Not available';
    final isAdmin = _role == 'admin' || _role == 'mod';

    return Scaffold(
      body: Container(
        decoration: SpotlyTheme.mainGradient,
        child: SafeArea(
          child: Column(
            children: [
              AppBar(
                backgroundColor: Colors.transparent,
                elevation: 0,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
                title: const Text(
                  'Settings',
                  style: TextStyle(color: SpotlyTheme.brandLavender, fontWeight: FontWeight.bold),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      _buildProfileHeader(name, email),
                      const SizedBox(height: 32),
                      _buildSection('Account', [
                        _buildSettingItem('Edit Profile Name', Icons.person, subtitle: name, onTap: () => _showEditNameDialog(name)),
                        _buildSettingItem('Change Password', Icons.lock, onTap: _showPasswordDialog),
                      ]),
                      const SizedBox(height: 24),
                      _buildSection('Privacy', [
                        _buildToggleItem('Public Profile', Icons.visibility, _isPublic, _togglePublicProfile),
                      ]),
                      const SizedBox(height: 24),
                      _buildSection('Notifications', [
                        _buildToggleItem('Push Notifications', Icons.notifications_active, _notifications, (v) => setState(() => _notifications = v)),
                      ]),
                      if (isAdmin) ...[
                        const SizedBox(height: 24),
                        _buildSection('Moderation', [
                          _buildSettingItem('Admin Dashboard', Icons.shield, subtitle: 'Moderate users, places & reports', onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const AdminDashboardScreen()),
                            );
                          }),
                        ]),
                      ],
                      const SizedBox(height: 40),
                      ElevatedButton.icon(
                        onPressed: _logout,
                        icon: const Icon(Icons.logout),
                        label: const Text('Log Out'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red.withOpacity(0.15),
                          foregroundColor: Colors.redAccent,
                          minimumSize: const Size(double.infinity, 50),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileHeader(String name, String email) {
    return Column(
      children: [
        const CircleAvatar(
          radius: 36,
          backgroundColor: SpotlyTheme.surfaceVariant,
          child: Icon(Icons.person, size: 40, color: SpotlyTheme.brandLavender),
        ),
        const SizedBox(height: 12),
        Text(name, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(email, style: const TextStyle(color: Colors.white54, fontSize: 13)),
      ],
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title.toUpperCase(),
          style: const TextStyle(color: SpotlyTheme.accentTeal, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.2),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: SpotlyTheme.cardDecoration,
          child: Column(children: children),
        ),
      ],
    );
  }

  Widget _buildSettingItem(String title, IconData icon, {String? subtitle, VoidCallback? onTap}) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: SpotlyTheme.brandLavender),
      title: Text(title, style: const TextStyle(color: Colors.white)),
      subtitle: subtitle != null ? Text(subtitle, style: const TextStyle(color: Colors.white54)) : null,
      trailing: const Icon(Icons.chevron_right, color: Colors.white54),
    );
  }

  Widget _buildToggleItem(String title, IconData icon, bool value, ValueChanged<bool> onChanged) {
    return ListTile(
      leading: Icon(icon, color: SpotlyTheme.accentTeal),
      title: Text(title, style: const TextStyle(color: Colors.white)),
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        activeColor: SpotlyTheme.brandLavender,
      ),
    );
  }
}
