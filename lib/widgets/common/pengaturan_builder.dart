import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../models/pengaturan.dart';
import '../../repositories/pengaturan_repository.dart';

/// Memberi [Pengaturan] terbaru ke tampilan web. Selama belum ada data
/// (atau gagal dibaca) dipakai nilai sah terakhir / nilai bawaan.
class PengaturanBuilder extends StatefulWidget {
  final Widget Function(BuildContext context, Pengaturan pengaturan) builder;
  const PengaturanBuilder({super.key, required this.builder});

  @override
  State<PengaturanBuilder> createState() => _PengaturanBuilderState();
}

class _PengaturanBuilderState extends State<PengaturanBuilder> {
  late Pengaturan _nilai = PengaturanRepository.instance.terakhir;
  StreamSubscription<Pengaturan>? _sub;

  @override
  void initState() {
    super.initState();
    _sub = PengaturanRepository.instance.watch().listen((p) {
      if (mounted) setState(() => _nilai = p);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _nilai);
}
