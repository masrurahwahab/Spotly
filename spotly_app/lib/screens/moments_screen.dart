import 'package:flutter/material.dart';
import '../services/realtime_service.dart';
import '../services/moments_notifier.dart';
import '../theme.dart';
import '../services/user_service.dart';
import 'place_details_screen.dart';

class MomentsScreen extends StatefulWidget {
  const MomentsScreen({super.key});

  @override
  State<MomentsScreen> createState() => _MomentsScreenState();
}

class _MomentsScreenState extends State<MomentsScreen> {
  final UserService _userService = UserService();
  final RealtimeService _realtime = RealtimeService.instance;
  List<dynamic> _moments = [];
  List<dynamic> _incomingMoments = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    momentsRefreshTick.addListener(_onRefreshRequested);
    _fetchFeed();
    _connectRealtime();
  }

  @override
  void dispose() {
    momentsRefreshTick.removeListener(_onRefreshRequested);
    _realtime.off('MomentCreated', _onMomentCreated);
    super.dispose();
  }

  void _onRefreshRequested() {
    if (mounted) _fetchFeed();
  }

  Future<void> _connectRealtime() async {
    _realtime.on('MomentCreated', _onMomentCreated);
    await _realtime.connect();
  }

  void _onMomentCreated(Map<String, dynamic> payload) {
    if (!mounted) return;
    final exists = _moments.any(
      (m) => m['momentId']?.toString() == payload['momentId']?.toString(),
    );
    if (exists) return;

    setState(() {
      _incomingMoments.insert(0, payload);
    });
  }

  Future<void> _fetchFeed() async {
    setState(() => _isLoading = true);
    try {
      final data = await _userService.getMomentsFeed();
      setState(() {
        _moments = data['moments'] ?? [];
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _moments = [];
        _isLoading = false;
      });
    }
  }

  void _mergeIncoming() {
    setState(() {
      _moments = [..._incomingMoments, ..._moments];
      _incomingMoments = [];
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: SpotlyTheme.mainGradient,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.all(16.0),
                child: Text(
                  'Moments',
                  style: TextStyle(
                    color: SpotlyTheme.brandLavender,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (_incomingMoments.isNotEmpty) _buildNewMomentsBanner(),
              Expanded(
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(color: SpotlyTheme.brandLavender),
                      )
                    : RefreshIndicator(
                        color: SpotlyTheme.brandLavender,
                        onRefresh: _fetchFeed,
                        child: _moments.isEmpty && _incomingMoments.isEmpty
                            ? _buildEmptyState()
                            : ListView.builder(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                itemCount: _moments.length + _incomingMoments.length,
                                itemBuilder: (context, index) {
                                  if (index < _incomingMoments.length) {
                                    final moment = _incomingMoments[index];
                                    return _buildMomentCard(moment, isNew: true);
                                  }
                                  final moment = _moments[index - _incomingMoments.length];
                                  return _buildMomentCard(moment);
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

  Widget _buildNewMomentsBanner() {
    return GestureDetector(
      onTap: _mergeIncoming,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              SpotlyTheme.brandLavender.withOpacity(0.25),
              SpotlyTheme.accentMagenta.withOpacity(0.2),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: SpotlyTheme.brandLavender.withOpacity(0.5)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.bolt, color: SpotlyTheme.accentTeal, size: 18),
            const SizedBox(width: 8),
            Text(
              '${_incomingMoments.length} new moment${_incomingMoments.length == 1 ? '' : 's'} — tap to view',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ],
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
                Icons.auto_awesome,
                size: 64,
                color: SpotlyTheme.brandLavender,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'No Moments Yet',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Capture and share your real-time vibe at spots around the city.',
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

  Widget _buildMomentCard(dynamic moment, {bool isNew = false}) {
    final placeId = moment['placeId']?.toString();
    final String displayName = moment['displayName'] ?? 'Explorer';
    final String? avatarUrl = moment['avatarUrl'];
    final String? imageUrl = moment['imageUrl'];
    final String caption = moment['caption'] ?? '';

    return GestureDetector(
      onTap: placeId != null && placeId.isNotEmpty
          ? () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => PlaceDetailsScreen(placeId: placeId)),
              );
            }
          : null,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: SpotlyTheme.cardDecoration.copyWith(
          border: Border.all(
            color: isNew ? SpotlyTheme.accentTeal : Colors.white.withOpacity(0.1),
          ),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: SpotlyTheme.surfaceVariant,
                  backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl) : null,
                  child: avatarUrl == null
                      ? const Icon(Icons.person, color: Colors.white)
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    displayName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
                if (isNew)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: SpotlyTheme.accentTeal.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'NEW',
                      style: TextStyle(
                        color: SpotlyTheme.accentTeal,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.8,
                      ),
                    ),
                  )
                else
                  const Icon(Icons.auto_awesome, color: SpotlyTheme.brandLavender, size: 18),
              ],
            ),
            if (imageUrl != null && imageUrl.isNotEmpty) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.network(
                  imageUrl,
                  width: double.infinity,
                  height: 200,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox(),
                ),
              ),
            ],
            if (caption.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                caption,
                style: const TextStyle(color: Colors.white70, fontSize: 14),
              ),
            ],
          ],
        ),
      ),
    );
  }
}