import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/api_client.dart';
import '../../utils/date_format.dart';
import '../../utils/dialogs.dart';
import '../../widgets/article_body.dart';
import '../../widgets/load_error.dart';

class InteractiveDetail extends StatefulWidget {
  final int id;
  final Future<bool> Function() login;

  const InteractiveDetail(this.id, {super.key, required this.login});

  @override
  State<InteractiveDetail> createState() => _InteractiveDetailState();
}

class _InteractiveDetailState extends State<InteractiveDetail> {
  final comment = TextEditingController();
  late Future<List<dynamic>> future;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    reload();
  }

  @override
  void dispose() {
    comment.dispose();
    super.dispose();
  }

  void reload() {
    future = Future.wait([
      api.detail(widget.id),
      api.list('comments', id: widget.id),
    ]);
  }

  Future<void> action(
    String method,
    String endpoint, {
    int? id,
    Json? body,
  }) async {
    if (!api.member) {
      if (api.admin) {
        notice(context, 'Interaksi hanya tersedia untuk member.');
        return;
      }
      final ok = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Gabung dengan NewsHub'),
          content: const Text(
            'Masuk atau daftar untuk berinteraksi dengan berita.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Nanti'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Masuk / Daftar'),
            ),
          ],
        ),
      );
      if (ok == true && mounted) {
        await widget.login();
        if (mounted) {
          setState(reload); // Tekan aksi lagi setelah login.
        }
      }
      return;
    }

    if (!mounted) return;
    setState(() => busy = true);

    try {
      await api.request(method, endpoint, id: id ?? widget.id, body: body);
      if (mounted) {
        if (endpoint == 'comments' && method == 'POST') {
          comment.clear();
        }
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
    return Scaffold(
      appBar: AppBar(title: const Text('NewsHub.')),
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
          final reaction = str(article['my_reaction']);
          final saved = article['bookmarked'] == true;

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              ArticleBody(article),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilterChip(
                    side: BorderSide.none,
                    label: Text('${article['likes']} Like'),
                    avatar: const Icon(Icons.thumb_up_alt_outlined, size: 18),
                    selected: reaction == 'like',
                    onSelected: busy
                        ? null
                        : (_) => action(
                            'PUT',
                            'reactions',
                            body: {
                              'reaction_type':
                                  reaction == 'like' ? 'none' : 'like',
                            },
                          ),
                  ),
                  FilterChip(
                    side: BorderSide.none,
                    label: Text('${article['dislikes']} Dislike'),
                    avatar:
                        const Icon(Icons.thumb_down_alt_outlined, size: 18),
                    selected: reaction == 'dislike',
                    onSelected: busy
                        ? null
                        : (_) => action(
                            'PUT',
                            'reactions',
                            body: {
                              'reaction_type':
                                  reaction == 'dislike' ? 'none' : 'dislike',
                            },
                          ),
                  ),
                  ActionChip(
                    side: BorderSide.none,
                    avatar: Icon(
                      saved ? Icons.bookmark : Icons.bookmark_border,
                    ),
                    label: Text(saved ? 'Tersimpan' : 'Simpan'),
                    onPressed: busy
                        ? null
                        : () => action(
                            saved ? 'DELETE' : 'PUT',
                            'bookmarks',
                          ),
                  ),
                  ActionChip(
                    side: BorderSide.none,
                    avatar: const Icon(Icons.share_outlined, size: 18),
                    label: const Text('Bagikan'),
                    onPressed: () async {
                      final title = str(article['title']);
                      final content = str(article['content']);
                      final excerpt = content.length > 140
                          ? '${content.substring(0, 140)}...'
                          : content;
                      await Clipboard.setData(
                        ClipboardData(text: '$title\n\n$excerpt\n\n— NewsHub'),
                      );
                      if (context.mounted) {
                        notice(context, 'Ringkasan berita disalin ke clipboard');
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(),
              Text(
                'Diskusi (${comments.length})',
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              if (api.member) ...[
                TextField(
                  controller: comment,
                  maxLength: 1000,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText: 'Tulis komentar Anda...',
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    onPressed: busy
                        ? null
                        : () {
                            if (comment.text.trim().isEmpty) {
                              notice(context, 'Komentar tidak boleh kosong');
                              return;
                            }
                            action(
                              'POST',
                              'comments',
                              body: {'comment': comment.text},
                            );
                          },
                    icon: const Icon(Icons.send),
                    label: const Text('Kirim'),
                  ),
                ),
              ] else if (!api.admin)
                FilledButton.tonalIcon(
                  onPressed: busy ? null : () => action('POST', 'comments'),
                  icon: const Icon(Icons.login),
                  label: const Text('Masuk untuk berkomentar'),
                ),
              if (comments.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Belum ada komentar.'),
                ),
              ...comments.map(
                (item) => Card(
                  child: ListTile(
                    leading: const CircleAvatar(
                      child: Icon(Icons.person_outline),
                    ),
                    title: Text(
                      str(item['name']),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      '${item['comment']}\n${formatDate(item['created_at'], withTime: true)}',
                    ),
                    trailing: api.member &&
                            number(item['user_id']) == number(api.user?['id'])
                        ? IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: busy
                                ? null
                                : () async {
                                    final ok = await confirm(
                                      context,
                                      'Hapus komentar?',
                                      'Komentar Anda akan dihapus.',
                                    );
                                    if (ok && mounted) {
                                      await action(
                                        'DELETE',
                                        'comments',
                                        id: number(item['id']),
                                      );
                                    }
                                  },
                          )
                        : null,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
