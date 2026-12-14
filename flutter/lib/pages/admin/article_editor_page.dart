import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../utils/dialogs.dart';
import '../../widgets/load_error.dart';
import '../../widgets/news_image.dart';

class ArticleEditor extends StatefulWidget {
  final Json? row;

  const ArticleEditor({super.key, this.row});

  @override
  State<ArticleEditor> createState() => _ArticleEditorState();
}

class _ArticleEditorState extends State<ArticleEditor> {
  final form = GlobalKey<FormState>();
  late final title = TextEditingController(text: str(widget.row?['title']));
  late final content = TextEditingController(
    text: str(widget.row?['content']),
  );
  late final image = TextEditingController(
    text: str(widget.row?['image_url']),
  );

  late Future<List<Json>> cats;
  int? category;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    category = widget.row == null ? null : number(widget.row!['category_id']);
    cats = api.list('categories');
  }

  @override
  void dispose() {
    title.dispose();
    content.dispose();
    image.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    setState(() => busy = true);

    try {
      await api.request(
        widget.row == null ? 'POST' : 'PUT',
        'articles',
        id: widget.row == null ? null : number(widget.row!['id']),
        body: {
          'title': title.text,
          'content': content.text,
          'image_url': image.text,
          'category_id': category,
        },
      );
      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        notice(context, e);
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.row == null ? 'Tulis berita' : 'Edit berita'),
      ),
      body: FutureBuilder<List<Json>>(
        future: cats,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return LoadError(
              snapshot.error!,
              () => setState(() => cats = api.list('categories')),
            );
          }

          final rows = snapshot.data!;
          final selected =
              rows.any((r) => number(r['id']) == category) ? category : null;

          return Form(
            key: form,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'Ruang redaksi',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: title,
                  maxLength: 180,
                  decoration: const InputDecoration(labelText: 'Judul berita'),
                  validator: (value) => (value ?? '').trim().length < 5
                      ? 'Minimal 5 karakter'
                      : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  initialValue: selected,
                  decoration: const InputDecoration(labelText: 'Kategori'),
                  items: rows
                      .map(
                        (row) => DropdownMenuItem(
                          value: number(row['id']),
                          child: Text(str(row['name'])),
                        ),
                      )
                      .toList(),
                  onChanged:
                      busy ? null : (value) => setState(() => category = value),
                  validator: (value) => value == null ? 'Pilih kategori' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: image,
                  decoration: const InputDecoration(
                    labelText: 'URL gambar HTTPS (opsional)',
                    hintText: 'https://...',
                  ),
                  onChanged: (_) => setState(() {}),
                  validator: (value) {
                    final text = (value ?? '').trim();
                    if (text.isEmpty) return null;
                    if (text.length > 500) return 'URL maksimal 500 karakter';
                    final uri = Uri.tryParse(text);
                    if (uri == null ||
                        uri.scheme != 'https' ||
                        uri.host.isEmpty) {
                      return 'URL gambar harus diawali https:// yang valid';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 10),
                NewsImage(image.text, height: 140),
                const SizedBox(height: 12),
                TextFormField(
                  controller: content,
                  minLines: 8,
                  maxLines: 15,
                  maxLength: 20000,
                  decoration: const InputDecoration(
                    labelText: 'Isi berita',
                    alignLabelWithHint: true,
                  ),
                  validator: (value) => (value ?? '').trim().length < 20
                      ? 'Minimal 20 karakter'
                      : null,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: busy ? null : save,
                  icon: const Icon(Icons.publish),
                  label: Text(busy ? 'Menyimpan...' : 'Simpan dan terbitkan'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
