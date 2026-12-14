import 'dart:async';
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
  static const _pageSize = 8;

  final searchCtrl = TextEditingController();
  Timer? _debounce;

  List<Json> categories = [];
  List<Json> items = [];
  bool loading = true;
  bool loadingMore = false;
  bool hasMore = false;
  int page = 1;
  int? selectedCategoryId;
  String search = '';
  Object? error;

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadInitial({bool showSpinner = true}) async {
    if (showSpinner && mounted) {
      setState(() {
        loading = true;
        error = null;
      });
    }

    try {
      final catsFuture = api.list('categories');
      if (widget.saved) {
        final results = await Future.wait([
          api.list('bookmarks'),
          catsFuture,
        ]);
        if (!mounted) return;
        setState(() {
          items = results[0];
          categories = results[1];
          hasMore = false;
          page = 1;
          loading = false;
          error = null;
        });
      } else {
        final results = await Future.wait([
          api.articlesPage(
            query: search,
            categoryId: selectedCategoryId,
            sort: widget.explore ? 'popular' : 'latest',
            page: 1,
            limit: _pageSize,
          ),
          catsFuture,
        ]);
        if (!mounted) return;
        final pageResult = results[0] as ArticlePageResult;
        setState(() {
          items = pageResult.items;
          hasMore = pageResult.hasMore;
          page = 1;
          categories = results[1] as List<Json>;
          loading = false;
          error = null;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = e;
        loading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (loadingMore || !hasMore || widget.saved) return;
    setState(() => loadingMore = true);
    try {
      final nextPage = page + 1;
      final res = await api.articlesPage(
        query: search,
        categoryId: selectedCategoryId,
        sort: widget.explore ? 'popular' : 'latest',
        page: nextPage,
        limit: _pageSize,
      );
      if (!mounted) return;
      setState(() {
        items = [...items, ...res.items];
        page = nextPage;
        hasMore = res.hasMore;
        loadingMore = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() => loadingMore = false);
      }
    }
  }

  void _onSearchChanged(String value) {
    search = value;
    if (widget.saved) {
      setState(() {});
      return;
    }
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      _loadInitial(showSpinner: false);
    });
    setState(() {});
  }

  void _selectCategory(int? id) {
    if (selectedCategoryId == id) return;
    setState(() => selectedCategoryId = id);
    if (!widget.saved) {
      _loadInitial(showSpinner: false);
    }
  }

  Future<void> _open(Json article) async {
    await widget.openArticle(context, number(article['id']));
    if (mounted) {
      await _loadInitial(showSpinner: false);
    }
  }

  List<Json> get _visibleItems {
    if (!widget.saved) return items;
    return items.where((article) {
      final matchesCategory = selectedCategoryId == null ||
          number(article['category_id']) == selectedCategoryId;
      final matchesQuery = search.trim().isEmpty ||
          '${article['title']} ${article['content']}'
              .toLowerCase()
              .contains(search.trim().toLowerCase());
      return matchesCategory && matchesQuery;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (error != null && items.isEmpty) {
      return LoadError(error!, () => _loadInitial());
    }

    final scheme = Theme.of(context).colorScheme;
    final rows = _visibleItems;
    final showFeatured = rows.isNotEmpty &&
        !widget.explore &&
        !widget.saved &&
        search.trim().isEmpty &&
        selectedCategoryId == null;

    return RefreshIndicator(
      onRefresh: () => _loadInitial(showSpinner: false),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 30),
        children: [
          Text(
            widget.saved
                ? 'Koleksi Anda'
                : widget.explore
                    ? 'Berita terpopuler'
                    : 'Wawasan hari ini',
            style: TextStyle(
              fontSize: 29,
              fontWeight: FontWeight.w900,
              color: scheme.onSurface,
            ),
          ),
          Text(
            widget.saved
                ? 'Baca kembali berita pilihan Anda.'
                : widget.explore
                    ? 'Diurutkan berdasarkan reaksi dan diskusi terbanyak.'
                    : 'Temukan perspektif baru setiap hari.',
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: searchCtrl,
            onChanged: _onSearchChanged,
            decoration: InputDecoration(
              hintText: 'Cari berita...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: search.isNotEmpty
                  ? IconButton(
                      tooltip: 'Hapus pencarian',
                      onPressed: () {
                        searchCtrl.clear();
                        _onSearchChanged('');
                      },
                      icon: const Icon(Icons.close),
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: const Text('Semua'),
                    selected: selectedCategoryId == null,
                    onSelected: (_) => _selectCategory(null),
                  ),
                ),
                ...categories.map((cat) {
                  final catId = number(cat['id']);
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(str(cat['name'])),
                      selected: selectedCategoryId == catId,
                      onSelected: (_) => _selectCategory(catId),
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (rows.isEmpty)
            const Padding(
              padding: EdgeInsets.all(30),
              child: Center(child: Text('Tidak ada berita yang cocok.')),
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
          ...List.generate(
            rows.length - (showFeatured ? 1 : 0),
            (i) {
              final idx = showFeatured ? i + 1 : i;
              final article = rows[idx];
              return NewsCard(
                article,
                () => _open(article),
                rank: widget.explore ? idx + 1 : null,
              );
            },
          ),
          if (hasMore && !widget.saved) ...[
            const SizedBox(height: 12),
            Center(
              child: OutlinedButton.icon(
                onPressed: loadingMore ? null : _loadMore,
                icon: loadingMore
                    ? const SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.expand_more),
                label: Text(loadingMore ? 'Memuat...' : 'Muat lebih banyak'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
