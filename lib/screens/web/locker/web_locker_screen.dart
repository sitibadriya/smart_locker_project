import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide LockState;

import '../../../core/theme/sl_palette.dart';
import '../../../widgets/common/sl_actions.dart';
import '../../../widgets/common/sl_device_health.dart';
import '../../../widgets/common/sl_kit.dart';
import '../../../widgets/common/sl_table.dart';

/// Manajemen Locker (Admin) / Monitoring Locker (Sarpras, [isSarpras] = true).
///
/// Tampilan tabel seperti halaman web lain (Data Santri, Riwayat). Buka locker
/// jarak jauh TIDAK ada di web; fitur itu hanya di aplikasi mobile.
class WebLockerScreen extends StatefulWidget {
  final bool isSarpras;
  const WebLockerScreen({super.key, this.isSarpras = false});

  @override
  State<WebLockerScreen> createState() => _WebLockerScreenState();
}

class _WebLockerScreenState extends State<WebLockerScreen> {
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _stream =
      FirebaseFirestore.instance.collection('locker-config').snapshots();

  List<Widget> _row(
    BuildContext context,
    QueryDocumentSnapshot<Map<String, dynamic>> d,
  ) {
    final p = context.sl;
    final data = d.data();
    var device =
        (data['idPerangkat'] ?? data['deviceId'] ?? data['device_id'] ?? '')
            .toString()
            .trim();
    if (device.isEmpty) device = '-';
    final owner = (data['activeSantriId'] ?? '').toString();
    final state = LockStateX.fromStatus(data['statusPintu']);

    return <Widget>[
      SLCell(d.id, strong: true),
      SLCell(device == '-' ? 'Belum terhubung' : device),
      owner.isEmpty
          ? SLCell('Tersedia', color: p.textDim)
          : SLOwnerName(santriId: owner),
      SLPill(state.label, color: lockStateColor(p, state)),
      if (!widget.isSarpras)
        Row(
          children: [
            IconButton(
              tooltip: 'Edit perangkat',
              visualDensity: VisualDensity.compact,
              onPressed: () => SLActions.lockerForm(context,
                  lockerId: d.id, currentDeviceId: device),
              icon: Icon(Icons.edit_outlined, color: p.textDim, size: 20),
            ),
            IconButton(
              tooltip:
                  owner.isEmpty ? 'Belum ada pemilik' : 'Reset / ganti pemilik',
              visualDensity: VisualDensity.compact,
              onPressed:
                  owner.isEmpty ? null : () => SLActions.resetOwner(context, d.id),
              icon: Icon(Icons.person_remove_outlined,
                  color: owner.isEmpty ? p.textDim : p.warn, size: 20),
            ),
            IconButton(
              tooltip: 'Hapus locker',
              visualDensity: VisualDensity.compact,
              onPressed: () => SLActions.deleteLocker(context, d.id),
              icon: Icon(Icons.delete_outline_rounded,
                  color: p.danger, size: 20),
            ),
          ],
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _stream,
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(
              child: Text('Gagal memuat locker:\n${snap.error}',
                  style: p.body, textAlign: TextAlign.center));
        }
        final docs = snap.data?.docs ?? const [];

        return WebPage(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('${docs.length} unit locker', style: p.label),
                ),
                if (!widget.isSarpras)
                  SizedBox(
                    width: MediaQuery.sizeOf(context).width < 400 ? 160 : 190,
                    child: SLPrimaryButton(
                      label: 'Tambah locker',
                      icon: Icons.add_rounded,
                      onPressed: () => SLActions.lockerForm(context),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            SLTable(
              headers: [
                'Locker',
                'Perangkat',
                'Pemilik',
                'Status',
                if (!widget.isSarpras) 'Aksi',
              ],
              flex: [2, 3, 3, 2, if (!widget.isSarpras) 3],
              empty: Text(
                  snap.connectionState == ConnectionState.waiting
                      ? 'Memuat…'
                      : 'Belum ada unit locker',
                  style: p.label),
              rows: [
                for (final d in docs) _row(context, d),
              ],
            ),
          ],
        );
      },
    );
  }
}
