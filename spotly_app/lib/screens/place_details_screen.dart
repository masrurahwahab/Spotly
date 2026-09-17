import 'package:flutter/material.dart';
import '../services/realtime_service.dart';
import '../theme.dart';
import '../services/place_service.dart';
import '../widgets/spotly_network_image.dart';
import 'review_experience_screen.dart';

class PlaceDetailsScreen extends StatefulWidget {
  final String placeId;

  const PlaceDetailsScreen({super.key, required this.placeId});

  @override
  State<PlaceDetailsScreen> createState() => _PlaceDetailsScreenState();
}

class _PlaceDetailsScreenState extends State<PlaceDetailsScreen> {
  final PlaceService _placeService = PlaceService();
  final RealtimeService _realtime = RealtimeService.instance;
  Map<String, dynamic>? _place;
  bool _isLoading = true;
  int _newReviewCount = 0;

  @override
  void initState() {
    super.initState();
    _fetchDetails();
    _subscribeRealtime();
  }

  @override
  void dispose() {
    _realtime.off('ReviewCreated', _onReviewCreated);
    _realtime.leavePlaceGroup(widget.placeId);
    super.dispose();
  }

  Future<void> _subscribeRealtime() async {
    _realtime.on('ReviewCreated', _onReviewCreated);
    await _realtime.joinPlaceGroup(widget.placeId);
  }

  void _onReviewCreated(Map<String, dynamic> payload) {
    if (payload['placeId']?.toString() != widget.placeId) return;
    if (!mounted) return;
    setState(() => _newReviewCount += 1);
  }

  Future<void> _fetchDetails({bool clearNewReviewBanner = false}) async {
    setState(() {
      _isLoading = true;
      if (clearNewReviewBanner) _newReviewCount = 0;
    });
    try {
      final data = await _placeService.getPlace(widget.placeId);
      setState(() {
        _place = data;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: SpotlyTheme.backgroundColor,
        body: Center(child: CircularProgressIndicator(color: SpotlyTheme.brandLavender)),
      );
    }

    if (_place == null) {
      return const Scaffold(
        backgroundColor: SpotlyTheme.backgroundColor,
        body: Center(child: Text('Place not found', style: TextStyle(color: Colors.white))),
      );
    }

    return Scaffold(
      backgroundColor: SpotlyTheme.backgroundColor,
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildHero(),
            if (_newReviewCount > 0) _buildNewReviewBanner(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 24),
                  _buildLocationCard(),
                  const SizedBox(height: 32),
                  _buildAtmosphere(),
                  const SizedBox(height: 32),
                  _buildCommunity(),
                  const SizedBox(height: 60),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNewReviewBanner() {
    return GestureDetector(
      onTap: () => _fetchDetails(clearNewReviewBanner: true),
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              SpotlyTheme.brandLavender.withOpacity(0.25),
              SpotlyTheme.accentTeal.withOpacity(0.2),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: SpotlyTheme.accentTeal.withOpacity(0.5)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.rate_review_outlined, color: SpotlyTheme.accentTeal, size: 18),
            const SizedBox(width: 8),
            Text(
              '$_newReviewCount new review${_newReviewCount == 1 ? '' : 's'} — tap to refresh',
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

  Widget _buildHero() {
    final photos = (_place?['photos'] as List<dynamic>?) ?? [];
    final name = _place?['name'] ?? '';
    final tags = (_place?['tags'] as List<dynamic>?) ?? [];

    return Stack(
      children: [
        SizedBox(
          height: MediaQuery.of(context).size.height * 0.45,
          child: PageView.builder(
            itemCount: photos.isEmpty ? 1 : photos.length,
            itemBuilder: (context, index) {
              return SpotlyNetworkImage(
                url: photos.isEmpty ? '' : photos[index],
              );
            },
          ),
        ),
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withOpacity(0.4),
                  Colors.transparent,
                  Colors.transparent,
                  SpotlyTheme.backgroundColor,
                ],
                stops: const [0.0, 0.2, 0.8, 1.0],
              ),
            ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _circularButton(Icons.arrow_back, () => Navigator.pop(context)),
                const Text(
                  'Spotly',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                    fontSize: 20,
                  ),
                ),
                Row(
                  children: [
                    _circularButton(Icons.share_outlined, () {}),
                    const SizedBox(width: 8),
                    _circularButton(Icons.tune, () {}),
                  ],
                ),
              ],
            ),
          ),
        ),
        Positioned(
          bottom: 20,
          left: 24,
          right: 24,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                children: tags.take(3).map((tag) => _vibeTag(tag.toString().toUpperCase())).toList(),
              ),
              const SizedBox(height: 12),
              Text(
                name,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _circularButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.3),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: Colors.white, size: 22),
      ),
    );
  }

  Widget _vibeTag(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.5),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildLocationCard() {
    final address = _place?['address'] ?? '';
    final isVisited = _place?['isVisitedByMe'] ?? false;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'LOCATION',
            style: TextStyle(color: Colors.white38, fontSize: 10, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            address,
            style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          const Text(
            'Open until 2:00 AM • 0.8 miles away',
            style: TextStyle(color: Colors.white54, fontSize: 13),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _actionButton(
                  isVisited ? 'Visited' : 'Mark Visited',
                  isVisited ? Icons.check_circle : Icons.check_circle_outline,
                  isVisited,
                  () async {
                    try {
                      await _placeService.markVisited(widget.placeId);
                      _fetchDetails(clearNewReviewBanner: true);
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
                      }
                    }
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _actionButton(
                  'Write Review',
                  Icons.edit_outlined,
                  true,
                  () async {
                    final result = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ReviewExperienceScreen(
                          placeId: widget.placeId,
                          placeName: _place!['name'],
                          categoryArea: "${_place!['category']} • ${_place!['area']}",
                        ),
                      ),
                    );
                    if (result == true) _fetchDetails(clearNewReviewBanner: true);
                  },
                  solid: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _actionButton(String label, IconData icon, bool isActive, VoidCallback onTap, {bool solid = false}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: solid ? SpotlyTheme.brandLavender : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: solid ? Colors.transparent : Colors.white24),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: solid ? const Color(0xFF141428) : (isActive ? SpotlyTheme.accentTeal : Colors.white),
              size: 18,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: solid ? const Color(0xFF141428) : Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAtmosphere() {
    final description = _place?['description'] ?? '';
    final highlights = (_place?['highlights'] as List<dynamic>?) ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(width: 4, height: 20, color: SpotlyTheme.accentTeal),
            const SizedBox(width: 12),
            const Text(
              'The Atmosphere',
              style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          description,
          style: const TextStyle(color: Colors.white70, fontSize: 14, height: 1.5),
        ),
        const SizedBox(height: 24),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 2.5,
          ),
          itemCount: highlights.length,
          itemBuilder: (context, index) {
            final h = highlights[index];
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.03),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  _getHighlightIcon(h['icon']),
                  const SizedBox(width: 10),
                  Text(
                    h['label'].toString().toUpperCase(),
                    style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Icon _getHighlightIcon(String icon) {
    IconData iconData = Icons.star;
    switch (icon) {
      case 'moon': iconData = Icons.nightlight_round; break;
      case 'music': iconData = Icons.music_note; break;
      case 'people': iconData = Icons.groups; break;
      case 'wind': iconData = Icons.air; break;
    }
    return Icon(iconData, color: SpotlyTheme.brandLavender, size: 18);
  }

  Widget _buildCommunity() {
    final avgRating = _place?['avgRating'] ?? 0;
    final reviewCount = _place?['reviewCount'] ?? 0;
    final topReviews = (_place?['topReviews'] as List<dynamic>?) ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Community',
              style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
            ),
            Text(
              '$avgRating ($reviewCount reviews)',
              style: const TextStyle(color: SpotlyTheme.accentTeal, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 20),
        ...topReviews.map((r) => _buildReviewItem(r)),
        const SizedBox(height: 12),
        Center(
          child: TextButton(
            onPressed: () {},
            child: const Text(
              'View All Reviews',
              style: TextStyle(color: SpotlyTheme.accentTeal, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReviewItem(dynamic review) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: SpotlyTheme.surfaceVariant,
                backgroundImage: (review['avatarUrl'] != null && (review['avatarUrl'] as String).isNotEmpty)
                    ? NetworkImage(review['avatarUrl'])
                    : null,
                child: (review['avatarUrl'] == null || (review['avatarUrl'] as String).isEmpty)
                    ? const Icon(Icons.person, color: Colors.white54, size: 16)
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      review['displayName'],
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    Row(
                      children: List.generate(5, (index) => Icon(
                        Icons.star,
                        size: 12,
                        color: index < review['rating'] ? SpotlyTheme.brandLavender : Colors.white10,
                      )),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            review['comment'] ?? '',
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white60, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
