import 'package:flutter/material.dart';
import '../theme.dart';
import '../models/home_models.dart';
import '../services/home_service.dart';
import 'place_details_screen.dart';

class TrendingSpotsScreen extends StatefulWidget {
  const TrendingSpotsScreen({super.key});

  @override
  State<TrendingSpotsScreen> createState() => _TrendingSpotsScreenState();
}

class _TrendingSpotsScreenState extends State<TrendingSpotsScreen> {
  final HomeService _homeService = HomeService();
  List<HomeTrendingSpot> _spots = [];
  bool _isLoading = true;
  String _selectedCategory = 'All';

  @override
  void initState() {
    super.initState();
    _loadTrending();
  }

  Future<void> _loadTrending() async {
    setState(() => _isLoading = true);
    try {
      final feed = await _homeService.getFeed();
      if (mounted) {
        setState(() {
          _spots = feed.trending;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<String> get _categories {
    final cats = <String>{'All'};
    for (final spot in _spots) {
      cats.addAll(spot.tags);
    }
    return cats.toList();
  }

  @override
  Widget build(BuildContext context) {
    final filteredSpots = _selectedCategory == 'All'
        ? _spots
        : _spots
            .where((spot) => spot.tags.any((tag) => tag.toLowerCase() == _selectedCategory.toLowerCase()))
            .toList();

    return Scaffold(
      body: Container(
        decoration: SpotlyTheme.mainGradient,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildAppBar(),
              if (_categories.length > 1) _buildCategoryFilter(),
              const SizedBox(height: 16),
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator(color: SpotlyTheme.brandLavender))
                    : filteredSpots.isEmpty
                        ? Center(
                            child: Text(
                              _spots.isEmpty ? 'No trending spots yet. Check back soon.' : 'No trending spots found for this filter.',
                              style: const TextStyle(color: Colors.white54),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: filteredSpots.length,
                            itemBuilder: (context, index) {
                              final spot = filteredSpots[index];
                              return _buildSpotCard(spot);
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          const SizedBox(width: 8),
          const Text(
            'Trending Spots',
            style: TextStyle(
              color: SpotlyTheme.brandLavender,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryFilter() {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: _categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final cat = _categories[index];
          final isSelected = cat == _selectedCategory;
          return ChoiceChip(
            label: Text(
              cat,
              style: TextStyle(
                color: isSelected ? const Color(0xFF141428) : Colors.white,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
            selected: isSelected,
            selectedColor: SpotlyTheme.brandLavender,
            backgroundColor: Colors.white.withOpacity(0.08),
            onSelected: (_) => setState(() => _selectedCategory = cat),
          );
        },
      ),
    );
  }

  Widget _buildSpotCard(HomeTrendingSpot spot) {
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
              child: Stack(
                children: [
                  if (spot.thumbnailUrl == null || spot.thumbnailUrl!.isEmpty)
                    const Center(child: Icon(Icons.place, size: 48, color: SpotlyTheme.brandLavender)),
                  if (spot.avgRating > 0)
                    Positioned(
                      top: 12,
                      right: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.7),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.star, color: Colors.amber, size: 14),
                            const SizedBox(width: 4),
                            Text(
                              spot.avgRating.toStringAsFixed(1),
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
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
                            final index = _spots.indexOf(spot);
                            if (index >= 0) {
                              final updated = HomeTrendingSpot(
                                placeId: spot.placeId,
                                name: spot.name,
                                category: spot.category,
                                area: spot.area,
                                thumbnailUrl: spot.thumbnailUrl,
                                avgRating: spot.avgRating,
                                tags: spot.tags,
                                isSavedByMe: !spot.isSavedByMe,
                              );
                              _spots[index] = updated;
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
  }
}