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
  late final List<TextEditingController> imageCtrls;

  late Future<List<Json>> cats;
  int? category;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    category = widget.row == null ? null : number(widget.row!['category_id']);
    final initialImages =
        widget.row == null ? <String>[] : articleImages(widget.row!);
    imageCtrls = (initialImages.isEmpty ? [''] : initialImages)
        .map((url) => TextEditingController(text: url))
        .toList();
    cats = api.list('categories');
  }

  @override
  void dispose() {
    title.dispose();
    content.dispose();
    for (final ctrl in imageCtrls) {
      ctrl.dispose();
    }
    super.dispose();
  }

  List<String> get _previewImages => imageCtrls
      .map((c) => c.text.trim())
      .where((u) => u.isNotEmpty)
      .toList();

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    setState(() => busy = true);

    final images = _previewImages;
    try {
      await api.request(
        widget.row == null ? 'POST' : 'PUT',
        'articles',
        id: widget.row == null ? null : number(widget.row!['id']),
        body: {
          'title': title.text.trim(),
          'content': content.text.trim(),
          'image_url': images.isEmpty ? '' : images.first,
          'images': images,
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
                ...List.generate(imageCtrls.length, (index) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: TextFormField(
                      controller: imageCtrls[index],
                      decoration: InputDecoration(
                        labelText: index == 0
                            ? 'URL gambar ${index + 1} HTTPS (opsional)'
                            : 'URL gambar ${index + 1} HTTPS',
                        hintText: 'https://...',
                        suffixIcon: imageCtrls.length > 1
                            ? IconButton(
                                tooltip: 'Hapus gambar',
                                onPressed: busy
                                    ? null
                                    : () => setState(() {
                                        final removed = imageCtrls.removeAt(
                                          index,
                                        );
                                        removed.dispose();
                                      }),
                                icon: const Icon(Icons.close),
                              )
                            : null,
                      ),
                      onChanged: (_) => setState(() {}),
                      validator: (value) {
                        final text = (value ?? '').trim();
                        if (text.isEmpty) return null;
                        if (text.length > 500) {
                          return 'URL maksimal 500 karakter';
                        }
                        final uri = Uri.tryParse(text);
                        if (uri == null ||
                            uri.scheme != 'https' ||
                            uri.host.isEmpty) {
                          return 'URL gambar harus diawali https:// yang valid';
                        }
                        return null;
                      },
                    ),
                  );
                }),
                if (imageCtrls.length < 10)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: busy
                          ? null
                          : () => setState(
                              () => imageCtrls.add(TextEditingController()),
                            ),
                      icon: const Icon(Icons.add_photo_alternate_outlined),
                      label: const Text('Tambah gambar'),
                    ),
                  ),
                const SizedBox(height: 6),
                NewsImageSlider(_previewImages, height: 160),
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
