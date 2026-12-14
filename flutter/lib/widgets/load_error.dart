import 'package:flutter/material.dart';

class LoadError extends StatelessWidget {
  final Object error;
  final VoidCallback retry;

  const LoadError(this.error, this.retry, {super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 42),
            const SizedBox(height: 12),
            Text('$error', textAlign: TextAlign.center),
            TextButton(onPressed: retry, child: const Text('Coba lagi')),
          ],
        ),
      ),
    );
  }
}
