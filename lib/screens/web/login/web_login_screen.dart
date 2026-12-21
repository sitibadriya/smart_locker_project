import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' hide LockState;

import '../../../core/theme/sl_palette.dart';
import '../../../services/auth_service.dart';
import '../../../widgets/common/locker_art.dart';
import '../../../widgets/common/sl_background.dart';
import '../../../widgets/common/sl_kit.dart';

class WebLoginScreen extends StatefulWidget {
  const WebLoginScreen({super.key});

  @override
  State<WebLoginScreen> createState() => _WebLoginScreenState();
}

class _WebLoginScreenState extends State<WebLoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  bool _hidePassword = true;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    final password = _password.text;
    if (email.isEmpty || password.isEmpty) {
      setState(() => _error = 'Email dan kata sandi wajib diisi.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await AuthService.signIn(email, password);
      // AuthGate akan memeriksa profil Firestore berdasarkan UID.
    } on FirebaseAuthException catch (e) {
      final message = switch (e.code) {
        'invalid-email' => 'Format email tidak valid.',
        'user-not-found' || 'wrong-password' || 'invalid-credential' =>
          'Email atau kata sandi salah.',
        'user-disabled' => 'Akun ini dinonaktifkan.',
        'too-many-requests' => 'Terlalu banyak percobaan. Coba lagi nanti.',
        'network-request-failed' => 'Koneksi internet bermasalah.',
        _ => 'Login gagal. (${e.code})',
      };
      if (mounted) setState(() => _error = message);
    } catch (e) {
      if (mounted) setState(() => _error = 'Login gagal: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _brand(SLPalette p) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const LockerArt(height: 230),
        const SizedBox(height: 18),
        Text('Smart Locker', style: p.h1.copyWith(fontSize: 34)),
        const SizedBox(height: 6),
        Text('Kelola dan pantau locker dengan mudah', style: p.label),
      ],
    );
  }

  Widget _form(SLPalette p) {
    return SLGlass(
      radius: 28,
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Masuk', style: p.h1),
          const SizedBox(height: 20),
          TextField(
            controller: _email,
            enabled: !_loading,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.username],
            style: p.body,
            cursorColor: p.accent,
            decoration: slInput(context, hint: 'Email', icon: Icons.mail_outline_rounded),
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _password,
            enabled: !_loading,
            obscureText: _hidePassword,
            autofillHints: const [AutofillHints.password],
            style: p.body,
            cursorColor: p.accent,
            decoration: slInput(
              context,
              hint: 'Kata sandi',
              icon: Icons.lock_outline_rounded,
              suffix: IconButton(
                onPressed: () => setState(() => _hidePassword = !_hidePassword),
                icon: Icon(
                  _hidePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: p.textDim,
                ),
              ),
            ),
            onSubmitted: (_) => _submit(),
          ),
          if (_error != null) ...[
            const SizedBox(height: 14),
            Text(_error!,
                style: p.caption.copyWith(
                    color: p.danger, fontWeight: FontWeight.w700)),
          ],
          const SizedBox(height: 22),
          SLPrimaryButton(label: 'Masuk', loading: _loading, onPressed: _submit),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    return SLBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: LayoutBuilder(builder: (context, c) {
          final wide = c.maxWidth >= 860;
          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: wide
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        _brand(p),
                        const SizedBox(width: 96),
                        SizedBox(width: 420, child: _form(p)),
                      ],
                    )
                  : ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _brand(p),
                          const SizedBox(height: 28),
                          _form(p),
                        ],
                      ),
                    ),
            ),
          );
        }),
      ),
    );
  }
}
