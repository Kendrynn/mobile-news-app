import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../utils/date_format.dart';
import '../../utils/dialogs.dart';
import '../../widgets/load_error.dart';
import '../reader/reader_page.dart';

class NotificationsPage extends StatefulWidget {
  final OpenArticle openArticle;

  const NotificationsPage({super.key, required this.openArticle});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  List<Json> items = [];
  bool loading = true;
  bool markingAll = false;
  Object? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = items.isEmpty;
      error = null;
    });
    try {
      final res = await api.request('GET', 'notifications');
      final list = (res['data'] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      if (mounted) {
        setState(() {
          items = list;
          loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          error = e;
          loading = false;
        });
      }
    }
  }

  Future<void> _markAllRead() async {
    setState(() => markingAll = true);
    try {
      await api.request('PUT', 'notifications');
      if (mounted) {
        setState(() {
          items = items
              .map((item) => {...item, 'is_read': true})
              .toList(growable: false);
        });
        notice(context, 'Semua notifikasi ditandai sudah dibaca');
      }
    } catch (e) {
      if (mounted) {
        notice(context, e);
      }
    } finally {
      if (mounted) {
        setState(() => markingAll = false);
      }
    }
  }

  Future<void> _openItem(Json item) async {
    final notifId = number(item['id']);
    final articleId = number(item['article_id']);
    final isRead = item['is_read'] == true;

    if (!isRead && notifId > 0) {
      setState(() {
        items = items
            .map((e) => number(e['id']) == notifId ? {...e, 'is_read': true} : e)
            .toList(growable: false);
      });
      try {
        await api.request('PUT', 'notifications', id: notifId);
      } catch (e) {
        if (mounted) {
          notice(context, e);
        }
      }
    }

    if (!mounted || articleId <= 0) return;
    await widget.openArticle(context, articleId);
    if (mounted) {
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasUnread = items.any((item) => item['is_read'] != true);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifikasi'),
        actions: [
          if (hasUnread)
            TextButton.icon(
              onPressed: markingAll ? null : _markAllRead,
              icon: const Icon(Icons.done_all, size: 18),
              label: const Text('Tandai dibaca'),
            ),
        ],
      ),
      body: Builder(
        builder: (context) {
          if (loading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (error != null && items.isEmpty) {
            return LoadError(error!, _load);
          }
          if (items.isEmpty) {
            return RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                children: const [
                  SizedBox(height: 140),
                  Icon(Icons.notifications_none_outlined, size: 52),
                  SizedBox(height: 12),
                  Center(
                    child: Text(
                      'Belum ada notifikasi',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  SizedBox(height: 6),
                  Center(
                    child: Text(
                      'Balasan pada komentar Anda akan muncul di sini.',
                    ),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _load,
            child: ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final item = items[index];
                final isRead = item['is_read'] == true;
                final time = formatDate(item['created_at'], withTime: true);
                final articleTitle = str(item['article_title']);
                final replyText = str(item['reply_text']);

                return Card(
                  color: isRead
                      ? null
                      : scheme.primaryContainer.withValues(alpha: 0.25),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    leading: CircleAvatar(
                      backgroundColor: isRead
                          ? scheme.surfaceContainerHighest
                          : scheme.primary,
                      foregroundColor: isRead
                          ? scheme.onSurfaceVariant
                          : scheme.onPrimary,
                      child: Icon(
                        isRead
                            ? Icons.chat_bubble_outline
                            : Icons.mark_chat_unread_outlined,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      str(item['message']),
                      style: TextStyle(
                        fontWeight: isRead ? FontWeight.w500 : FontWeight.w700,
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (replyText.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            '"$replyText"',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                        if (articleTitle.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            articleTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: scheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        if (time.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            time,
                            style: TextStyle(
                              fontSize: 11,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                    trailing: isRead
                        ? null
                        : Icon(Icons.circle, size: 10, color: scheme.primary),
                    onTap: () => _openItem(item),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
