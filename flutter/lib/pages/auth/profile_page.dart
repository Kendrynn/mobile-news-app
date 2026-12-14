import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../utils/dialogs.dart';

class ProfilePage extends StatefulWidget {
  final VoidCallback changed;

  const ProfilePage({super.key, required this.changed});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool busy = false;

  Future<void> logout() async {
    setState(() => busy = true);
    try {
      await api.logout();
    } catch (e) {
      if (mounted) {
        notice(context, e);
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
        widget.changed();
      }
    }
  }

  Future<void> edit() async {
    final ctrl = TextEditingController(text: str(api.user?['name']));
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit nama'),
        content: TextField(controller: ctrl),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, ctrl.text),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (value == null || !mounted) return;
    setState(() => busy = true);
    try {
      final res = await api.request('PUT', 'profile', body: {'name': value});
      api.user = Map<String, dynamic>.from(res['data'] as Map);
      if (mounted) {
        notice(context, 'Profil diperbarui');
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
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 38,
                  child: Icon(Icons.person, size: 38),
                ),
                const SizedBox(height: 16),
                Text(
                  str(api.user?['name']),
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(str(api.user?['email'])),
                const SizedBox(height: 10),
                Chip(
                  side: BorderSide.none,
                  label: Text(api.role.toUpperCase()),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: busy ? null : edit,
          icon: const Icon(Icons.edit),
          label: const Text('Edit nama'),
        ),
        const SizedBox(height: 10),
        FilledButton.tonalIcon(
          onPressed: busy ? null : logout,
          icon: const Icon(Icons.logout),
          label: const Text('Keluar'),
        ),
      ],
    );
  }
}
