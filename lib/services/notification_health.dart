import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'notification_service.dart';

/// Pemeriksaan BACA-SAJA: apakah perangkat ini siap menerima notifikasi.
/// Tidak menulis apa pun dan tidak mengubah NotificationService.
enum NotifPermission { granted, denied, notAsked }

class NotifHealth {
  final NotifPermission permission;

  /// null = tidak diperiksa (izin belum diberikan) atau gagal diperiksa.
  final bool? deviceRegistered;
  final String? error;

  const NotifHealth(this.permission, {this.deviceRegistered, this.error});

  bool get ok =>
      permission == NotifPermission.granted && deviceRegistered == true;
}

class NotificationHealth {
  NotificationHealth._();

  static NotifPermission _map(AuthorizationStatus s) {
    switch (s) {
      case AuthorizationStatus.authorized:
      case AuthorizationStatus.provisional:
        return NotifPermission.granted;
      case AuthorizationStatus.denied:
        return NotifPermission.denied;
      case AuthorizationStatus.notDetermined:
        return NotifPermission.notAsked;
    }
  }

  static Future<NotifPermission> permission() async {
    final s = await NotificationService.getPermissionStatus();
    return _map(s.authorizationStatus);
  }

  /// Izin + apakah token perangkat ini sudah tercatat (enabled) di server.
  static Future<NotifHealth> check({String? vapidKey}) async {
    NotifPermission perm;
    try {
      perm = await permission();
    } catch (e) {
      return NotifHealth(NotifPermission.notAsked, error: '$e');
    }
    if (perm != NotifPermission.granted) return NotifHealth(perm);

    try {
      final token = kIsWeb
          ? await FirebaseMessaging.instance.getToken(vapidKey: vapidKey)
          : await FirebaseMessaging.instance.getToken();
      if (token == null || token.isEmpty) {
        return NotifHealth(perm,
            deviceRegistered: false, error: 'Token perangkat belum diperoleh.');
      }
      final doc = await FirebaseFirestore.instance
          .collection(NotificationService.deviceCollection)
          .doc(token)
          .get();
      final registered = doc.exists && doc.data()?['enabled'] == true;
      return NotifHealth(perm, deviceRegistered: registered);
    } catch (e) {
      return NotifHealth(perm, error: '$e');
    }
  }
}
