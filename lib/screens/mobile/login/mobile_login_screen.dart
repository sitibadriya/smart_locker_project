import 'package:flutter/material.dart' hide LockState;

import '../../../core/theme/sl_palette.dart';
import '../../../widgets/common/sl_kit.dart';

enum MobileRole { admin, sarpras }

extension MobileRoleX on MobileRole {
  String get label =>
      this == MobileRole.admin ? 'Admin / Pembina Rayon' : 'Sarpras Kesantrian';
}

class MobileSession {
  final MobileRole role;
  final String name;
  final String? email;
  const MobileSession({required this.role, required this.name, this.email});
}

/// Alur: Pilih peran -> Masuk. Jika [onSignIn] diisi (dihubungkan ke
/// Firebase Auth lewat MobileAuthGate), kolom kata sandi muncul dan hasilnya
/// dipakai sebagai sesi. Role resmi tetap dibaca dari Firestore.
class MobileLoginScreen extends StatefulWidget {
  final void Function(MobileSession session) onSignedIn;
  final Future<MobileSession?> Function(
      MobileRole role, String email, String password)? onSignIn;

  const MobileLoginScreen({
    super.key,
    required this.onSignedIn,
    this.onSignIn,
  });

  @override
  State<MobileLoginScreen> createState() => _MobileLoginScreenState();
}

class _MobileLoginScreenState extends State<MobileLoginScreen> {
  MobileRole? _role;
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _loading = false;
  bool _hide = true;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final role = _role!;
    final name = _name.text.trim();
    final email = _email.text.trim();

    if (widget.onSignIn == null) {
      if (name.isEmpty) {
        setState(() => _error = 'Nama wajib diisi.');
        return;
      }
      widget.onSignedIn(MobileSession(
          role: role, name: name, email: email.isEmpty ? null : email));
      return;
    }

    if (email.isEmpty || _pass.text.isEmpty) {
      setState(() => _error = 'Email dan kata sandi wajib diisi.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final s = await widget.onSignIn!(role, email, _pass.text);
      if (!mounted) return;
      if (s == null) {
        setState(() {
          _loading = false;
          _error = 'Email atau kata sandi salah.';
        });
      } else {
        widget.onSignedIn(s);
      }
    } catch (e) {
      if (mounted) {
        final message = e.toString().replaceFirst('Exception: ', '').trim();
        setState(() {
          _loading = false;
          _error = message.isEmpty
              ? 'Gagal masuk. Periksa koneksi lalu coba lagi.'
              : message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(child: _role == null ? _chooser(context) : _form(context));
  }

  Widget _chooser(BuildContext context) {
    final p = context.sl;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 56, 20, 24),
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: p.surfaceSolid,
            border: Border.all(color: p.border),
            boxShadow: [
              BoxShadow(color: p.shadow, blurRadius: 20, offset: const Offset(0, 8)),
            ],
          ),
          child: Icon(Icons.lock_outline_rounded, color: p.accent, size: 30),
        ),
        const SizedBox(height: 22),
        Text('Smart Locker', style: p.h1.copyWith(fontSize: 32)),
        const SizedBox(height: 6),
        Text('Pilih peran untuk melanjutkan', style: p.label),
        const SizedBox(height: 28),
        _RoleCard(
          icon: Icons.shield_outlined,
          title: 'Admin / Pembina Rayon',
          desc: 'Semua fitur',
          onTap: () => setState(() => _role = MobileRole.admin),
        ),
        const SizedBox(height: 12),
        _RoleCard(
          icon: Icons.visibility_outlined,
          title: 'Sarpras Kesantrian',
          desc: 'Mode pantau',
          onTap: () => setState(() => _role = MobileRole.sarpras),
        ),
      ],
    );
  }

  Widget _form(BuildContext context) {
    final p = context.sl;
    final needPass = widget.onSignIn != null;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        SLHeader(
          title: 'Masuk',
          caption: _role!.label,
          onBack: () => setState(() {
            _role = null;
            _error = null;
          }),
        ),
        const SizedBox(height: 24),
        if (!needPass) ...[
          TextField(
            controller: _name,
            enabled: !_loading,
            textCapitalization: TextCapitalization.words,
            style: p.body,
            cursorColor: p.accent,
            decoration:
                slInput(context, hint: 'Nama', icon: Icons.person_outline_rounded),
          ),
          const SizedBox(height: 12),
        ],
        TextField(
          controller: _email,
          enabled: !_loading,
          keyboardType: TextInputType.emailAddress,
          style: p.body,
          cursorColor: p.accent,
          decoration: slInput(
            context,
            hint: needPass ? 'Email' : 'Email (opsional)',
            icon: Icons.mail_outline_rounded,
          ),
        ),
        if (needPass) ...[
          const SizedBox(height: 12),
          TextField(
            controller: _pass,
            enabled: !_loading,
            obscureText: _hide,
            style: p.body,
            cursorColor: p.accent,
            onSubmitted: (_) => _submit(),
            decoration: slInput(
              context,
              hint: 'Kata sandi',
              icon: Icons.lock_outline_rounded,
              suffix: IconButton(
                onPressed: () => setState(() => _hide = !_hide),
                icon: Icon(
                  _hide
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: p.textDim,
                ),
              ),
            ),
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: p.caption.copyWith(color: p.danger)),
        ],
        const SizedBox(height: 24),
        SLPrimaryButton(label: 'Masuk', loading: _loading, onPressed: _submit),
      ],
    );
  }
}

class _RoleCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String desc;
  final VoidCallback onTap;
  const _RoleCard({
    required this.icon,
    required this.title,
    required this.desc,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    return SLGlass(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          SLIconCircle(icon, size: 48),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: p.title),
                const SizedBox(height: 2),
                Text(desc, style: p.caption),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: p.textDim),
        ],
      ),
    );
  }
}
