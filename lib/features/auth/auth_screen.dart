import 'package:flutter/material.dart';

import '../../core/validators.dart';
import '../../services/analytics_service.dart';
import '../../services/auth_service.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.auth});

  final AuthService auth;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailKey = GlobalKey<FormFieldState<String>>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _registering = false;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _run(
    Future<void> Function() action, {
    String? success,
    String? loginMethod,
  }) async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    var message = success;
    try {
      await action();
      if (loginMethod != null) AnalyticsService.login(loginMethod);
    } catch (error) {
      message = AuthService.errorMessage(error);
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (message != null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final email = _email.text.trim();
    final password = _password.text;
    _run(
      () => _registering
          ? widget.auth.register(email, password)
          : widget.auth.signIn(email, password),
      loginMethod: 'password',
    );
  }

  void _resetPassword() {
    if (!_emailKey.currentState!.validate()) return;
    final email = _email.text.trim();
    _run(
      () => widget.auth.resetPassword(email),
      success: 'If an account exists for that email, a reset link was sent.',
    );
  }

  void _toggleMode() {
    // reset() clears validation errors but also empties every field.
    final email = _email.text;
    _formKey.currentState!.reset();
    _email.text = email;
    _password.clear();
    _confirmation.clear();
    setState(() => _registering = !_registering);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Vibzcheck',
                    style: theme.textTheme.headlineLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _registering ? 'Create your account' : 'Sign in',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    key: _emailKey,
                    controller: _email,
                    enabled: !_busy,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    decoration: const InputDecoration(labelText: 'Email'),
                    validator: Validators.email,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _password,
                    enabled: !_busy,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Password'),
                    validator: _registering
                        ? Validators.newPassword
                        : Validators.password,
                  ),
                  if (_registering) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _confirmation,
                      enabled: !_busy,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Confirm password',
                      ),
                      validator: (value) => value == _password.text
                          ? null
                          : 'Passwords do not match.',
                    ),
                  ] else
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _busy ? null : _resetPassword,
                        child: const Text('Forgot password?'),
                      ),
                    ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _busy ? null : _submit,
                    child: Text(_registering ? 'Create account' : 'Sign in'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: _busy
                        ? null
                        : () => _run(
                            widget.auth.signInWithGoogle,
                            loginMethod: 'google',
                          ),
                    child: const Text('Continue with Google'),
                  ),
                  TextButton(
                    onPressed: _busy ? null : _toggleMode,
                    child: Text(
                      _registering
                          ? 'I already have an account'
                          : 'Create an account',
                    ),
                  ),
                  if (_busy) const LinearProgressIndicator(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
