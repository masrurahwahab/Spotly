enum VibeCategory { mello, social, active, energetic }

class VibeCard {
  final String imageUrl;
  final String badgeLabel;
  final VibeCategory badgeCategory;
  final String title;
  final String subtitle;

  VibeCard({
    required this.imageUrl,
    required this.badgeLabel,
    required this.badgeCategory,
    required this.title,
    required this.subtitle,
  });
}

enum ActivityType { visited, saved }

class ActivityItem {
  final String avatarUrl;
  final String personName;
  final ActivityType activityType;
  final String placeName;
  final String quote;
  final String timestamp;

  ActivityItem({
    required this.avatarUrl,
    required this.personName,
    required this.activityType,
    required this.placeName,
    required this.quote,
    required this.timestamp,
  });
}

class TrendingSpot {
  final String imageUrl;
  final double rating;
  final String title;
  final String area;
  final List<String> tags;
  bool isSaved;

  TrendingSpot({
    required this.imageUrl,
    required this.rating,
    required this.title,
    required this.area,
    required this.tags,
    this.isSaved = false,
  });
}
