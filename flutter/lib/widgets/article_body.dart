import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../theme/app_theme.dart';
import 'news_image.dart';

class ArticleBody extends StatelessWidget {
  final Json article;

  const ArticleBody(this.article, {super.key});

  @override
  Widget build(BuildContext context) {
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
          style: const TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w900,
            color: ink,
            height: 1.15,
          ),
        ),
        const SizedBox(height: 14),
        Text('${article['author']} • ${article['created_at']}'),
        const SizedBox(height: 18),
        NewsImage(str(article['image_url']), height: 240),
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
