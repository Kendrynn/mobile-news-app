import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../theme/app_theme.dart';
import '../../widgets/load_error.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  late Future<Json> future;

  @override
  void initState() {
    super.initState();
    reload();
  }

  void reload() {
    future = api.request('GET', 'stats');
  }

  Future<void> refresh() async {
    setState(reload);
    try {
      await future;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Json>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return LoadError(snapshot.error!, () => setState(reload));
        }

        final data = snapshot.data!['data'] as Map;
        const keys = ['articles', 'categories', 'members', 'comments', 'reactions'];
        const labels = ['Berita', 'Kategori', 'Member', 'Komentar', 'Reaksi'];
        const icons = [
          Icons.newspaper,
          Icons.category,
          Icons.people,
          Icons.chat_bubble_outline,
          Icons.thumb_up_alt_outlined,
        ];

        return RefreshIndicator(
          onRefresh: refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(18),
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: ink,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'REDAKSI / CONTROL CENTER',
                    style: TextStyle(color: Colors.white70, letterSpacing: 1.2),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Halo, ${api.user?['name']}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Text(
                    'Kelola konten dan komunitas NewsHub.',
                    style: TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Ringkasan portal',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  onPressed: () => setState(reload),
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.2,
              children: List.generate(
                keys.length,
                (index) => Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(icons[index], color: blue),
                        Text(
                          '${data[keys[index]]}',
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(labels[index]),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
      },
    );
  }
}
