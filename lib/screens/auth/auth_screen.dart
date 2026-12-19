import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/validators.dart';
import '../../providers/auth_provider.dart';
import '../../providers/pomodoro_provider.dart';
import '../../providers/task_provider.dart';
import '../shell/main_shell.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(); // 2026-12-10
  final _user = TextEditingController();
  final _pass = TextEditingController();
  final _confirm = TextEditingController(); // 2026-12-10
  bool _login = true;
  bool _busy = false; // 2026-12-10: true while hashing, blocks double taps

  // 2026-12-10: free the controllers when the screen closes
  @override
  void dispose() {
    _name.dispose();
    _user.dispose();
    _pass.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _go() => Navigator.pushReplacement(
      context, MaterialPageRoute(builder: (_) => const MainShell()));

  // 2026-12-10: async, because hashing takes a moment
  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    // read providers before the await
    final auth = context.read<AuthProvider>();
    final tasks = context.read<TaskProvider>();
    final pomo = context.read<PomodoroProvider>();
    final registering = !_login;
    setState(() => _busy = true);
    final err = registering
        ? await auth.register(_name.text, _user.text, _pass.text)
        : await auth.login(_user.text, _pass.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    if (registering) {
      // 2026-12-10: ownerKey is the cleaned (lowercase) username
      tasks.transfer('guest', auth.ownerKey);
      pomo.transfer('guest', auth.ownerKey);
    }
    _go();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              // 2026-12-14: keeps the form a comfortable width on wide screens (Chrome)
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Form(
                  key: _form,
                  child: Column(children: [
                    // 2026-12-14: the app icon's symbol replaces the plain leaf icon
                    Image.asset('assets/icon/nexora_symbol.png',
                        width: 96, height: 96, semanticLabel: 'Nexora logo'),
                    const SizedBox(height: 8),
                    const Text('Nexora', style: heading),
                    const SizedBox(height: 4),
                    const Text('Focus, tasks and progress in one calm place.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.muted)),
                    const SizedBox(height: 28),
                    // 2026-12-10: full name, only when registering
                    if (!_login) ...[
                      TextFormField(
                          key: const ValueKey('name'),
                          controller: _name,
                          decoration: const InputDecoration(labelText: 'Full name'),
                          validator: requiredField),
                      const SizedBox(height: 12),
                    ],
                    TextFormField(
                        key: const ValueKey('user'),
                        controller: _user,
                        decoration: const InputDecoration(labelText: 'Username'),
                        validator: _login ? requiredField : usernameField), // 2026-12-10
                    const SizedBox(height: 12),
                    TextFormField(
                        key: const ValueKey('pass'),
                        controller: _pass,
                        obscureText: true,
                        decoration: const InputDecoration(labelText: 'Password'),
                        validator: _login ? requiredField : passwordField), // 2026-12-10
                    // 2026-12-10: confirm password, only when registering
                    if (!_login) ...[
                      const SizedBox(height: 12),
                      TextFormField(
                          key: const ValueKey('confirm'),
                          controller: _confirm,
                          obscureText: true,
                          decoration: const InputDecoration(labelText: 'Confirm password'),
                          validator: (v) => v == _pass.text ? null : 'Passwords do not match'),
                    ],
                    const SizedBox(height: 24),
                    SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                            onPressed: _busy ? null : _submit,
                            child: Text(_busy
                                ? 'Please wait...'
                                : (_login ? 'Log in' : 'Register')))),
                    const SizedBox(height: 4),
                    TextButton(
                        onPressed: _busy ? null : () => setState(() => _login = !_login),
                        child: Text(_login ? 'New here? Register' : 'Have an account? Log in')),
                    const SizedBox(height: 4),
                    SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                            onPressed: _busy
                                ? null
                                : () {
                                    context.read<AuthProvider>().logout();
                                    _go();
                                  },
                            child: const Text('Continue as Guest'))),
                  ]),
                ),
              ),
            ),
          ),
        ),
      );
}