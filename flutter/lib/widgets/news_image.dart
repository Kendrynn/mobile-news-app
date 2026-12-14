import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class NewsImage extends StatelessWidget {
  final String url;
  final double height;

  const NewsImage(this.url, {super.key, this.height = 180});

  @override
  Widget build(BuildContext context) {
    Widget placeholder() => Container(
      height: height,
      color: ink,
      child: const Center(
        child: Icon(Icons.newspaper_rounded, color: Colors.white70, size: 42),
      ),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: url.isEmpty
          ? placeholder()
          : Image.network(
              url,
              height: height,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => placeholder(),
            ),
    );
  }
}
