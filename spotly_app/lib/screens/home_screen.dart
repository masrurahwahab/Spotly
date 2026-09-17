import 'package:flutter/material.dart';
import '../models/home_models.dart';
import '../services/home_service.dart';
import '../services/user_service.dart';
import '../theme.dart';
import '../widgets/shared_app_bar.dart';
import 'place_details_screen.dart';
import 'search_screen.dart';
import 'trending_spots_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> {
  final ScrollController _scrollController = ScrollController();
  final HomeService _homeService = HomeService();
  final UserService _userService = UserService();

  HomeFeed? _feed;
  String _displayName = 'Explorer';
  bool _isLoading = true;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _loadFeed();
  }

  void refresh() {
    _loadFeed();
    if (_scrollController.hasClients) {
      _scrollController.animateTo(0, duration: const Duration(milliseconds: 500), curve: Curves.easeInOut);
    }
  }

  Future<void> _loadFeed() async {
    setState(() {
      _isLoading = _feed == null;
      _hasError = false;
    });

    try {
      final feed = await _homeService.getFeed();
      String name = 'Explorer';
      try {
        final profile = await _userService.getMyProfile();
        name = profile['displayName']?.toString() ?? 'Explorer';
      } catch (_) {}
      if (mounted) {
        setState(() {
          _feed = feed;
          _displayName = name;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = _feed == null;
        });
      }
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 18) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: SpotlyTheme.mainGradient,
        child: SafeArea(
          child: Column(
            children: [
              SharedAppBar(
                rightIcon: const Icon(Icons.search, color: Colors.white),
                onRightIconPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const SearchScreen()),
                  );
                },
              ),
              Expanded(
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(color: SpotlyTheme.brandLavender),
                      )
                    : _hasError
                        ? _buildErrorState()
                        : RefreshIndicator(
                            color: SpotlyTheme.brandLavender,
                            onRefresh: _loadFeed,
                            child: SingleChildScrollView(
                              controller: _scrollController,
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 12),
                                  _buildGreeting(),
                                  const SizedBox(height: 28),
                                  _buildVibesSection(),
                                  const SizedBox(height: 32),
                                  _buildActivitySection(),
                                  const SizedBox(height: 32),
                                  _buildTrendingSection(),
                                  const SizedBox(height: 100),
                                ],
                              ),
                            ),
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.cloud_off, size: 56, color: Colors.white.withOpacity(0.3)),
          const SizedBox(height: 16),
          const Text(
            'Could not load your vibes',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: _loadFeed,
            child: const Text('Retry', style: TextStyle(color: SpotlyTheme.accentTeal)),
          ),
        ],
      ),
    );
  }

  Widget _buildGreeting() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${_greeting()}, $_displayName',
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
        ),
        const SizedBox(height: 4),
        Text(
          'The city is waking up to its neon glow. Where to?',
          style: TextStyle(fontSize: 14, color: Colors.white.withOpacity(0.7)),
        ),
      ],
    );
  }

  Widget _buildVibesSection() {
    final vibes = _feed?.vibes ?? [];
    if (vibes.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Vibes for Right Now',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const SearchScreen()),
                );
              },
              child: const Text('See all', style: TextStyle(color: SpotlyTheme.accentTeal)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 210,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: vibes.length,
            separatorBuilder: (_, __) => const SizedBox(width: 14),
            itemBuilder: (context, index) {
              final vibe = vibes[index];
              final hasImage = vibe.imageUrl != null && vibe.imageUrl!.isNotEmpty;
              return GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SearchScreen(initialQuery: vibe.query),
                    ),
                  );
                },
                child: Container(
                  width: 220,
                  decoration: SpotlyTheme.cardDecoration,
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Background image or gradient fallback
                      if (hasImage)
                        Image.network(
                          vibe.imageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _vibeGradient(vibe, index),
                        )
                      else
                        _vibeGradient(vibe, index),
                      // Dark scrim for readability
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.1),
                              Colors.black.withValues(alpha: 0.85),
                            ],
                            stops: const [0.4, 1.0],
                          ),
                        ),
                      ),
                      // Content
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                if (vibe.badgeLabel.isNotEmpty)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.45),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: SpotlyTheme.brandLavender.withValues(alpha: 0.6)),
                                    ),
                                    child: Text(
                                      vibe.badgeLabel,
                                      style: const TextStyle(
                                        color: SpotlyTheme.brandLavender,
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ),
                                const Spacer(),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.45),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    vibe.subtitle,
                                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600),
                                  ),
                                ),
                              ],
                            ),
                            const Spacer(),
                            Row(
                              children: [
                                Container(
                                  width: 4,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: SpotlyTheme.accentTeal,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    vibe.label,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 22,
                                      letterSpacing: -0.3,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Padding(
                              padding: const EdgeInsets.only(left: 14),
                              child: Row(
                                children: [
                                  const Icon(Icons.arrow_forward, color: SpotlyTheme.brandLavender, size: 14),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Explore',
                                    style: TextStyle(
                                      color: SpotlyTheme.brandLavender.withValues(alpha: 0.9),
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _vibeGradient(HomeVibe vibe, int index) {
    const palettes = [
      [Color(0xFF2E2A7A), Color(0xFFE85D9E)],
      [Color(0xFF0D4F4A), Color(0xFF4FD1C5)],
      [Color(0xFF3B1D5E), Color(0xFFC7C3F5)],
      [Color(0xFF5E1D3E), Color(0xFFE85D9E)],
    ];
    final colors = palettes[index % palettes.length];
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors[0], colors[1]],
        ),
      ),
      child: const Icon(Icons.auto_awesome, color: Colors.white54, size: 64),
    );
  }

  Widget _buildActivitySection() {
    final activities = _feed?.activity ?? [];
    if (activities.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Following Activity',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: SpotlyTheme.cardDecoration,
          child: ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: activities.length,
            separatorBuilder: (_, __) => const Divider(color: Colors.white12),
            itemBuilder: (context, index) {
              final act = activities[index];
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: SpotlyTheme.surfaceVariant,
                      backgroundImage: act.avatarUrl != null ? NetworkImage(act.avatarUrl!) : null,
                      radius: 20,
                      child: act.avatarUrl == null
                          ? const Icon(Icons.person, color: Colors.white, size: 20)
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          RichText(
                            text: TextSpan(
                              children: [
                                TextSpan(
                                  text: act.displayName,
                                  style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                                ),
                                TextSpan(
                                  text: ' posted a moment at ',
                                  style: TextStyle(color: Colors.white.withOpacity(0.7)),
                                ),
                                TextSpan(
                                  text: act.placeName,
                                  style: const TextStyle(color: SpotlyTheme.accentTeal, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ),
                          if (act.caption != null && act.caption!.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              act.caption!,
                              style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 13),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                          const SizedBox(height: 4),
                          Text(
                            _timeAgo(act.createdAt),
                            style: const TextStyle(color: Colors.grey, fontSize: 10),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTrendingSection() {
    final spots = _feed?.trending ?? [];
    if (spots.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Trending Spots',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const TrendingSpotsScreen()),
                );
              },
              child: const Text('See all', style: TextStyle(color: SpotlyTheme.accentTeal)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: spots.length,
          itemBuilder: (context, index) {
            final spot = spots[index];
            return GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => PlaceDetailsScreen(placeId: spot.placeId)),
              ),
              child: Container(
                margin: const EdgeInsets.only(bottom: 16),
                decoration: SpotlyTheme.cardDecoration,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 180,
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                        color: Colors.white.withOpacity(0.05),
                        image: spot.thumbnailUrl != null && spot.thumbnailUrl!.isNotEmpty
                            ? DecorationImage(
                                image: NetworkImage(spot.thumbnailUrl!),
                                fit: BoxFit.cover,
                              )
                            : null,
                      ),
                      child: spot.thumbnailUrl == null || spot.thumbnailUrl!.isEmpty
                          ? const Center(child: Icon(Icons.place, size: 48, color: SpotlyTheme.brandLavender))
                          : null,
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  spot.name,
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                                ),
                              ),
                              IconButton(
                                icon: Icon(
                                  spot.isSavedByMe ? Icons.bookmark : Icons.bookmark_border,
                                  color: spot.isSavedByMe ? SpotlyTheme.brandLavender : Colors.white,
                                ),
                                onPressed: () {
                                  setState(() {
                                    if (_feed != null) {
                                      _feed!.trending[index] = _copyWithSaved(spot, !spot.isSavedByMe);
                                    }
                                  });
                                },
                              ),
                            ],
                          ),
                          Text(spot.area ?? spot.category, style: TextStyle(color: Colors.white.withOpacity(0.6))),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            children: spot.tags
                                .map(
                                  (tag) => Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      border: Border.all(color: SpotlyTheme.accentTeal.withOpacity(0.5)),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      tag,
                                      style: const TextStyle(color: SpotlyTheme.accentTeal, fontSize: 10, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  HomeTrendingSpot _copyWithSaved(HomeTrendingSpot spot, bool saved) => HomeTrendingSpot(
        placeId: spot.placeId,
        name: spot.name,
        category: spot.category,
        area: spot.area,
        thumbnailUrl: spot.thumbnailUrl,
        avgRating: spot.avgRating,
        tags: spot.tags,
        isSavedByMe: saved,
      );

  String _timeAgo(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) return 'JUST NOW';
    if (diff.inMinutes < 60) return '${diff.inMinutes} MINS AGO';
    if (diff.inHours < 24) return '${diff.inHours} HOURS AGO';
    return '${diff.inDays} DAYS AGO';
  }
}