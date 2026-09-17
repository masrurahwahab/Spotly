import 'package:flutter/material.dart';
import '../theme.dart';
import '../services/user_service.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final UserService _userService = UserService();
  List<dynamic> _notifications = [];
  int _unreadCount = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    try {
      final notifications = await _userService.getNotifications();
      final unreadCount = await _userService.getUnreadNotificationsCount();
      setState(() {
        _notifications = notifications;
        _unreadCount = unreadCount;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _notifications = [];
        _unreadCount = 0;
        _isLoading = false;
      });
    }
  }

  Future<void> _markRead(dynamic note) async {
    final id = note['id']?.toString();
    if (id == null) return;
    await _userService.markNotificationRead(id);
    _fetchNotificationsOnly();
  }

  Future<void> _markAllRead() async {
    await _userService.markAllNotificationsRead();
    _fetchNotificationsOnly();
  }

  Future<void> _fetchNotificationsOnly() async {
    try {
      final notifications = await _userService.getNotifications();
      final unreadCount = await _userService.getUnreadNotificationsCount();
      if (mounted) {
        setState(() {
          _notifications = notifications;
          _unreadCount = unreadCount;
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: SpotlyTheme.mainGradient,
        child: SafeArea(
          child: Column(
            children: [
              AppBar(
                title: Text(
                  _unreadCount > 0 ? 'Notifications ($_unreadCount)' : 'Notifications',
                  style: const TextStyle(
                    color: SpotlyTheme.brandLavender,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                backgroundColor: Colors.transparent,
                elevation: 0,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
                actions: [
                  if (_unreadCount > 0)
                    TextButton.icon(
                      onPressed: _markAllRead,
                      icon: const Icon(Icons.done_all, color: SpotlyTheme.accentTeal, size: 18),
                      label: const Text(
                        'Mark all read',
                        style: TextStyle(color: SpotlyTheme.accentTeal, fontSize: 12),
                      ),
                    ),
                ],
              ),
              Expanded(
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(color: SpotlyTheme.brandLavender),
                      )
                    : RefreshIndicator(
                        color: SpotlyTheme.brandLavender,
                        onRefresh: _load,
                        child: _notifications.isEmpty
                            ? _buildEmptyState()
                            : ListView.builder(
                                padding: const EdgeInsets.all(16),
                                itemCount: _notifications.length,
                                itemBuilder: (context, index) {
                                  final note = _notifications[index];
                                  return _buildNotificationCard(note);
                                },
                              ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.6,
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: SpotlyTheme.brandLavender.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.notifications_none,
                size: 64,
                color: SpotlyTheme.brandLavender,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'No Notifications',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "You're all caught up! We'll notify you when new spots or activity happen.",
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withOpacity(0.6),
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationCard(dynamic note) {
    final title = note['title'] ?? 'Notification';
    final time = note['time'] ?? 'Just now';
    final bool isRead = note['isRead'] ?? true;
    final String type = note['type'] ?? 'general';
    final String? message = note['message'];

    return GestureDetector(
      onTap: () => _markRead(note),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: SpotlyTheme.cardFill,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isRead
                ? Colors.white.withOpacity(0.1)
                : SpotlyTheme.brandLavender.withOpacity(0.5),
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: SpotlyTheme.brandLavender.withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(
                type == 'mention' ? Icons.auto_awesome : Icons.notifications_active,
                color: SpotlyTheme.brandLavender,
                size: 20,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight:
                                isRead ? FontWeight.w500 : FontWeight.bold,
                          ),
                        ),
                      ),
                      if (!isRead)
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: SpotlyTheme.accentMagenta,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  if (message != null && message.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      message,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white54, fontSize: 12),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    time,
                    style: const TextStyle(color: Colors.white38, fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}