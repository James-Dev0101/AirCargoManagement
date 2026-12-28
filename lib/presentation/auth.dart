import 'package:flutter/services.dart';
import '../application/workspace.dart';

import 'common.dart';

enum _Mode { login, register, forgot, recovery }

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key, this.onDemo, this.recovery = false});
  final VoidCallback? onDemo;
  final bool recovery;
  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final form = GlobalKey<FormState>();
  final email = TextEditingController(),
      password = TextEditingController(),
      name = TextEditingController();
  late _Mode mode = widget.recovery ? _Mode.recovery : _Mode.login;
  bool hidden = true, busy = false;
  String? error, notice;
  bool get login => mode == _Mode.login;
  bool get register => mode == _Mode.register;
  @override
  void dispose() {
    email.dispose();
    password.dispose();
    name.dispose();
    super.dispose();
  }

  void change(_Mode next, {String? message}) {
    final address = email.text;
    form.currentState?.reset();
    email.text = address;
    setState(() {
      password.clear();
      hidden = true;
      error = null;
      notice = message;
      mode = next;
    });
  }

  Future<void> submit() async {
    if (busy || !form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final auth = ref.read(authProvider);
    setState(() {
      busy = true;
      error = null;
      notice = null;
    });
    try {
      switch (mode) {
        case _Mode.login:
          await auth.signIn(email.text.trim(), password.text);
        case _Mode.register:
          final active = await auth.register(
            email.text.trim(),
            password.text,
            name.text.trim(),
          );
          if (!active && mounted) {
            change(
              _Mode.login,
              message:
                  'Check your inbox for a confirmation link, then sign in.',
            );
          }
        case _Mode.forgot:
          await auth.sendReset(email.text.trim());
          if (mounted) {
            change(
              _Mode.login,
              message:
                  'If your account exists, a reset link is on its way. Open it on this device.',
            );
          }
        case _Mode.recovery:
          await auth.setPassword(password.text);
      }
      TextInput.finishAutofillContext();
    } catch (e) {
      if (mounted) setState(() => error = ref.read(errorMessageProvider)(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget link(String text, VoidCallback callback) => TextButton(
    style: TextButton.styleFrom(
      minimumSize: const Size(0, 24),
      padding: const EdgeInsets.symmetric(horizontal: 2),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
    onPressed: busy ? null : callback,
    child: Text(text),
  );
  @override
  Widget build(BuildContext context) {
    final (title, subtitle, action) = switch (mode) {
      _Mode.login => (
        'Welcome back',
        'Sign in to your AirCargo account.',
        'Sign in',
      ),
      _Mode.register => (
        'Create account',
        'Get started with your AirCargo workspace.',
        'Create account',
      ),
      _Mode.forgot => (
        'Forgot password?',
        'Enter your email to get a password reset link.',
        'Send reset link',
      ),
      _Mode.recovery => (
        'Set a new password',
        'Choose a new password for your account.',
        'Update password',
      ),
    };
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final fields = AutofillGroup(
      child: Form(
        key: form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: wide ? 37 : 30,
                fontWeight: bold,
                letterSpacing: -1.35,
                height: 1.18,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              subtitle,
              style: TextStyle(fontSize: wide ? 16 : 15, color: muted),
            ),
            SizedBox(height: wide ? 34 : 24),
            if (notice != null || error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    error ?? notice!,
                    style: TextStyle(
                      color: error != null
                          ? Colors.red.shade800
                          : const Color(0xff077757),
                    ),
                  ),
                ),
              ),
            if (register) ...[
              FieldLabel(
                'Full name',
                TextFormField(
                  controller: name,
                  autofillHints: const [AutofillHints.name],
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: decoration('Your full name', LucideIcons.user),
                  validator: (v) =>
                      v!.trim().isEmpty ? 'Enter your name' : null,
                ),
              ),
              const SizedBox(height: 20),
            ],
            if (!widget.recovery)
              FieldLabel(
                'Email address',
                TextFormField(
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  autocorrect: false,
                  textInputAction: mode == _Mode.forgot
                      ? TextInputAction.done
                      : TextInputAction.next,
                  onFieldSubmitted: mode == _Mode.forgot
                      ? (_) => submit()
                      : null,
                  decoration: decoration('you@company.com', LucideIcons.mail),
                  validator: (v) =>
                      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v!.trim())
                      ? null
                      : 'Enter a valid email address',
                ),
              ),
            if (mode != _Mode.forgot) ...[
              if (!widget.recovery) const SizedBox(height: 20),
              FieldLabel(
                'Password',
                TextFormField(
                  controller: password,
                  obscureText: hidden,
                  autocorrect: false,
                  enableSuggestions: false,
                  onFieldSubmitted: (_) => submit(),
                  autofillHints: [
                    login ? AutofillHints.password : AutofillHints.newPassword,
                  ],
                  decoration:
                      decoration(
                        login ? 'Enter your password' : 'At least 8 characters',
                        LucideIcons.lockKeyhole,
                      ).copyWith(
                        suffixIcon: IconButton(
                          tooltip: hidden ? 'Show password' : 'Hide password',
                          onPressed: () => setState(() => hidden = !hidden),
                          icon: Icon(
                            hidden ? LucideIcons.eye : LucideIcons.eyeOff,
                            size: 20,
                          ),
                        ),
                      ),
                  validator: (v) => v!.isEmpty
                      ? 'Enter your password'
                      : !login && v.length < 8
                      ? 'Use at least 8 characters'
                      : null,
                ),
                trailing: login
                    ? link('Forgot password?', () => change(_Mode.forgot))
                    : null,
              ),
            ],
            const SizedBox(height: 26),
            FilledButton(
              onPressed: busy ? null : submit,
              child: busy
                  ? const Busy()
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(action),
                        const SizedBox(width: 10),
                        const Icon(LucideIcons.arrowRight, size: 19),
                      ],
                    ),
            ),
            const SizedBox(height: 22),
            if (login || register)
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 4,
                children: [
                  Text(
                    login
                        ? 'Don’t have an account?'
                        : 'Already have an account?',
                    style: const TextStyle(color: muted, fontSize: 14),
                  ),
                  link(
                    login ? 'Create account' : 'Sign in',
                    () => change(login ? _Mode.register : _Mode.login),
                  ),
                ],
              )
            else if (widget.recovery)
              link('Sign out', () async {
                try {
                  await ref.read(authProvider).signOut();
                } catch (e) {
                  if (mounted) {
                    setState(() => error = ref.read(errorMessageProvider)(e));
                  }
                }
              })
            else
              link('Back to sign in', () => change(_Mode.login)),
            if (login) ...[
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Row(
                  children: [
                    Expanded(child: Divider()),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 17),
                      child: Text(
                        'or',
                        style: TextStyle(color: muted, fontSize: 13),
                      ),
                    ),
                    Expanded(child: Divider()),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: busy ? null : widget.onDemo,
                icon: const Icon(LucideIcons.layoutDashboard, size: 18),
                label: const Text('Explore demo'),
              ),
            ],
          ],
        ),
      ),
    );
    final formArea = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 490),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: wide ? 36 : 24,
            vertical: wide ? 40 : 30,
          ),
          child: fields,
        ),
      ),
    );
    return Scaffold(
      body: wide
          ? Row(
              children: [
                const Expanded(child: _Sky()),
                Expanded(
                  child: Center(child: SingleChildScrollView(child: formArea)),
                ),
              ],
            )
          : SingleChildScrollView(
              child: Column(
                children: [
                  SizedBox(
                    height: (MediaQuery.sizeOf(context).height * .29).clamp(
                      176,
                      295,
                    ),
                    child: const _Sky(compact: true),
                  ),
                  SafeArea(top: false, child: formArea),
                ],
              ),
            ),
    );
  }

  InputDecoration decoration(String hint, IconData icon) => InputDecoration(
    hintText: hint,
    prefixIcon: Padding(
      padding: const EdgeInsets.only(left: 17, right: 12),
      child: Icon(icon, size: 19),
    ),
  );
}

class _Sky extends StatelessWidget {
  const _Sky({this.compact = false});
  final bool compact;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final gap = compact ? 24.0 : box.maxWidth * .085;
      final showText = !compact && box.maxHeight > 460;
      return Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/freighter.png',
            fit: BoxFit.cover,
            alignment: compact ? const Alignment(0, -.15) : Alignment.center,
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: compact
                    ? const [
                        Color(0x8006224a),
                        Colors.transparent,
                        Colors.transparent,
                      ]
                    : const [
                        Color(0x2202204c),
                        Colors.transparent,
                        Color(0xdd001637),
                      ],
                stops: const [0, .53, 1],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                gap,
                compact ? 16 : gap * .8,
                gap,
                gap,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Brand(light: true, size: compact ? 22 : 29),
                  if (showText) ...[
                    const Spacer(),
                    const Flight(width: 142),
                    const SizedBox(height: 16),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Every shipment.\nOne workspace.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: (box.maxHeight * .063).clamp(35, 68),
                          fontWeight: bold,
                          letterSpacing: -1.9,
                          height: 1.1,
                        ),
                      ),
                    ),
                    if (box.maxHeight >= 690) ...[
                      const SizedBox(height: 17),
                      const Text(
                        'Manage your air cargo from booking to delivery.',
                        style: TextStyle(
                          color: Color(0xffd4e3f9),
                          fontSize: 16,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ],
      );
    },
  );
}
