import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../widgets/article_body.dart';
import '../../widgets/load_error.dart';

class BasicDetail extends StatefulWidget {
  final int id;

  const BasicDetail(this.id, {super.key});

  @override
  State<BasicDetail> createState() => _BasicDetailState();
}

class _BasicDetailState extends State<BasicDetail> {
  late Future<List<dynamic>> future;

  @override
  void initState() {
    super.initState();
    reload();
  }

  void reload() {
    future = Future.wait([
      api.detail(widget.id),
      api.list('comments', id: widget.id),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail berita')),
      body: FutureBuilder<List<dynamic>>(
        future: future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return LoadError(snapshot.error!, () => setState(reload));
          }

          final article = snapshot.data![0] as Json;
          final comments = snapshot.data![1] as List<Json>;

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              ArticleBody(article),
              const Divider(),
              Text(
                'Komentar (${comments.length})',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                ),
              ),
              if (comments.isEmpty) const Text('Belum ada komentar.'),
              ...comments.map(
                (comment) => ListTile(
                  title: Text(str(comment['name'])),
                  subtitle: Text(str(comment['comment'])),
                  leading: const CircleAvatar(child: Icon(Icons.person)),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
