import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../utils/dialogs.dart';
import '../../widgets/load_error.dart';
import '../reader/basic_detail_page.dart';
import 'article_editor_page.dart';
import 'name_dialog.dart';

class ManagePage extends StatefulWidget {
  final String type;

  const ManagePage(this.type, {super.key});

  @override
  State<ManagePage> createState() => _ManagePageState();
}

class _ManagePageState extends State<ManagePage> {
  late Future<List<Json>> future;
  bool busy = false;

  bool get news => widget.type == 'articles';
  bool get cats => widget.type == 'categories';
  bool get moderation => widget.type == 'moderation';

  String get label => news
      ? 'Berita'
      : cats
          ? 'Kategori'
          : moderation
              ? 'Komentar'
              : 'Member';

  @override
  void initState() {
    super.initState();
    reload();
  }

  void reload() {
    future = api.list(widget.type);
  }

  Future<void> edit([Json? row]) async {
    if (news) {
      final changed = await Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (_) => ArticleEditor(row: row)),
      );
      if (changed == true && mounted) {
        setState(reload);
      }
      return;
    }

    if (!cats) return;

    final value = await showDialog<String>(
      context: context,
      builder: (_) => NameDialog(
        initial: str(row?['name']),
        title: row == null ? 'Kategori baru' : 'Edit kategori',
      ),
    );

    if (value == null || !mounted) return;
    setState(() => busy = true);

    try {
      await api.request(
        row == null ? 'POST' : 'PUT',
        'categories',
        id: row == null ? null : number(row['id']),
        body: {'name': value},
      );
      if (mounted) {
        notice(context, 'Kategori disimpan');
        setState(reload);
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

  Future<void> remove(Json row) async {
    final confirmed = await confirm(
      context,
      'Hapus $label?',
      'Data terkait dapat ikut terhapus. Lanjutkan?',
    );
    if (!confirmed || !mounted) return;

    setState(() => busy = true);
    try {
      await api.request(
        'DELETE',
        moderation ? 'comments' : widget.type,
        id: number(row['id']),
      );
      if (mounted) {
        notice(context, 'Data dihapus');
        setState(reload);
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
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Kelola $label',
                  style: const TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (news || cats)
                FilledButton.icon(
                  onPressed: busy ? null : () => edit(),
                  icon: const Icon(Icons.add),
                  label: const Text('Tambah'),
                ),
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<List<Json>>(
            future: future,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return LoadError(snapshot.error!, () => setState(reload));
              }
              if (snapshot.data!.isEmpty) {
                return const Center(child: Text('Belum ada data.'));
              }

              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: snapshot.data!.length,
                itemBuilder: (context, index) {
                  final row = snapshot.data![index];
                  return Card(
                    child: ListTile(
                      onTap: news
                          ? () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => BasicDetail(number(row['id'])),
                              ),
                            )
                          : null,
                      leading: Icon(
                        news
                            ? Icons.article_outlined
                            : cats
                                ? Icons.category_outlined
                                : moderation
                                    ? Icons.chat_outlined
                                    : Icons.person_outline,
                      ),
                      title: Text(
                        str(news ? row['title'] : row['name']),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        str(
                          news
                              ? row['category']
                              : moderation
                                  ? '${row['title']}\n${row['comment']}'
                                  : row['email'],
                        ),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: PopupMenuButton<String>(
                        enabled: !busy,
                        onSelected: (value) {
                          if (value == 'edit') {
                            edit(row);
                          } else {
                            remove(row);
                          }
                        },
                        itemBuilder: (_) => [
                          if (news || cats)
                            const PopupMenuItem(
                              value: 'edit',
                              child: Text('Edit'),
                            ),
                          const PopupMenuItem(
                            value: 'delete',
                            child: Text('Hapus'),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
