import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../theme/app_theme.dart';
import '../../widgets/load_error.dart';
import '../../widgets/news_card.dart';

typedef OpenArticle = Future<void> Function(BuildContext context, int id);

class ReaderPage extends StatefulWidget {
  final OpenArticle openArticle;
  final bool explore;
  final bool saved;

  const ReaderPage({
    super.key,
    required this.openArticle,
    this.explore = false,
    this.saved = false,
  });

  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends State<ReaderPage> {
  late Future<List<List<Json>>> future;
  String search = '';
  String category = 'Semua';

  @override
  void initState() {
    super.initState();
    reload();
  }

  void reload() {
    future = Future.wait([
      api.list(widget.saved ? 'bookmarks' : 'articles'),
      api.list('categories'),
    ]);
  }

  Future<void> refresh() async {
    setState(reload);
    try {
      await future;
    } catch (_) {}
  }

  Future<void> _open(Json article) async {
    await widget.openArticle(context, number(article['id']));
    if (mounted) {
      await refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<List<Json>>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return LoadError(snapshot.error!, () => setState(reload));
        }

        final all = snapshot.data![0];
        final cats = snapshot.data![1];
        final names = ['Semua', ...cats.map((e) => str(e['name']))];
        final chosen = names.contains(category) ? category : 'Semua';
        final rows = all.where((article) {
          final matchesCategory =
              chosen == 'Semua' || article['category'] == chosen;
          final matchesQuery = '${article['title']} ${article['content']}'
              .toLowerCase()
              .contains(search.toLowerCase());
          return matchesCategory && matchesQuery;
        }).toList();

        final showFeatured =
            rows.isNotEmpty && !widget.explore && !widget.saved;

        return RefreshIndicator(
          onRefresh: refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 30),
            children: [
              Text(
                widget.saved
                    ? 'Koleksi Anda'
                    : widget.explore
                        ? 'Eksplorasi berita'
                        : 'Wawasan hari ini',
                style: const TextStyle(
                  fontSize: 29,
                  fontWeight: FontWeight.w900,
                  color: ink,
                ),
              ),
              Text(
                widget.saved
                    ? 'Baca kembali berita pilihan Anda.'
                    : 'Temukan perspektif baru setiap hari.',
              ),
              const SizedBox(height: 18),
              TextField(
                onChanged: (value) => setState(() => search = value),
                decoration: const InputDecoration(
                  hintText: 'Cari berita...',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: names
                      .map(
                        (name) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(name),
                            selected: chosen == name,
                            onSelected: (_) =>
                                setState(() => category = name),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: 12),
              if (rows.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(30),
                  child: Center(child: Text('Tidak ada berita.')),
                ),
              if (showFeatured) ...[
                const Text(
                  'TOP STORY',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                    color: blue,
                  ),
                ),
                NewsCard(
                  rows.first,
                  () => _open(rows.first),
                  featured: true,
                ),
                const SizedBox(height: 18),
                const Text(
                  'Berita lainnya',
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                ),
              ],
              ...rows
                  .skip(showFeatured ? 1 : 0)
                  .map((article) => NewsCard(article, () => _open(article))),
            ],
          ),
        );
      },
    );
  }
}
