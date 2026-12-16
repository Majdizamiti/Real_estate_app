import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import '../../utils/app_colors.dart';
import '../../utils/app_localizations.dart';

class RealEstateNewsItem {
  final String title;
  final String snippet;
  final String date;
  final String category;
  final String imageUrl;

  RealEstateNewsItem({
    required this.title,
    required this.snippet,
    required this.date,
    required this.category,
    required this.imageUrl,
  });
}

class NewsScreen extends StatefulWidget {
  const NewsScreen({super.key});

  @override
  State<NewsScreen> createState() => _NewsScreenState();
}

class _NewsScreenState extends State<NewsScreen> {
  late Future<List<RealEstateNewsItem>> _newsFuture;

  @override
  void initState() {
    super.initState();
    _newsFuture = _fetchRealEstateNews();
  }

  /// REST API fetch using http package + FutureBuilder
  Future<List<RealEstateNewsItem>> _fetchRealEstateNews() async {
    try {
      final url = Uri.parse('https://jsonplaceholder.typicode.com/posts?_limit=10');
      final response = await http.get(url).timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final List<dynamic> jsonList = jsonDecode(response.body);
        final List<String> categories = [
          'Market Trends',
          'Mortgage Rates',
          'Investment',
          'Architecture',
          'City News'
        ];
        final List<String> images = [
          'https://images.unsplash.com/photo-1560518883-ce09059eeffa?auto=format&fit=crop&w=600&q=80',
          'https://images.unsplash.com/photo-1512917774080-9991f1c4c750?auto=format&fit=crop&w=600&q=80',
          'https://images.unsplash.com/photo-1600585154340-be6161a56a0c?auto=format&fit=crop&w=600&q=80',
          'https://images.unsplash.com/photo-1497366216548-37526070297c?auto=format&fit=crop&w=600&q=80',
        ];

        return jsonList.asMap().entries.map((entry) {
          final idx = entry.key;
          final item = entry.value;
          return RealEstateNewsItem(
            title: item['title'] ?? 'Real Estate Headline ${idx + 1}',
            snippet: item['body'] ?? 'Detailed insight into property market trends, mortgage rates, and urban development.',
            date: 'May ${idx + 10}, 2025',
            category: categories[idx % categories.length],
            imageUrl: images[idx % images.length],
          );
        }).toList();
      }
    } catch (_) {}

    // Fallback static list on network timeout/offline
    return [
      RealEstateNewsItem(
        title: 'Global Property Prices Surge in Q2 2025',
        snippet: 'Real estate investment interest reaches unprecedented levels amidst low interest rates and high demand for luxury villas.',
        date: 'May 18, 2025',
        category: 'Market Trends',
        imageUrl: 'https://images.unsplash.com/photo-1560518883-ce09059eeffa?auto=format&fit=crop&w=600&q=80',
      ),
      RealEstateNewsItem(
        title: 'Top 5 Cities for High Rental Yields',
        snippet: 'Discover the most profitable urban hubs for buy-to-let property investors this fiscal year.',
        date: 'May 16, 2025',
        category: 'Investment',
        imageUrl: 'https://images.unsplash.com/photo-1512917774080-9991f1c4c750?auto=format&fit=crop&w=600&q=80',
      ),
      RealEstateNewsItem(
        title: 'Sustainable Architecture Takes Center Stage',
        snippet: 'Solar-powered eco-apartments and green construction standards transform modern housing designs.',
        date: 'May 14, 2025',
        category: 'Architecture',
        imageUrl: 'https://images.unsplash.com/photo-1600585154340-be6161a56a0c?auto=format&fit=crop&w=600&q=80',
      ),
      RealEstateNewsItem(
        title: 'Smart Home Automation Boosting Property Values',
        snippet: 'Homes equipped with integrated smart security, HVAC, and energy monitoring command up to 15% higher resale prices.',
        date: 'May 12, 2025',
        category: 'Technology',
        imageUrl: 'https://images.unsplash.com/photo-1497366216548-37526070297c?auto=format&fit=crop&w=600&q=80',
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: Text(
          loc.translate('news'),
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
      ),
      body: FutureBuilder<List<RealEstateNewsItem>>(
        future: _newsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 48, color: Colors.redAccent),
                  const SizedBox(height: 12),
                  Text(
                    loc.translate('error_occurred'),
                    style: GoogleFonts.poppins(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _newsFuture = _fetchRealEstateNews();
                      });
                    },
                    child: Text(loc.translate('retry')),
                  ),
                ],
              ),
            );
          }

          final newsList = snapshot.data ?? [];
          if (newsList.isEmpty) {
            return Center(
              child: Text(
                loc.translate('no_properties'),
                style: GoogleFonts.poppins(color: AppColors.textSecondary),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: newsList.length,
            itemBuilder: (context, index) {
              final news = newsList[index];
              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.cardShadow,
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius:
                          const BorderRadius.vertical(top: Radius.circular(16)),
                      child: Image.network(
                        news.imageUrl,
                        height: 180,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          height: 180,
                          color: Colors.grey.shade300,
                          child: const Icon(Icons.apartment, size: 48),
                        ),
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
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withAlpha(25),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  news.category,
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                              Text(
                                news.date,
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            news.title,
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            news.snippet,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
