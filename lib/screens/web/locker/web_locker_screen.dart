import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide LockState;

import '../../../core/theme/sl_palette.dart';
import '../../../widgets/common/locker_art.dart';
import '../../../widgets/common/sl_actions.dart';
import '../../../widgets/common/sl_device_health.dart';
import '../../../widgets/common/sl_kit.dart';
import '../../../widgets/common/sl_table.dart';
import '../../shared/locker_detail_screen.dart';

/// Manajemen Locker (Admin) / Monitoring Locker (Sarpras, [isSarpras] = true).
class WebLockerScreen extends StatefulWidget {
  final bool isSarpras;
  const WebLockerScreen({super.key, this.isSarpras = false});

  @override
  State<WebLockerScreen> createState() => _WebLockerScreenState();
}

class _WebLockerScreenState extends State<WebLockerScreen> {
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _stream =
      FirebaseFirestore.instance.collection('locker-config').snapshots();

  void _detail(String id, String device) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LockerDetailScreen(
          idLocker: id,
          idPerangkat: device == '-' ? 'esp32-locker-01' : device,
          canControl: !widget.isSarpras,
        ),
      ),
    );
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
                    width: 190,
                    child: SLPrimaryButton(
                      label: 'Tambah locker',
                      icon: Icons.add_rounded,
                      onPressed: () => SLActions.lockerForm(context),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (docs.isEmpty)
              const SLEmpty(
                icon: Icons.inventory_2_outlined,
                title: 'Belum ada unit locker',
              )
            else
              LayoutBuilder(builder: (context, c) {
                final cols = c.maxWidth >= 1000 ? 3 : (c.maxWidth >= 640 ? 2 : 1);
                final w = (c.maxWidth - 14 * (cols - 1)) / cols;
                return Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  children: [
                    for (final d in docs)
                      SizedBox(
                        width: w,
                        child: _LockerCard(
                          doc: d,
                          isSarpras: widget.isSarpras,
                          onDetail: (device) => _detail(d.id, device),
                        ),
                      ),
                  ],
                );
              }),
          ],
        );
      },
    );
  }
}

class _LockerCard extends StatelessWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  final bool isSarpras;
  final void Function(String device) onDetail;
  const _LockerCard({
    required this.doc,
    required this.isSarpras,
    required this.onDetail,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    final data = doc.data();
    var device =
        (data['idPerangkat'] ?? data['deviceId'] ?? data['device_id'] ?? '')
            .toString()
            .trim();
    if (device.isEmpty) device = '-';
    final owner = (data['activeSantriId'] ?? '').toString();
    final state = LockStateX.fromStatus(data['statusPintu']);
    final open = state == LockState.open;

    return SLGlass(
      padding: const EdgeInsets.all(18),
      onTap: () => onDetail(device),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(doc.id, style: p.h2),
              const SizedBox(width: 10),
              SLPill(state.label, color: lockStateColor(p, state)),
              const Spacer(),
              if (!isSarpras)
                PopupMenuButton<String>(
                  tooltip: 'Aksi locker',
                  icon: Icon(Icons.more_vert_rounded, color: p.textDim),
                  onSelected: (v) {
                    if (v == 'edit') {
                      SLActions.lockerForm(context,
                          lockerId: doc.id, currentDeviceId: device);
                    } else if (v == 'reset') {
                      SLActions.resetOwner(context, doc.id);
                    } else if (v == 'hapus') {
                      SLActions.deleteLocker(context, doc.id);
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                        value: 'edit',
                        child: Text('Edit perangkat', style: p.body)),
                    PopupMenuItem(
                        value: 'reset',
                        child: Text('Reset / ganti pemilik',
                            style: p.body.copyWith(color: p.warn))),
                    PopupMenuItem(
                        value: 'hapus',
                        child: Text('Hapus',
                            style: p.body.copyWith(color: p.danger))),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 10),
          Center(child: LockerArt(open: open, height: 150)),
          const SizedBox(height: 12),
          SLInfoRow('Perangkat', device == '-' ? 'Belum terhubung' : device),
          Divider(height: 1, color: p.divider),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Row(
              children: [
                Text('Pemilik', style: p.label),
                const SizedBox(width: 16),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: owner.isEmpty
                        ? Text('Tersedia',
                            style: p.body.copyWith(
                                fontWeight: FontWeight.w800, color: p.textDim))
                        : SLOwnerName(
                            santriId: owner,
                            style:
                                p.body.copyWith(fontWeight: FontWeight.w800)),
                  ),
                ),
              ],
            ),
          ),
          if (!isSarpras) ...[
            const SizedBox(height: 6),
            SLPrimaryButton(
              label: 'Buka locker',
              icon: Icons.lock_open_rounded,
              height: 46,
              onPressed: open
                  ? null
                  : () => SLActions.remoteUnlock(context, doc.id),
            ),
          ],
        ],
      ),
    );
  }
}
