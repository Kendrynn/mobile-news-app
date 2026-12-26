import 'dart:async';
import 'package:flutter/material.dart';

import 'core/api_client.dart';
import 'pages/admin/dashboard_page.dart';
import 'pages/admin/manage_page.dart';
import 'pages/auth/auth_page.dart';
import 'pages/auth/profile_page.dart';
import 'pages/member/interactive_detail_page.dart';
import 'pages/member/notifications_page.dart';
import 'pages/reader/reader_page.dart';
import 'theme/app_theme.dart';

void main() => runApp(const NewsHub());

class NewsHub extends StatelessWidget {
  const NewsHub({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeModeNotifier,
      builder: (context, mode, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'NewsHub',
        theme: newsTheme,
        darkTheme: newsDarkTheme,
        themeMode: mode,
        home: const Hub(),
      ),
    );
  }
}

class Hub extends StatefulWidget {
  const Hub({super.key});

  @override
  State<Hub> createState() => _HubState();
}

class _HubState extends State<Hub> {
  int tab = 0;
  int unreadNotifications = 0;
  bool _hasLoadedNotifications = false;
  Timer? _notifTimer;

  @override
  void initState() {
    super.initState();
    _initSession();
  }

  @override
  void dispose() {
    _notifTimer?.cancel();
    super.dispose();
  }

  Future<void> _initSession() async {
    await loadThemeMode();
    final restored = await api.restoreSession();
    if (restored && mounted) {
      setState(() => tab = 0);
    }
    _syncNotificationPolling();
  }

  void _syncNotificationPolling() {
    _notifTimer?.cancel();
    if (api.user == null) {
      _hasLoadedNotifications = false;
      if (mounted && unreadNotifications != 0) {
        setState(() => unreadNotifications = 0);
      }
      return;
    }

    _loadUnreadNotifications();
    _notifTimer = Timer.periodic(
      const Duration(seconds: 20),
      (_) => _loadUnreadNotifications(),
    );
  }

  Future<void> _loadUnreadNotifications() async {
    if (api.user == null) return;
    try {
      final res = await api.request('GET', 'notifications');
      final nextUnread = number(res['unread_count']);
      if (!mounted) return;
      final hasNew = _hasLoadedNotifications && nextUnread > unreadNotifications;
      _hasLoadedNotifications = true;
      setState(() => unreadNotifications = nextUnread);
      if (hasNew) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Ada balasan baru pada komentar Anda'),
            action: SnackBarAction(
              label: 'Lihat',
              onPressed: _openNotifications,
            ),
          ),
        );
      }
    } catch (_) {
      // Abaikan gangguan jaringan saat sinkronisasi notifikasi di latar belakang.
    }
  }

  Future<void> _openNotifications() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NotificationsPage(openArticle: openArticle),
      ),
    );
    _loadUnreadNotifications();
  }

  void changed() {
    if (mounted) {
      setState(() => tab = 0);
    }
    _syncNotificationPolling();
  }

  Future<bool> login() async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const AuthPage()),
    );
    if (ok == true) {
      changed();
      return true;
    }
    return false;
  }

  Future<void> openArticle(BuildContext context, int id) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => InteractiveDetail(id, login: login)),
    );
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[];
    final destinations = <NavigationDestination>[];

    void addTab(Widget page, IconData icon, String label) {
      pages.add(page);
      destinations.add(NavigationDestination(icon: Icon(icon), label: label));
    }

    if (api.admin) {
      addTab(const Dashboard(), Icons.dashboard_outlined, 'Dashboard');
      addTab(const ManagePage('articles'), Icons.newspaper, 'Berita');
      addTab(
        const ManagePage('categories'),
        Icons.category_outlined,
        'Kategori',
      );
      addTab(
        const ManagePage('moderation'),
        Icons.chat_bubble_outline,
        'Komentar',
      );
      addTab(ProfilePage(changed: changed), Icons.person_outline, 'Profil');
    } else {
      addTab(
        ReaderPage(openArticle: openArticle),
        Icons.home_outlined,
        'Beranda',
      );
      addTab(
        ReaderPage(openArticle: openArticle, explore: true),
        Icons.local_fire_department_outlined,
        'Eksplorasi',
      );
      if (api.member) {
        addTab(
          ReaderPage(openArticle: openArticle, saved: true),
          Icons.bookmark_border,
          'Tersimpan',
        );
      }
      if (api.user != null) {
        addTab(ProfilePage(changed: changed), Icons.person_outline, 'Profil');
      } else {
        addTab(
          Center(
            child: FilledButton.icon(
              onPressed: login,
              icon: const Icon(Icons.login),
              label: const Text('Login / Register'),
            ),
          ),
          Icons.login,
          'Masuk',
        );
      }
    }

    final selected = tab < pages.length ? tab : 0;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final userName = str(api.user?['name']).trim();

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: api.user != null ? 68 : null,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'NewsHub.',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 28,
                letterSpacing: -1,
                height: 1.1,
              ),
            ),
            if (api.user != null) ...[
              const SizedBox(height: 2),
              Text.rich(
                TextSpan(
                  text: userName.isEmpty ? 'Selamat datang' : 'Selamat datang, ',
                  children: [
                    if (userName.isNotEmpty)
                      TextSpan(
                        text: userName,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
        actions: [
          if (api.user != null)
            IconButton(
              tooltip: 'Notifikasi',
              onPressed: _openNotifications,
              icon: Badge.count(
                count: unreadNotifications,
                isLabelVisible: unreadNotifications > 0,
                child: const Icon(Icons.notifications_outlined),
              ),
            ),
          if (api.admin)
            IconButton(
              tooltip: 'Kelola member',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => Scaffold(
                    appBar: AppBar(title: const Text('Member')),
                    body: const ManagePage('members'),
                  ),
                ),
              ),
              icon: const Icon(Icons.people_outline),
            ),
          IconButton(
            tooltip: isDark ? 'Mode terang' : 'Mode gelap',
            onPressed: toggleThemeMode,
            icon: Icon(
              isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: KeyedSubtree(
        key: ValueKey('${api.role}-$selected'),
        child: pages[selected],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selected,
        onDestinationSelected: (index) => setState(() => tab = index),
        destinations: destinations,
      ),
    );
  }
}
