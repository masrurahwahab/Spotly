class HomeVibe {
  final String label;
  final String badgeLabel;
  final String subtitle;
  final String? imageUrl;
  final String query;

  HomeVibe({
    required this.label,
    required this.badgeLabel,
    required this.subtitle,
    required this.query,
    this.imageUrl,
  });

  factory HomeVibe.fromJson(Map<String, dynamic> json) => HomeVibe(
        label: json['label'] as String? ?? '',
        badgeLabel: json['badgeLabel'] as String? ?? '',
        subtitle: json['subtitle'] as String? ?? '',
        query: json['query'] as String? ?? '',
        imageUrl: json['imageUrl'] as String?,
      );
}

class HomeActivity {
  final String momentId;
  final String displayName;
  final String? avatarUrl;
  final String placeId;
  final String placeName;
  final String? imageUrl;
  final String? caption;
  final DateTime createdAt;

  HomeActivity({
    required this.momentId,
    required this.displayName,
    required this.placeId,
    required this.placeName,
    required this.createdAt,
    this.avatarUrl,
    this.imageUrl,
    this.caption,
  });

  factory HomeActivity.fromJson(Map<String, dynamic> json) => HomeActivity(
        momentId: json['momentId']?.toString() ?? '',
        displayName: json['displayName'] as String? ?? 'Explorer',
        avatarUrl: json['avatarUrl'] as String?,
        placeId: json['placeId']?.toString() ?? '',
        placeName: json['placeName'] as String? ?? '',
        imageUrl: json['imageUrl'] as String?,
        caption: json['caption'] as String?,
        createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '')?.toLocal() ?? DateTime.now(),
      );
}

class HomeTrendingSpot {
  final String placeId;
  final String name;
  final String category;
  final String? area;
  final String? thumbnailUrl;
  final double avgRating;
  final List<String> tags;
  final bool isSavedByMe;

  HomeTrendingSpot({
    required this.placeId,
    required this.name,
    required this.category,
    required this.avgRating,
    required this.tags,
    required this.isSavedByMe,
    this.area,
    this.thumbnailUrl,
  });

  factory HomeTrendingSpot.fromJson(Map<String, dynamic> json) => HomeTrendingSpot(
        placeId: json['placeId']?.toString() ?? '',
        name: json['name'] as String? ?? '',
        category: json['category'] as String? ?? '',
        area: json['area'] as String?,
        thumbnailUrl: json['thumbnailUrl'] as String?,
        avgRating: (json['avgRating'] as num?)?.toDouble() ?? 0,
        tags: (json['tags'] as List<dynamic>? ?? []).map((t) => t.toString()).toList(),
        isSavedByMe: json['isSavedByMe'] as bool? ?? false,
      );
}

class HomeFeed {
  final List<HomeVibe> vibes;
  final List<HomeActivity> activity;
  final List<HomeTrendingSpot> trending;

  HomeFeed({
    required this.vibes,
    required this.activity,
    required this.trending,
  });

  factory HomeFeed.fromJson(Map<String, dynamic> json) => HomeFeed(
        vibes: (json['vibes'] as List<dynamic>? ?? [])
            .map((e) => HomeVibe.fromJson(e as Map<String, dynamic>))
            .toList(),
        activity: (json['activity'] as List<dynamic>? ?? [])
            .map((e) => HomeActivity.fromJson(e as Map<String, dynamic>))
            .toList(),
        trending: (json['trending'] as List<dynamic>? ?? [])
            .map((e) => HomeTrendingSpot.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}