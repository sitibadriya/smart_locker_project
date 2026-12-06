import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../screens/web/login/web_login_screen.dart';
import 'web_layout.dart';
import '../widgets/common/sl_background.dart';
import '../widgets/common/sl_notification_gate.dart';
import '../widgets/common/sl_notification_host.dart';

class WebAuthGate extends StatelessWidget {
  const WebAuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: AuthService.authStateChanges(),
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const _AuthLoading();
        }

        final user = authSnapshot.data;
        if (user == null) return const WebLoginScreen();

        return FutureBuilder<AppUserProfile>(
          key: ValueKey(user.uid),
          future: AuthService.loadProfile(user),
          builder: (context, profileSnapshot) {
            if (profileSnapshot.connectionState == ConnectionState.waiting) {
              return const _AuthLoading();
            }

            if (profileSnapshot.hasError || !profileSnapshot.hasData) {
              final error = profileSnapshot.error?.toString() ??
                  'Profil pengguna tidak dapat dibaca.';
              return _AccessDenied(message: error);
            }

            // Izin notifikasi ditanyakan SEBELUM aplikasi dibuka; banner
            // notifikasi baru tampil selama aplikasi terbuka.
            return SLNotificationGate(
              child: SLNotificationHost(
                child: WebLayout(profile: profileSnapshot.data!),
              ),
            );
          },
        );
      },
    );
  }
}

class _AuthLoading extends StatelessWidget {
  const _AuthLoading();

  @override
  Widget build(BuildContext context) => const SLBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: Center(child: CircularProgressIndicator()),
        ),
      );
}

class _AccessDenied extends StatelessWidget {
  final String message;
  const _AccessDenied({required this.message});

  @override
  Widget build(BuildContext context) {
    return SLBackground(
      child: Scaffold(
      backgroundColor: Colors.transparent,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Card(
            margin: const EdgeInsets.all(24),
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.gpp_bad_outlined,
                      color: Colors.red, size: 52),
                  const SizedBox(height: 16),
                  const Text(
                    'Akses ditolak',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  Text(message, textAlign: TextAlign.center),
                  const SizedBox(height: 22),
                  ElevatedButton.icon(
                    onPressed: AuthService.signOut,
                    icon: const Icon(Icons.logout),
                    label: const Text('Keluar'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }
}
