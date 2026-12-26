import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../theme/app_theme.dart';
import '../utils/date_format.dart';
import 'news_image.dart';

class NewsCard extends StatelessWidget {
  final Json article;
  final VoidCallback onTap;
  final bool featured;
  final int? rank;

  const NewsCard(
    this.article,
    this.onTap, {
    super.key,
    this.featured = false,
    this.rank,
  });

  @override
  Widget build(BuildContext context) {
    final images = articleImages(article);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: featured
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    NewsImageSlider(images, height: 210),
                    const SizedBox(height: 12),
                    _info(context),
                  ],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 105,
                      child: Stack(
                        children: [
                          NewsImage(
                            images.isEmpty ? '' : images.first,
                            height: 104,
                          ),
                          if (images.length > 1)
                            Positioned(
                              right: 6,
                              bottom: 6,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black54,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${images.length} foto',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: _info(context)),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _info(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (rank != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  color: blue.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '#$rank',
                  style: const TextStyle(
                    color: blue,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
            Expanded(
              child: Text(
                str(article['category']).toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: blue,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          str(article['title']),
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: featured ? 23 : 16,
            fontWeight: FontWeight.w800,
            color: scheme.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '${article['author']} • ${formatDate(article['created_at'])}',
          style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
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
