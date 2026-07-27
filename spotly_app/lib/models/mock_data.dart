import '../models/home_models.dart';

class MockData {
  static List<VibeCard> getVibes() => [
        VibeCard(
          imageUrl: 'https://picsum.photos/seed/jazz/400/300',
          badgeLabel: 'Mello',
          badgeCategory: VibeCategory.mello,
          title: 'Rainy Jazz Coffee',
          subtitle: '4 spots near you',
        ),
        VibeCard(
          imageUrl: 'https://picsum.photos/seed/cocktails/400/300',
          badgeLabel: 'Social',
          badgeCategory: VibeCategory.social,
          title: 'Neon Velvet Lounge',
          subtitle: '6 spots near you',
        ),
      ];

  static List<ActivityItem> getActivity() => [
        ActivityItem(
          avatarUrl: 'https://i.pravatar.cc/100?u=1',
          personName: 'Alex',
          activityType: ActivityType.visited,
          placeName: 'The Hidden Bar',
          quote: 'Best espresso martini I\'ve ever had.',
          timestamp: '22 MINS AGO',
        ),
        ActivityItem(
          avatarUrl: 'https://i.pravatar.cc/100?u=2',
          personName: 'Jordan',
          activityType: ActivityType.saved,
          placeName: 'Sunset Viewpoint',
          quote: 'Adding this to my weekend list!',
          timestamp: '1 HOUR AGO',
        ),
      ];

  static List<TrendingSpot> getTrending() => [
        TrendingSpot(
          imageUrl: 'https://picsum.photos/seed/neon/400/200',
          rating: 4.9,
          title: 'Neon Velvet',
          area: 'Soho, London',
          tags: ['COCKTAILS', 'ELECTRONIC', 'LATE NIGHT'],
        ),
        TrendingSpot(
          imageUrl: 'https://picsum.photos/seed/green/400/200',
          rating: 4.7,
          title: 'The Green House',
          area: 'Hackney, London',
          tags: ['BRUNCH', 'VEGAN'],
        ),
      ];
}
