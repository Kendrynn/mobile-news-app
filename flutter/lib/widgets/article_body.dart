import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../theme/app_theme.dart';
import '../utils/date_format.dart';
import 'news_image.dart';

class ArticleBody extends StatelessWidget {
  final Json article;

  const ArticleBody(this.article, {super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          str(article['category']).toUpperCase(),
          style: const TextStyle(
            color: blue,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          str(article['title']),
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w900,
            color: scheme.onSurface,
            height: 1.15,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          '${article['author']} • ${formatDate(article['created_at'], withTime: true)}',
          style: TextStyle(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 18),
        NewsImageSlider(articleImages(article), height: 240),
        const SizedBox(height: 20),
        Text(
          str(article['content']),
          style: const TextStyle(fontSize: 17, height: 1.7),
        ),
        const SizedBox(height: 22),
      ],
    );
  }
}
