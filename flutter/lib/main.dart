import 'package:flutter/material.dart';
import 'core/api_client.dart';
import 'pages/admin/dashboard_page.dart';
import 'pages/admin/manage_page.dart';
import 'pages/auth/auth_page.dart';
import 'pages/auth/profile_page.dart';
import 'pages/member/interactive_detail_page.dart';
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

  @override
  void initState() {
    super.initState();
    _initSession();
  }

  Future<void> _initSession() async {
    await loadThemeMode();
    final restored = await api.restoreSession();
    if (restored && mounted) {
      setState(() => tab = 0);
    }
  }

  void changed() {
    if (mounted) {
      setState(() => tab = 0);
    }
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

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'NewsHub.',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 28,
            letterSpacing: -1,
          ),
        ),
        actions: [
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
