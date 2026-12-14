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

  Future<void> editName() async {
    final value = await showDialog<String>(
      context: context,
      builder: (_) => _EditNameDialog(initial: str(api.user?['name'])),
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

  Future<void> changePassword() async {
    final result = await showDialog<({String current, String next})>(
      context: context,
      builder: (_) => const _ChangePasswordDialog(),
    );

    if (result == null || !mounted) return;
    setState(() => busy = true);
    try {
      await api.changePassword(result.current, result.next);
      if (mounted) {
        notice(context, 'Password berhasil diperbarui');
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
          onPressed: busy ? null : editName,
          icon: const Icon(Icons.edit),
          label: const Text('Edit nama'),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: busy ? null : changePassword,
          icon: const Icon(Icons.lock_reset_outlined),
          label: const Text('Ganti password'),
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

class _EditNameDialog extends StatefulWidget {
  final String initial;

  const _EditNameDialog({required this.initial});

  @override
  State<_EditNameDialog> createState() => _EditNameDialogState();
}

class _EditNameDialogState extends State<_EditNameDialog> {
  final form = GlobalKey<FormState>();
  late final ctrl = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit nama'),
      content: Form(
        key: form,
        child: TextFormField(
          controller: ctrl,
          maxLength: 100,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Nama lengkap'),
          validator: (value) {
            final text = (value ?? '').trim();
            if (text.length < 2) return 'Nama minimal 2 karakter';
            return null;
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            if (form.currentState!.validate()) {
              Navigator.pop(context, ctrl.text.trim());
            }
          },
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

class _ChangePasswordDialog extends StatefulWidget {
  const _ChangePasswordDialog();

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final form = GlobalKey<FormState>();
  final currentCtrl = TextEditingController();
  final nextCtrl = TextEditingController();
  final confirmCtrl = TextEditingController();
  bool hidden = true;

  @override
  void dispose() {
    currentCtrl.dispose();
    nextCtrl.dispose();
    confirmCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ganti password'),
      content: SingleChildScrollView(
        child: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: currentCtrl,
                obscureText: hidden,
                decoration: const InputDecoration(labelText: 'Password lama'),
                validator: (v) =>
                    (v ?? '').isEmpty ? 'Masukkan password lama' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: nextCtrl,
                obscureText: hidden,
                decoration: const InputDecoration(labelText: 'Password baru'),
                validator: (v) {
                  final text = v ?? '';
                  if (text.length < 8) return 'Minimal 8 karakter';
                  if (text.length > 72) return 'Maksimal 72 karakter';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: confirmCtrl,
                obscureText: hidden,
                decoration: InputDecoration(
                  labelText: 'Konfirmasi password baru',
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => hidden = !hidden),
                    icon: Icon(
                      hidden
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
                validator: (v) =>
                    v != nextCtrl.text ? 'Konfirmasi password tidak cocok' : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            if (form.currentState!.validate()) {
              Navigator.pop(
                context,
                (current: currentCtrl.text, next: nextCtrl.text),
              );
            }
          },
          child: const Text('Perbarui'),
        ),
      ],
    );
  }
}
