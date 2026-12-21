import 'package:flutter/material.dart' hide LockState;

import '../../core/theme/sl_palette.dart';
import 'sl_kit.dart';

/// Dialog konfirmasi bergaya Smart Locker. Mengembalikan true jika disetujui.
Future<bool> showSLConfirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool danger = false,
  IconData? icon,
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) {
      final p = ctx.sl;
      final accent = danger ? p.danger : p.accent;
      return Dialog(
        backgroundColor: p.surfaceSolid,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (icon != null) ...[
                  SLIconCircle(icon, color: accent, size: 48),
                  const SizedBox(height: 14),
                ],
                Text(title, style: p.h2),
                const SizedBox(height: 8),
                Text(message, style: p.label.copyWith(height: 1.5)),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: SLGhostButton(
                        label: 'Batal',
                        height: 48,
                        color: p.text,
                        onPressed: () => Navigator.pop(ctx, false),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: danger
                          ? Container(
                              height: 48,
                              decoration: BoxDecoration(
                                color: p.danger,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Material(
                                type: MaterialType.transparency,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(18),
                                  onTap: () => Navigator.pop(ctx, true),
                                  child: Center(
                                    child: Text(confirmLabel,
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w800)),
                                  ),
                                ),
                              ),
                            )
                          : SLPrimaryButton(
                              label: confirmLabel,
                              height: 48,
                              onPressed: () => Navigator.pop(ctx, true),
                            ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
  return r == true;
}

/// Deskripsi satu kolom isian pada form.
class SLFieldSpec {
  final String key;
  final String label;
  final String? hint;
  final IconData icon;
  final String initial;
  final bool enabled;
  final TextCapitalization capitalization;

  const SLFieldSpec({
    required this.key,
    required this.label,
    required this.icon,
    this.hint,
    this.initial = '',
    this.enabled = true,
    this.capitalization = TextCapitalization.none,
  });
}

/// Form tambah/edit: bottom sheet di layar sempit, dialog di layar lebar.
/// [onSubmit] menerima nilai tiap kolom (sudah di-trim). Lempar exception jika
/// gagal; pesannya tampil di dalam form. Mengembalikan true jika tersimpan.
Future<bool> showSLForm({
  required BuildContext context,
  required String title,
  String? subtitle,
  required IconData icon,
  required List<SLFieldSpec> fields,
  required String submitLabel,
  required String requiredMessage,
  required Future<void> Function(Map<String, String> values) onSubmit,
}) async {
  final wide = MediaQuery.of(context).size.width >= 700;
  final body = _SLFormBody(
    title: title,
    subtitle: subtitle,
    icon: icon,
    fields: fields,
    submitLabel: submitLabel,
    requiredMessage: requiredMessage,
    onSubmit: onSubmit,
  );

  bool? saved;
  if (wide) {
    saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: ctx.sl.surfaceSolid,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: body,
        ),
      ),
    );
  } else {
    saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black38,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Container(
          decoration: BoxDecoration(
            color: ctx.sl.surfaceSolid,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: body,
        ),
      ),
    );
  }
  return saved == true;
}

class _SLFormBody extends StatefulWidget {
  final String title;
  final String? subtitle;
  final IconData icon;
  final List<SLFieldSpec> fields;
  final String submitLabel;
  final String requiredMessage;
  final Future<void> Function(Map<String, String> values) onSubmit;

  const _SLFormBody({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.fields,
    required this.submitLabel,
    required this.requiredMessage,
    required this.onSubmit,
  });

  @override
  State<_SLFormBody> createState() => _SLFormBodyState();
}

class _SLFormBodyState extends State<_SLFormBody> {
  late final Map<String, TextEditingController> _c = {
    for (final f in widget.fields) f.key: TextEditingController(text: f.initial),
  };
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    final values = {for (final e in _c.entries) e.key: e.value.text.trim()};
    if (values.values.any((v) => v.isEmpty)) {
      setState(() => _error = widget.requiredMessage);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await widget.onSubmit(values);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Gagal menyimpan: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.sl;
    return PopScope(
      canPop: !_loading,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SLIconCircle(widget.icon, size: 50),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.title, style: p.h2),
                        if (widget.subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(widget.subtitle!, style: p.caption),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              for (var i = 0; i < widget.fields.length; i++) ...[
                if (i > 0) const SizedBox(height: 14),
                TextField(
                  controller: _c[widget.fields[i].key],
                  enabled: widget.fields[i].enabled && !_loading,
                  textCapitalization: widget.fields[i].capitalization,
                  cursorColor: p.accent,
                  style: p.body,
                  decoration: slInput(
                    context,
                    label: widget.fields[i].label,
                    hint: widget.fields[i].hint,
                    icon: widget.fields[i].icon,
                  ),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: p.danger.withAlpha(24),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    _error!,
                    style: p.caption.copyWith(
                        color: p.danger, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: SLGhostButton(
                      label: 'Batal',
                      height: 50,
                      color: p.text,
                      onPressed:
                          _loading ? null : () => Navigator.pop(context),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 3,
                    child: SLPrimaryButton(
                      label: widget.submitLabel,
                      height: 50,
                      loading: _loading,
                      onPressed: _submit,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
