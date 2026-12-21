import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide LockState;

import '../../core/theme/sl_palette.dart';
import 'sl_kit.dart';

/// Pembantu TAMPILAN untuk kondisi perangkat. Tidak menulis ke Firestore dan
/// tidak mengubah ESP32/firmware/notifier: hanya membaca field yang sudah ada
/// di dokumen `locker-config` (statusPintu, remoteCommand, updatedAt) dan
/// field opsional `lastSeen` bila suatu saat firmware menuliskannya.

/// Batas umur data (sesuai usulan laporan Tugas Pertemuan 12).
const Duration kStaleAfter = Duration(seconds: 90);
const Duration kOfflineAfter = Duration(minutes: 5);

/// Perintah Buka yang belum ditutup perangkat setelah selama ini dianggap
/// belum direspons.
const Duration kCommandWait = Duration(seconds: 30);

/// unknown = field `lastSeen` belum ada (firmware belum mengirim detak),
/// sehingga tampilan tidak bisa menilai perangkat hidup atau mati.
enum DeviceHealth { unknown, online, stale, offline }

/// Alasan tombol Buka tidak boleh ditekan.
enum UnlockBlock {
  none,
  phoneOffline, // HP/browser tidak terhubung ke server
  sending, // perintah masih antre di HP, belum sampai server
  waiting, // perintah sudah di server, menunggu perangkat
  notResponding, // perangkat belum menutup perintah > kCommandWait
  deviceInactive, // detak perangkat berhenti
}

enum NoticeTone { info, warn, danger }

class DeviceStatus {
  final DeviceHealth health;
  final DateTime? lastSeen;
  final bool commandPending;
  final Duration commandAge;

  const DeviceStatus({
    required this.health,
    this.lastSeen,
    this.commandPending = false,
    this.commandAge = Duration.zero,
  });

  static DateTime? _ts(dynamic v) => v is Timestamp ? v.toDate() : null;

  factory DeviceStatus.from(
    Map<String, dynamic> data, {
    DateTime? now,
    Duration staleAfter = kStaleAfter,
    Duration offlineAfter = kOfflineAfter,
  }) {
    final n = now ?? DateTime.now();
    final seen = _ts(data['lastSeen']);

    var health = DeviceHealth.unknown;
    if (seen != null) {
      final age = n.difference(seen);
      if (age < staleAfter) {
        health = DeviceHealth.online;
      } else if (age < offlineAfter) {
        health = DeviceHealth.stale;
      } else {
        health = DeviceHealth.offline;
      }
    }

    final pending =
        (data['remoteCommand'] ?? 'IDLE').toString().toUpperCase() == 'UNLOCK';
    // updatedAt null = tulisan baru saja dibuat di HP (belum dikonfirmasi server).
    final sent = _ts(data['updatedAt']);
    var cmdAge = sent == null ? Duration.zero : n.difference(sent);
    if (cmdAge.isNegative) cmdAge = Duration.zero;

    return DeviceStatus(
      health: health,
      lastSeen: seen,
      commandPending: pending,
      commandAge: cmdAge,
    );
  }

  bool get hasHeartbeat => health != DeviceHealth.unknown;
  bool get inactive =>
      health == DeviceHealth.stale || health == DeviceHealth.offline;

  /// Perangkat dianggap mati total: pintu tidak boleh ditampilkan seolah normal.
  LockState doorState(LockState raw) =>
      health == DeviceHealth.offline ? LockState.unknown : raw;

  /// Khusus web: begitu data lebih lama dari batas, pintu tidak boleh tampil
  /// seolah masih normal (jadi "Tidak diketahui").
  LockState doorStateStrict(LockState raw) => inactive ? LockState.unknown : raw;

  /// "Data terakhir: 14.05, 3 menit lalu"
  
String get lastDataText => lastSeen == null
    ? 'Data terakhir: belum ada'
    : 'Diperbarui $agoText';


  /// Teks status untuk dasbor web.
  
String get webStatusText {
  if (health == DeviceHealth.offline) {
    return 'Status tidak diketahui';
  }
  return hasHeartbeat ? 'Perangkat aktif' : 'Belum ada data';
}


  UnlockBlock blockFor({required bool phoneOffline, bool sending = false}) {
    if (phoneOffline) return UnlockBlock.phoneOffline;
    if (commandPending) {
      if (sending) return UnlockBlock.sending;
      if (commandAge >= kCommandWait) return UnlockBlock.notResponding;
      return UnlockBlock.waiting;
    }
    if (inactive) return UnlockBlock.deviceInactive;
    return UnlockBlock.none;
  }

  String get agoText {
    final s = lastSeen;
    if (s == null) return '';
    final d = DateTime.now().difference(s);
    if (d.inMinutes < 1) return 'baru saja';
    if (d.inMinutes < 60) return '${d.inMinutes} menit lalu';
    if (d.inHours < 24) return '${d.inHours} jam lalu';
    return '${d.inDays} hari lalu';
  }

  String get clockText {
    final s = lastSeen;
    if (s == null) return '';
    return '${s.hour.toString().padLeft(2, '0')}.'
        '${s.minute.toString().padLeft(2, '0')}';
  }

  /// Teks pendek untuk lencana.
  String get badgeText {
    switch (health) {
      case DeviceHealth.online:
        return 'Online';
      case DeviceHealth.stale:
        return 'Terakhir aktif $agoText';
      case DeviceHealth.offline:
        return 'Offline sejak $clockText';
      case DeviceHealth.unknown:
        return 'Detak perangkat belum dikirim';
    }
  }

  Color color(SLPalette p) {
    switch (health) {
      case DeviceHealth.online:
        return p.ok;
      case DeviceHealth.stale:
        return p.warn;
      case DeviceHealth.offline:
        return p.danger;
      case DeviceHealth.unknown:
        return p.textDim;
    }
  }
}

extension UnlockBlockX on UnlockBlock {
  IconData get icon {
    switch (this) {
      case UnlockBlock.phoneOffline:
        return Icons.cloud_off_rounded;
      case UnlockBlock.sending:
        return Icons.cloud_upload_outlined;
      case UnlockBlock.waiting:
        return Icons.hourglass_top_rounded;
      case UnlockBlock.notResponding:
        return Icons.report_gmailerrorred_rounded;
      case UnlockBlock.deviceInactive:
        return Icons.wifi_off_rounded;
      case UnlockBlock.none:
        return Icons.lock_open_rounded;
    }
  }

  NoticeTone get tone {
    switch (this) {
      case UnlockBlock.waiting:
      case UnlockBlock.sending:
        return NoticeTone.info;
      case UnlockBlock.phoneOffline:
      case UnlockBlock.deviceInactive:
        return NoticeTone.warn;
      case UnlockBlock.notResponding:
        return NoticeTone.danger;
      case UnlockBlock.none:
        return NoticeTone.info;
    }
  }

  String get title {
    switch (this) {
      case UnlockBlock.phoneOffline:
        return 'Tidak ada koneksi';
      case UnlockBlock.sending:
        return 'Belum terkirim ke server';
      case UnlockBlock.waiting:
        return 'Menunggu perangkat…';
      case UnlockBlock.notResponding:
        return 'Perangkat belum merespons';
      case UnlockBlock.deviceInactive:
        return 'Perangkat tidak aktif';
      case UnlockBlock.none:
        return '';
    }
  }

  String subtitle(DeviceStatus d) {
    switch (this) {
      case UnlockBlock.phoneOffline:
        return 'Perintah buka tidak dikirim. Sambungkan ke internet dulu.';
      case UnlockBlock.sending:
        return 'Perintah masih tertahan di perangkat ini sampai internet pulih.';
      case UnlockBlock.waiting:
        return 'Perintah buka sudah dikirim. Jangan tekan berulang.';
      case UnlockBlock.notResponding:
        return 'Perintah tetap tersimpan dan bisa berjalan saat perangkat '
            'aktif kembali. Periksa perangkat.';
      case UnlockBlock.deviceInactive:
        return d.health == DeviceHealth.offline
            ? 'Offline sejak ${d.clockText}. Tombol buka dimatikan.'
            : 'Terakhir aktif ${d.agoText}. Tombol buka dimatikan.';
      case UnlockBlock.none:
        return '';
    }
  }
}

/// Warna pill status pintu (termasuk "Tidak diketahui").
Color lockStateColor(SLPalette p, LockState s) {
  switch (s) {
    case LockState.open:
      return p.ok;
    case LockState.unknown:
      return p.textDim;
    case LockState.locked:
      return p.accent;
  }
}

/// Membangun ulang tampilan secara berkala. Perlu karena umur data bertambah
/// walau tidak ada snapshot baru (justru itulah tanda perangkat mati).
class SLTicker extends StatefulWidget {
  final Duration every;
  final WidgetBuilder builder;
  const SLTicker({
    super.key,
    this.every = const Duration(seconds: 15),
    required this.builder,
  });

  @override
  State<SLTicker> createState() => _SLTickerState();
}

class _SLTickerState extends State<SLTicker> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(widget.every, (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context);
}

/// Lencana status perangkat (ikon + tulisan, tidak hanya warna).
class SLDeviceBadge extends StatelessWidget {
  final DeviceStatus status;
  final String name;
  final Color? onlineColor;
  final Color? warnColor;
  final Color? dangerColor;
  const SLDeviceBadge({
    super.key,
    required this.status,
    this.name = 'ESP32',
    this.onlineColor,
    this.warnColor,
    this.dangerColor,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    final Color c;
    final IconData icon;
    switch (status.health) {
      case DeviceHealth.online:
        c = onlineColor ?? p.ok;
        icon = Icons.wifi_rounded;
        break;
      case DeviceHealth.stale:
        c = warnColor ?? p.warn;
        icon = Icons.wifi_find_rounded;
        break;
      case DeviceHealth.offline:
      case DeviceHealth.unknown:
        c = dangerColor ?? p.danger;
        icon = Icons.wifi_off_rounded;
        break;
    }
    final text = status.health == DeviceHealth.online
        ? 'Online · $name'
        : '${status.badgeText} · $name';
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 17, color: c),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: p.caption
                .copyWith(color: c, fontWeight: FontWeight.w700, fontSize: 13),
          ),
        ),
      ],
    );
  }
}
