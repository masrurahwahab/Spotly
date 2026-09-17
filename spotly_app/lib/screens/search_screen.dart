import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import '../theme.dart';
import '../models/search_models.dart';
import 'place_details_screen.dart';
import '../config.dart';

class SearchScreen extends StatefulWidget {
  final String? initialQuery;

  const SearchScreen({super.key, this.initialQuery});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final _storage = const FlutterSecureStorage();
  Timer? _debounce;
  String _sortBy = 'vibe';

  bool _isLoading = false;
  List<SearchResult> _results = [];
  int _totalCount = 0;
  String? _nextCursor;
  bool _hasSearched = false;

  final List<Map<String, dynamic>> _popularVibes = [
    {'context': 'NIGHTLIFE', 'vibe': 'Moody', 'icon': Icons.nightlight_round},
    {'context': 'MORNING', 'vibe': 'Lush', 'icon': Icons.wb_sunny},
    {'context': 'RETREAT', 'vibe': 'Quiet', 'icon': Icons.self_improvement},
    {'context': 'SOCIAL', 'vibe': 'Neon', 'icon': Icons.auto_awesome},
  ];

  @override
  void initState() {
    super.initState();
    final initialQuery = widget.initialQuery ?? '';
    if (initialQuery.isNotEmpty) {
      _searchController.text = initialQuery;
      _performSearch();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    setState(() {});
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      _performSearch();
    });
  }

  Future<void> _performSearch({bool loadMore = false}) async {
    if (!loadMore) {
      setState(() {
        _isLoading = true;
        _results = [];
        _nextCursor = null;
        _hasSearched = true;
      });
    } else {
      if (_nextCursor == null) return;
      setState(() => _isLoading = true);
    }

    try {
      final queryParams = <String, String>{
        'limit': '20',
      };

      final query = _searchController.text.trim();
      if (query.isNotEmpty) {
        queryParams['q'] = query;
      }

      if (_sortBy == 'proximity') {
        queryParams['lat'] = '52.5200';
        queryParams['lng'] = '13.4050';
        queryParams['radiusKm'] = '10';
      }

      if (_nextCursor != null) {
        queryParams['cursor'] = _nextCursor!;
      }

      final token = await _storage.read(key: 'accessToken');
      final uri = Uri.parse('${AppConfig.baseUrl}/search').replace(queryParameters: queryParams);
      final response = await http.get(
        uri,
        headers: token != null
            ? {'Authorization': 'Bearer $token'}
            : const <String, String>{},
      ).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final newResults = (data['results'] as List).map((e) => SearchResult.fromJson(e)).toList();

        setState(() {
          if (loadMore) {
            _results.addAll(newResults);
          } else {
            _results = newResults;
          }
          _totalCount = data['totalCount'] ?? newResults.length;
          _nextCursor = data['nextCursor'];
        });
      } else {
        setState(() {
          _results = [];
          _totalCount = 0;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _results = [];
          _totalCount = 0;
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _setSortBy(String sort) {
    if (_sortBy != sort) {
      setState(() => _sortBy = sort);
      _performSearch();
    }
  }

  void _selectPopularVibe(String vibe) {
    _searchController.text = vibe;
    _performSearch();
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
                backgroundColor: Colors.transparent,
                elevation: 0,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
                title: const Text(
                  'Search',
                  style: TextStyle(color: SpotlyTheme.brandLavender, fontWeight: FontWeight.bold),
                ),
              ),
              _buildSearchBar(),
              _buildFilterChips(),
              Expanded(
                child: _hasSearched ? _buildSearchResults() : _buildDiscoveryView(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: TextField(
        controller: _searchController,
        onChanged: _onSearchChanged,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: "Search by vibe... 'cozy coffee'",
          hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.5)),
          filled: true,
          fillColor: SpotlyTheme.inputFill,
          prefixIcon: const Icon(Icons.search, color: SpotlyTheme.brandLavender),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.close, color: Colors.white54, size: 18),
                  onPressed: () {
                    _searchController.clear();
                    setState(() {});
                    _performSearch();
                  },
                )
              : null,
          contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: const BorderSide(color: SpotlyTheme.brandLavender, width: 1.5),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          _buildChip('Vibe Match', Icons.auto_awesome, 'vibe'),
          const SizedBox(width: 8),
          _buildChip('Proximity', Icons.near_me, 'proximity'),
          const SizedBox(width: 8),
          _buildChip('Category', Icons.grid_view, 'category'),
        ],
      ),
    );
  }

  Widget _buildChip(String label, IconData icon, String sortValue) {
    final isActive = _sortBy == sortValue;
    return GestureDetector(
      onTap: () => _setSortBy(sortValue),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: isActive
              ? SpotlyTheme.accentTeal.withValues(alpha: 0.18)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: isActive ? SpotlyTheme.accentTeal : Colors.white24,
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: isActive ? SpotlyTheme.accentTeal : Colors.white70,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: isActive ? SpotlyTheme.accentTeal : Colors.white70,
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDiscoveryView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Popular Vibes',
            style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'Tap a vibe to discover matching spots around you',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 13),
          ),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              childAspectRatio: 1.0,
            ),
            itemCount: _popularVibes.length,
            itemBuilder: (context, index) {
              final vibe = _popularVibes[index];
              const palettes = [
                [Color(0xFF2E2A7A), Color(0xFFE85D9E)],
                [Color(0xFF0D4F4A), Color(0xFF4FD1C5)],
                [Color(0xFF3B1D5E), Color(0xFFC7C3F5)],
                [Color(0xFF5E1D3E), Color(0xFFE85D9E)],
              ];
              final colors = palettes[index % palettes.length];
              return GestureDetector(
                onTap: () => _selectPopularVibe(vibe['vibe']!),
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: colors,
                    ),
                  ),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          vibe['context']!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Icon(vibe['icon'] as IconData,
                          color: Colors.white.withValues(alpha: 0.7), size: 26),
                      const SizedBox(height: 8),
                      Text(
                        vibe['vibe']!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSearchResults() {
    if (_results.isEmpty && !_isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off, size: 64, color: Colors.white.withOpacity(0.2)),
            const SizedBox(height: 16),
            Text('No spots found for "${_searchController.text}"', style: TextStyle(color: Colors.white.withOpacity(0.7))),
          ],
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Spotted for you', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
              Text('$_totalCount spots found', style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12)),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _results.length,
            itemBuilder: (context, index) {
              final place = _results[index];
              return _buildResultCard(place);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildResultCard(SearchResult place) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => PlaceDetailsScreen(placeId: place.placeId)),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 24),
        decoration: SpotlyTheme.cardDecoration,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                Container(
                  width: double.infinity,
                  height: 180,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    color: Colors.white.withOpacity(0.1),
                    image: place.thumbnailUrl != null
                        ? DecorationImage(
                            image: NetworkImage(place.thumbnailUrl!),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: place.thumbnailUrl == null
                      ? const Center(child: Icon(Icons.image, size: 48, color: Colors.white24))
                      : null,
                ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.6),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.star, color: Colors.amber, size: 14),
                        const SizedBox(width: 4),
                        Text(
                          place.avgRating.toStringAsFixed(1),
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  place.name,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                ),
                const Icon(Icons.chevron_right, color: SpotlyTheme.brandLavender),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.place, size: 14, color: SpotlyTheme.accentTeal),
                const SizedBox(width: 4),
                Text(
                  '${place.category} • ${place.distanceKm?.toStringAsFixed(1) ?? "0.8"} miles',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: place.vibeTags
                  .map(
                    (tag) => Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        border: Border.all(color: SpotlyTheme.accentTeal.withOpacity(0.5)),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '#${tag.toLowerCase()}',
                        style: const TextStyle(color: SpotlyTheme.accentTeal, fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }
}
