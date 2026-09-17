import 'package:flutter/material.dart';
import '../theme.dart';
import '../services/user_service.dart';
import '../services/moments_notifier.dart';
import 'visited_places_screen.dart';
import 'settings_screen.dart';
import 'notifications_screen.dart';
import 'place_details_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> with SingleTickerProviderStateMixin {
  final UserService _userService = UserService();
  Map<String, dynamic>? _profile;
  List<dynamic> _visitedPlaces = [];
  List<dynamic> _myReviews = [];
  List<dynamic> _myMoments = [];
  bool _isLoading = true;
  bool _loadFailed = false;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    momentsRefreshTick.addListener(_onRefreshRequested);
    _fetchProfile();
  }

  @override
  void dispose() {
    momentsRefreshTick.removeListener(_onRefreshRequested);
    _tabController.dispose();
    super.dispose();
  }

  void _onRefreshRequested() {
    if (mounted) _fetchProfile();
  }

  Future<void> _fetchProfile() async {
    setState(() {
      _isLoading = true;
      _loadFailed = false;
    });
    try {
      final results = await Future.wait([
        _userService.getMyProfile(),
        _userService.getVisitedPlaces(),
        _userService.getMyReviews(),
        _userService.getMyMoments(),
      ]);
      setState(() {
        _profile = results[0] as Map<String, dynamic>;
        _visitedPlaces = results[1] as List<dynamic>;
        _myReviews = results[2] as List<dynamic>;
        final momentsData = results[3] as Map<String, dynamic>;
        _myMoments = momentsData['moments'] ?? [];
        _isLoading = false;
      });
    } catch (_) {
      setState(() {
        _isLoading = false;
        _loadFailed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        body: Container(
          decoration: SpotlyTheme.mainGradient,
          child: const Center(
            child: CircularProgressIndicator(color: SpotlyTheme.brandLavender),
          ),
        ),
      );
    }

    if (_loadFailed || _profile == null) {
      return Scaffold(
        body: Container(
          decoration: SpotlyTheme.mainGradient,
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.cloud_off, size: 56, color: Colors.white.withOpacity(0.3)),
                const SizedBox(height: 16),
                const Text(
                  'Could not load your profile',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _fetchProfile,
                  child: const Text('Retry', style: TextStyle(color: SpotlyTheme.accentTeal)),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: Container(
        decoration: SpotlyTheme.mainGradient,
        child: SafeArea(
          child: NestedScrollView(
            headerSliverBuilder: (context, innerBoxIsScrolled) {
              return [
                SliverToBoxAdapter(
                  child: Column(
                    children: [
                      _buildTopBar(),
                      const SizedBox(height: 12),
                      _buildProfileHeader(),
                      const SizedBox(height: 24),
                      _buildStatsRow(),
                      const SizedBox(height: 24),
                      _buildTabBar(),
                    ],
                  ),
                ),
              ];
            },
            body: TabBarView(
              controller: _tabController,
              children: [
                _buildBeenThereTab(),
                _buildReviewsTab(),
                _buildMomentsTab(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Spotly Profile',
            style: TextStyle(
              color: SpotlyTheme.brandLavender,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.notifications_outlined, color: Colors.white),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const NotificationsScreen()),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.settings_outlined, color: Colors.white),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProfileHeader() {
    final personalityTags = (_profile?['personalityTags'] as List<dynamic>?) ?? [];

    return Column(
      children: [
        Stack(
          children: [
            Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(25),
                color: SpotlyTheme.surfaceVariant,
                border: Border.all(color: SpotlyTheme.brandLavender, width: 2),
              ),
              clipBehavior: Clip.antiAlias,
              child: _profile?['avatarUrl'] != null
                  ? Image.network(
                      _profile!['avatarUrl'].toString(),
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          const Icon(Icons.person, color: SpotlyTheme.brandLavender, size: 36),
                    )
                  : const Icon(Icons.person, color: SpotlyTheme.brandLavender, size: 36),
            ),
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(color: SpotlyTheme.accentTeal, shape: BoxShape.circle),
                child: const Icon(Icons.check, color: Colors.white, size: 14),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          _profile?['displayName'] ?? 'User',
          style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Text(
            _profile?['bio'] ?? 'Searching for the city\'s hidden rhythms.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: personalityTags
              .map((tag) => _personalityTag(tag['label'], tag['color']))
              .toList(),
        ),
      ],
    );
  }

  Widget _personalityTag(String label, String colorName) {
    Color color = SpotlyTheme.accentTeal;
    if (colorName == 'pink') color = Colors.pinkAccent;
    if (colorName == 'magenta') color = Colors.purpleAccent;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildStatsRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _statItem('Visited', _profile?['visitedCount'] ?? 0, () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const VisitedPlacesScreen()));
          }),
          _statItem('Reviews', _profile?['reviewCount'] ?? 0, () {}),
          _statItem('Followers', _profile?['followerCount'] ?? 0, () {}),
          _statItem('Following', _profile?['followingCount'] ?? 0, () {}),
        ],
      ),
    );
  }

  Widget _statItem(String label, int value, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: SpotlyTheme.cardFill,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.08)),
        ),
        child: Column(
          children: [
            Text(
              value.toString(),
              style: const TextStyle(color: SpotlyTheme.brandLavender, fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(color: Colors.white54, fontSize: 11)),
          ],
        ),
      ),
    );
  }

  Widget _buildTabBar() {
    return TabBar(
      controller: _tabController,
      indicatorColor: SpotlyTheme.brandLavender,
      indicatorWeight: 3,
      labelColor: SpotlyTheme.brandLavender,
      unselectedLabelColor: Colors.white38,
      tabs: const [
        Tab(icon: Icon(Icons.grid_view), text: 'Visited'),
        Tab(icon: Icon(Icons.rate_review_outlined), text: 'Reviews'),
        Tab(icon: Icon(Icons.auto_awesome_outlined), text: 'Moments'),
      ],
    );
  }

  Widget _buildBeenThereTab() {
    if (_visitedPlaces.isEmpty) {
      return const Center(
        child: Text('No visited spots yet. Explore and check in!', style: TextStyle(color: Colors.white54)),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.1,
      ),
      itemCount: _visitedPlaces.length,
      itemBuilder: (context, index) {
        final spot = _visitedPlaces[index];

        return GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => PlaceDetailsScreen(placeId: spot['placeId'].toString())),
            );
          },
          child: Container(
            decoration: SpotlyTheme.cardDecoration,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (spot['thumbnailUrl'] != null && spot['thumbnailUrl'].toString().isNotEmpty)
                    Image.network(spot['thumbnailUrl'].toString(), fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(color: SpotlyTheme.surfaceVariant))
                  else
                    Container(color: SpotlyTheme.surfaceVariant, child: const Icon(Icons.place, color: SpotlyTheme.brandLavender)),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Colors.black.withOpacity(0.8)],
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 12,
                    left: 12,
                    right: 12,
                    child: Text(
                      spot['name']?.toString() ?? 'Place',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildReviewsTab() {
    if (_myReviews.isEmpty) {
      return const Center(
        child: Text('No reviews yet. Share your first vibe!', style: TextStyle(color: Colors.white54)),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _myReviews.length,
      itemBuilder: (context, index) {
        final r = _myReviews[index];

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: SpotlyTheme.cardDecoration,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: r['placeId'] != null
                          ? () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => PlaceDetailsScreen(placeId: r['placeId'].toString())),
                              )
                          : null,
                      child: Text(
                        r['placeName']?.toString() ?? 'Place',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                    ),
                  ),
                  Row(
                    children: List.generate(
                      5,
                      (i) => Icon(Icons.star, size: 14, color: i < ((r['rating'] as num?)?.toInt() ?? 0) ? SpotlyTheme.brandLavender : Colors.white24),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(r['comment']?.toString() ?? '', style: const TextStyle(color: Colors.white70, fontSize: 13)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMomentsTab() {
    if (_myMoments.isEmpty) {
      return const Center(
        child: Text('No moments yet. Capture your vibe!', style: TextStyle(color: Colors.white54)),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: _myMoments.length,
      itemBuilder: (context, index) {
        final imageUrl = _myMoments[index]['imageUrl']?.toString();
        return GestureDetector(
          onTap: _myMoments[index]['placeId'] != null
              ? () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => PlaceDetailsScreen(placeId: _myMoments[index]['placeId'].toString())),
                  )
              : null,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              image: imageUrl != null && imageUrl.isNotEmpty
                  ? DecorationImage(
                      image: NetworkImage(imageUrl),
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            child: imageUrl == null || imageUrl.isEmpty
                ? const Icon(Icons.auto_awesome, color: SpotlyTheme.brandLavender)
                : null,
          ),
        );
      },
    );
  }
}
