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
  final _user = TextEditingController();
  final _pass = TextEditingController();
  bool _login = true;

  void _go() => Navigator.pushReplacement(
      context, MaterialPageRoute(builder: (_) => const MainShell()));

  void _submit() {
    if (!_form.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final u = _user.text.trim(), p = _pass.text;
    final err = _login ? auth.login(u, p) : auth.register(u, p);
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    if (!_login) {
      context.read<TaskProvider>().transfer('guest', u);
      context.read<PomodoroProvider>().transfer('guest', u);
    }
    _go();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _form,
                child: Column(children: [
                  const Icon(Icons.spa, size: 56, color: AppColors.primary),
                  const Text('Nexora', style: heading),
                  const SizedBox(height: 24),
                  TextFormField(
                      controller: _user,
                      decoration: const InputDecoration(labelText: 'Username'),
                      validator: requiredField),
                  const SizedBox(height: 12),
                  TextFormField(
                      controller: _pass,
                      obscureText: true,
                      decoration: const InputDecoration(labelText: 'Password'),
                      validator: passwordField),
                  const SizedBox(height: 20),
                  SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                          onPressed: _submit,
                          child: Text(_login ? 'Log in' : 'Register'))),
                  TextButton(
                      onPressed: () => setState(() => _login = !_login),
                      child: Text(_login ? 'New here? Register' : 'Have an account? Log in')),
                  OutlinedButton(
                      onPressed: () {
                        context.read<AuthProvider>().logout();
                        _go();
                      },
                      child: const Text('Continue as Guest')),
                ]),
              ),
            ),
          ),
        ),
      );
}
