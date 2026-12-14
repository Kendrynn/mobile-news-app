import 'package:flutter/material.dart';

class NameDialog extends StatefulWidget {
  final String initial;
  final String title;

  const NameDialog({super.key, required this.initial, required this.title});

  @override
  State<NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<NameDialog> {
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
      title: Text(widget.title),
      content: Form(
        key: form,
        child: TextFormField(
          controller: ctrl,
          maxLength: 60,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Nama'),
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
