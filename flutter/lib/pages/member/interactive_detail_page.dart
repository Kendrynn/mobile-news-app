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
  bool sortByLikes = false;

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

  Future<void> _showShareSheet(Json article) async {
    final title = str(article['title']);
    final content = str(article['content']);
    final excerpt = content.length > 140
        ? '${content.substring(0, 140)}...'
        : content;
    final link = '${Api.base}?action=articles&id=${number(article['id'])}';

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Bagikan Artikel',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  child: Icon(Icons.article_outlined),
                ),
                title: const Text('Salin Ringkasan Berita'),
                subtitle: const Text('Judul, cuplikan isi, dan tautan berita'),
                onTap: () async {
                  await Clipboard.setData(
                    ClipboardData(
                      text: '$title\n\n$excerpt\n\nTautan: $link\n— NewsHub',
                    ),
                  );
                  if (!sheetContext.mounted) return;
                  Navigator.pop(sheetContext);
                  if (mounted) {
                    notice(context, 'Ringkasan berita disalin ke clipboard');
                  }
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(child: Icon(Icons.link)),
                title: const Text('Salin Tautan Artikel'),
                subtitle: Text(
                  link,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () async {
                  await Clipboard.setData(ClipboardData(text: link));
                  if (!sheetContext.mounted) return;
                  Navigator.pop(sheetContext);
                  if (mounted) {
                    notice(context, 'Tautan artikel disalin ke clipboard');
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _mentionTag(String name) =>
      '@${name.trim().replaceAll(RegExp(r'\s+'), '')}';

  Widget _commentText(
    String text,
    ColorScheme scheme, {
    String? fallbackReplyTo,
  }) {
    final mentionStyle = TextStyle(
      color: scheme.primary,
      fontWeight: FontWeight.w600,
    );

    if (text.startsWith('@')) {
      final space = text.indexOf(' ');
      if (space > 1) {
        return Text.rich(
          TextSpan(
            children: [
              TextSpan(text: text.substring(0, space), style: mentionStyle),
              TextSpan(text: text.substring(space)),
            ],
          ),
        );
      }
    }

    if (fallbackReplyTo != null && fallbackReplyTo.trim().isNotEmpty) {
      return Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '${_mentionTag(fallbackReplyTo)} ',
              style: mentionStyle,
            ),
            TextSpan(text: text),
          ],
        ),
      );
    }

    return Text(text);
  }

  Future<void> _replyToComment(Json item) async {
    if (!api.member) {
      await action('POST', 'comments');
      return;
    }

    final ctrl = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Balas ${str(item['name'])}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '"${str(item['comment'])}"',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(dialogContext).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              autofocus: true,
              maxLength: 1000,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Tulis balasan Anda...',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              final value = ctrl.text.trim();
              if (value.isEmpty) {
                notice(dialogContext, 'Balasan tidak boleh kosong');
                return;
              }
              Navigator.pop(dialogContext, value);
            },
            child: const Text('Kirim'),
          ),
        ],
      ),
    );
    ctrl.dispose();

    if (text != null && text.isNotEmpty && mounted) {
      final mention = _mentionTag(str(item['name']));
      final replyBody = text.startsWith('@') ? text : '$mention $text';
      await action(
        'POST',
        'comments',
        body: {'comment': replyBody, 'parent_id': number(item['id'])},
      );
    }
  }

  Widget _commentCard(
    Json item, {
    bool isReply = false,
    String? replyToName,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final commentId = number(item['id']);
    final likes = number(item['likes']);
    final liked = item['liked'] == true;
    final isMine =
        api.member && number(item['user_id']) == number(api.user?['id']);

    final card = Card(
      margin: EdgeInsets.only(top: isReply ? 4 : 8, bottom: 4),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 8, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: isReply ? 14 : 16,
                  child: Icon(Icons.person_outline, size: isReply ? 16 : 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        str(item['name']),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        formatDate(item['created_at'], withTime: true),
                        style: TextStyle(
                          fontSize: 11,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isMine)
                  IconButton(
                    tooltip: 'Hapus komentar',
                    icon: const Icon(Icons.delete_outline, size: 20),
                    onPressed: busy
                        ? null
                        : () async {
                            final ok = await confirm(
                              context,
                              'Hapus komentar?',
                              'Komentar Anda akan dihapus.',
                            );
                            if (ok && mounted) {
                              await action('DELETE', 'comments', id: commentId);
                            }
                          },
                  ),
              ],
            ),
            const SizedBox(height: 8),
            _commentText(
              str(item['comment']),
              scheme,
              fallbackReplyTo: isReply ? replyToName : null,
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                TextButton.icon(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: liked
                        ? scheme.primary
                        : scheme.onSurfaceVariant,
                  ),
                  onPressed: busy
                      ? null
                      : () => action('PUT', 'comment_likes', id: commentId),
                  icon: Icon(
                    liked ? Icons.thumb_up : Icons.thumb_up_outlined,
                    size: 16,
                  ),
                  label: Text(likes > 0 ? 'Suka ($likes)' : 'Suka'),
                ),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: scheme.onSurfaceVariant,
                  ),
                  onPressed: busy ? null : () => _replyToComment(item),
                  icon: const Icon(Icons.reply, size: 16),
                  label: const Text('Balas'),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    if (!isReply) return card;
    return Container(
      margin: const EdgeInsets.only(left: 16),
      padding: const EdgeInsets.only(left: 12),
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(color: scheme.outlineVariant, width: 2),
        ),
      ),
      child: card,
    );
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
          final mainComments = comments
              .where((item) => number(item['parent_id']) == 0)
              .toList();

          if (sortByLikes) {
            mainComments.sort(
              (a, b) => number(b['likes']).compareTo(number(a['likes'])),
            );
          }
          final repliesByParent = <int, List<Json>>{};
          for (final item in comments) {
            final parentId = number(item['parent_id']);
            if (parentId > 0) {
              repliesByParent.putIfAbsent(parentId, () => []).add(item);
            }
          }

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
                              'reaction_type': reaction == 'like'
                                  ? 'none'
                                  : 'like',
                            },
                          ),
                  ),
                  FilterChip(
                    side: BorderSide.none,
                    label: Text('${article['dislikes']} Dislike'),
                    avatar: const Icon(Icons.thumb_down_alt_outlined, size: 18),
                    selected: reaction == 'dislike',
                    onSelected: busy
                        ? null
                        : (_) => action(
                            'PUT',
                            'reactions',
                            body: {
                              'reaction_type': reaction == 'dislike'
                                  ? 'none'
                                  : 'dislike',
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
                        : () => action(saved ? 'DELETE' : 'PUT', 'bookmarks'),
                  ),
                  ActionChip(
                    side: BorderSide.none,
                    avatar: const Icon(Icons.share_outlined, size: 18),
                    label: const Text('Bagikan'),
                    onPressed: () => _showShareSheet(article),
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
              for (final item in mainComments) ...[
                _commentCard(item),
                for (final reply
                    in (repliesByParent[number(item['id'])] ?? const <Json>[])
                        .reversed)
                  _commentCard(
                    reply,
                    isReply: true,
                    replyToName: str(item['name']),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}
