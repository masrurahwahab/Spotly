class SearchResult {
  final String placeId;
  final String name;
  final String category;
  final double? distanceKm;
  final double matchScore;
  final List<String> vibeTags;
  final double avgRating;
  final String? thumbnailUrl;

  SearchResult({
    required this.placeId,
    required this.name,
    required this.category,
    this.distanceKm,
    required this.matchScore,
    required this.vibeTags,
    required this.avgRating,
    this.thumbnailUrl,
  });

  factory SearchResult.fromJson(Map<String, dynamic> json) {
    return SearchResult(
      placeId: json['placeId'] ?? '',
      name: json['name'] ?? '',
      category: json['category'] ?? '',
      distanceKm: (json['distanceKm'] as num?)?.toDouble(),
      matchScore: (json['matchScore'] as num?)?.toDouble() ?? 0.0,
      vibeTags: List<String>.from(json['vibeTags'] ?? []),
      avgRating: (json['avgRating'] as num?)?.toDouble() ?? 0.0,
      thumbnailUrl: json['thumbnailUrl'],
    );
  }
}
