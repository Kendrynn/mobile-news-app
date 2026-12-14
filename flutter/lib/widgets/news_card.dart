import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../theme/app_theme.dart';
import 'news_image.dart';

class NewsCard extends StatelessWidget {
  final Json article;
  final VoidCallback onTap;
  final bool featured;

  const NewsCard(this.article, this.onTap, {super.key, this.featured = false});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: featured
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    NewsImage(str(article['image_url']), height: 210),
                    const SizedBox(height: 12),
                    _info(),
                  ],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 105,
                      child: NewsImage(str(article['image_url']), height: 104),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: _info()),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _info() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          str(article['category']).toUpperCase(),
          style: const TextStyle(
            color: blue,
            fontSize: 11,
            fontWeight: FontWeight.bold,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          str(article['title']),
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: featured ? 23 : 16,
            fontWeight: FontWeight.w800,
            color: ink,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '${article['author']} • ${str(article['created_at']).split(' ').first}',
          style: const TextStyle(fontSize: 11, color: Colors.black54),
        ),
        const SizedBox(height: 6),
        Text(
          '👍 ${article['likes']}    💬 ${article['comment_count']}',
          style: const TextStyle(fontSize: 12),
        ),
      ],
    );
  }
}
