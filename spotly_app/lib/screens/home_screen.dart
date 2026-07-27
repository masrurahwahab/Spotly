import 'package:flutter/material.dart';
import '../models/mock_data.dart';
import '../models/home_models.dart';
import '../theme.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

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
                leading: IconButton(icon: const Icon(Icons.menu, color: Colors.white), onPressed: () {}),
                title: const Text('Spotly', style: TextStyle(fontWeight: FontWeight.bold, color: SpotlyTheme.brandLavender)),
                actions: [
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: CircleAvatar(backgroundColor: Colors.white.withOpacity(0.2)),
                  )
                ],
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildGreeting(),
                      const SizedBox(height: 32),
                      _buildVibesSection(),
                      const SizedBox(height: 32),
                      _buildActivitySection(),
                      const SizedBox(height: 32),
                      _buildTrendingSection(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGreeting() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Good evening, Explorer', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
        const SizedBox(height: 4),
        Text('The city is waking up to its neon glow. Where to?', style: TextStyle(fontSize: 14, color: Colors.white.withOpacity(0.7))),
      ],
    );
  }

  Widget _buildVibesSection() {
    final vibes = MockData.getVibes();
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Vibes for Right Now', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
            TextButton(onPressed: () {}, child: const Text('See all', style: TextStyle(color: Color(0xFF4FD1C5)))),
          ],
        ),
        SizedBox(
          height: 250,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: vibes.length,
            separatorBuilder: (_, __) => const SizedBox(width: 16),
            itemBuilder: (context, index) {
              final vibe = vibes[index];
              return Container(
                width: 260,
                decoration: SpotlyTheme.cardDecoration,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 180,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        image: DecorationImage(image: NetworkImage(vibe.imageUrl), fit: BoxFit.cover),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(vibe.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          Text(vibe.subtitle, style: TextStyle(color: Colors.white.withOpacity(0.6))),
                        ],
                      ),
                    )
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildActivitySection() {
    final activities = MockData.getActivity();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Following Activity', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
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
                    CircleAvatar(backgroundImage: NetworkImage(act.avatarUrl), radius: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          RichText(
                            text: TextSpan(
                              children: [
                                TextSpan(text: act.personName, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                                TextSpan(text: act.activityType == ActivityType.visited ? ' visited ' : ' saved '),
                                TextSpan(text: act.placeName, style: const TextStyle(color: Color(0xFF4FD1C5))),
                              ],
                            ),
                          ),
                          Text(act.quote, style: TextStyle(color: Colors.white.withOpacity(0.7)), maxLines: 2),
                          Text(act.timestamp, style: const TextStyle(color: Colors.grey, fontSize: 10)),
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
    final spots = MockData.getTrending();
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Trending Spots', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
            IconButton(icon: const Icon(Icons.tune, color: Colors.white), onPressed: () {}),
          ],
        ),
        ...spots.map((spot) => Container(
          margin: const EdgeInsets.only(bottom: 16),
          decoration: SpotlyTheme.cardDecoration,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(height: 180, decoration: BoxDecoration(borderRadius: const BorderRadius.vertical(top: Radius.circular(20)), image: DecorationImage(image: NetworkImage(spot.imageUrl), fit: BoxFit.cover))),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(spot.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                        Icon(spot.isSaved ? Icons.bookmark : Icons.bookmark_border, color: Colors.white),
                      ],
                    ),
                    Text(spot.area, style: TextStyle(color: Colors.white.withOpacity(0.6))),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: spot.tags.map((tag) => Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(border: Border.all(color: Colors.white30), borderRadius: BorderRadius.circular(12)), child: Text(tag, style: const TextStyle(color: Colors.white, fontSize: 10)))).toList(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        )),
      ],
    );
  }
}
