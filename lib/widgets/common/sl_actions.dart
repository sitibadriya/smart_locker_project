import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../models/santri.dart';
import '../../repositories/locker_repository.dart';
import 'sl_dialogs.dart';

/// Aksi yang dipakai bersama oleh tampilan web dan mobile.
/// Isi dokumen / perintah Firestore SAMA seperti sebelumnya
/// (locker-config, santri, LockerRepository); hanya tampilannya yang baru.
class SLActions {
  SLActions._();

  static final LockerRepository _repo = LockerRepository();

  static void toast(BuildContext context, String message) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Remote unlock. Locker terkunci lagi OTOMATIS saat pintu ditutup
  /// (sensor pintu + solenoid), tidak ada batas waktu di aplikasi.
  static Future<void> remoteUnlock(
    BuildContext context,
    String idLocker, {
    Future<void> Function(String idLocker)? custom,
  }) async {
    final yes = await showSLConfirm(
      context,
      title: 'Buka locker $idLocker?',
      message: 'Perintah buka dikirim ke perangkat. Pastikan perangkat '
          'online. Locker akan terkunci otomatis saat pintu ditutup.',
      confirmLabel: 'Buka',
      icon: Icons.lock_open_rounded,
    );
    if (!yes) return;
    try {
      await (custom ?? _repo.sendRemoteUnlockCommand)(idLocker);
      if (!context.mounted) return;
      toast(context,
          'Perintah buka $idLocker dikirim. Menunggu perangkat menjalankan.');
    } catch (e) {
      if (!context.mounted) return;
      toast(context, 'Gagal mengirim perintah buka: $e');
    }
  }

  /// Reset / ganti pemilik (resetCommand = RESET_OWNER lewat repository lama).
  static Future<void> resetOwner(BuildContext context, String idLocker) async {
    final yes = await showSLConfirm(
      context,
      title: 'Reset / ganti pemilik $idLocker?',
      message: 'Template sidik jari di sensor akan dihapus dan kepemilikan '
          'santri dilepas, sehingga locker bisa dipakai santri lain.',
      confirmLabel: 'Reset pemilik',
      danger: true,
      icon: Icons.person_remove_rounded,
    );
    if (!yes) return;
    try {
      await _repo.sendResetLockerCommand(idLocker);
      if (!context.mounted) return;
      toast(context, 'Perintah reset pemilik $idLocker terkirim.');
    } catch (e) {
      if (!context.mounted) return;
      toast(context, 'Gagal mengirim perintah reset: $e');
    }
  }

  static Future<void> lockerForm(
    BuildContext context, {
    String? lockerId,
    String? currentDeviceId,
  }) async {
    final isEdit = lockerId != null;
    final initialDevice = currentDeviceId == null ||
            currentDeviceId.trim().isEmpty ||
            currentDeviceId == '-'
        ? 'esp32-locker-01'
        : currentDeviceId;
    var savedId = lockerId ?? '';

    final saved = await showSLForm(
      context: context,
      title: isEdit ? 'Edit locker' : 'Tambah locker',
      subtitle: isEdit
          ? 'Ubah perangkat ESP32 untuk $lockerId'
          : 'Daftarkan unit locker baru',
      icon: Icons.inventory_2_outlined,
      submitLabel: isEdit ? 'Simpan' : 'Tambah',
      requiredMessage: 'ID locker dan perangkat wajib diisi.',
      fields: [
        SLFieldSpec(
          key: 'id',
          label: 'ID locker',
          hint: 'Contoh: L01',
          icon: Icons.inventory_2_outlined,
          initial: lockerId ?? '',
          enabled: !isEdit,
        ),
        SLFieldSpec(
          key: 'device',
          label: 'ID perangkat ESP32',
          hint: 'Contoh: esp32-locker-01',
          icon: Icons.developer_board_outlined,
          initial: initialDevice,
        ),
      ],
      onSubmit: (values) async {
        final id = values['id']!;
        final deviceId = values['device']!;
        savedId = id;
        final docRef = FirebaseFirestore.instance.collection('locker-config').doc(id);
        if (!isEdit) {
          await docRef.set({
            'activeBatchId': '',
            'activeSantriId': '',
            'enrollCommand': 'IDLE',
            'idPerangkat': deviceId,
            'lastCommandTime': FieldValue.serverTimestamp(),
            'lastEnrollStatus': 'IDLE',
            'resetCommand': 'IDLE',
            'targetSlot': 0,
          });
        } else {
          await docRef.set({
            'idPerangkat': deviceId,
            'lastCommandTime': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        }
      },
    );

    if (saved) {
      if (!context.mounted) return;
      toast(
        context,
        isEdit
            ? 'Locker $savedId berhasil diperbarui.'
            : 'Locker $savedId berhasil ditambahkan.',
      );
    }
  }

  static Future<void> deleteLocker(BuildContext context, String lockerId) async {
    final yes = await showSLConfirm(
      context,
      title: 'Hapus locker $lockerId?',
      message: 'Dokumen konfigurasi locker ini akan dihapus permanen.',
      confirmLabel: 'Hapus',
      danger: true,
      icon: Icons.delete_outline_rounded,
    );
    if (!yes) return;
    try {
      await FirebaseFirestore.instance
          .collection('locker-config')
          .doc(lockerId)
          .delete();
      if (!context.mounted) return;
      toast(context, 'Locker $lockerId berhasil dihapus.');
    } catch (e) {
      if (!context.mounted) return;
      toast(context, 'Gagal menghapus locker: $e');
    }
  }

  static Future<void> santriForm(BuildContext context, {Santri? santri}) async {
    final isEdit = santri != null;
    final saved = await showSLForm(
      context: context,
      title: isEdit ? 'Edit santri' : 'Tambah santri',
      subtitle: isEdit
          ? 'Ubah nama untuk ${santri.idSantri}'
          : 'Daftarkan santri baru',
      icon: Icons.person_outline_rounded,
      submitLabel: isEdit ? 'Simpan' : 'Tambah',
      requiredMessage: 'ID dan nama santri wajib diisi.',
      fields: [
        SLFieldSpec(
          key: 'id',
          label: 'ID / NIS santri',
          hint: 'Contoh: ST-2026-003',
          icon: Icons.badge_outlined,
          initial: santri?.idSantri ?? '',
          enabled: !isEdit,
        ),
        SLFieldSpec(
          key: 'nama',
          label: 'Nama lengkap',
          hint: 'Masukkan nama santri',
          icon: Icons.person_outline_rounded,
          initial: santri?.nama ?? '',
          capitalization: TextCapitalization.words,
        ),
      ],
      onSubmit: (values) async {
        final id = values['id']!;
        final nama = values['nama']!;
        final docRef = FirebaseFirestore.instance.collection('santri').doc(id);
        if (!isEdit) {
          await docRef.set({
            'idSantri': id,
            'nama': nama,
            'lockerId': '',
            'statusAktif': true,
            'createdAt': FieldValue.serverTimestamp(),
          });
        } else {
          await docRef.update({
            'nama': nama,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      },
    );
    if (saved) {
      if (!context.mounted) return;
      toast(context,
          isEdit ? 'Data santri berhasil diperbarui.' : 'Santri berhasil ditambahkan.');
    }
  }
}
