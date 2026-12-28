// 2026-12-28: change your password. Needs the current one; there is no reset, because nothing leaves the phone.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/messenger.dart';
import '../../core/utils/validators.dart';
import '../../providers/auth_provider.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});
  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _old = TextEditingController();
  final _new = TextEditingController();
  final _again = TextEditingController();
  bool _show = false;
  bool _busy = false; // stops a second tap while the password is being scrambled
  String? _error;

  @override
  void dispose() {
    _old.dispose();
    _new.dispose();
    _again.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await context.read<AuthProvider>().changePassword(_old.text, _new.text);
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _busy = false;
        _error = error;
      });
      return;
    }
    messengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Password changed')));
    Navigator.pop(context);
  }

  Widget _field(TextEditingController c, String label, String? Function(String?) check) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          controller: c,
          obscureText: !_show,
          enableSuggestions: false,
          autocorrect: false,
          validator: check,
          decoration: InputDecoration(labelText: label),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Change password')),
        body: SafeArea(
          child: Form(
            key: _form,
            child: ListView(padding: const EdgeInsets.all(20), children: [
              _field(_old, 'Current password',
                  (v) => (v ?? '').isEmpty ? 'Enter your current password' : null),
              _field(_new, 'New password', passwordField),
              _field(_again, 'New password again',
                  (v) => v != _new.text ? 'The two new passwords do not match' : null),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => setState(() => _show = !_show),
                  icon: Icon(_show ? Icons.visibility_off_rounded : Icons.visibility_rounded),
                  label: Text(_show ? 'Hide passwords' : 'Show passwords'),
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(_error!, style: TextStyle(color: AppColors.danger)),
                ),
              const SizedBox(height: 8),
              FilledButton(
                  onPressed: _busy ? null : _save,
                  child: Text(_busy ? 'Saving…' : 'Change password')),
              const SizedBox(height: 16),
              Text('Keep it somewhere safe. A forgotten password cannot be recovered.',
                  style: TextStyle(color: AppColors.muted, fontSize: 12)),
            ]),
          ),
        ),
      );
}