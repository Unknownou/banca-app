import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Six-digit handover code typed by whoever hands the parcel over or takes it.
class CodeEntry extends StatefulWidget {
  final String label;
  final String button;
  final Future<void> Function(String code) onSubmit;

  const CodeEntry({
    super.key,
    required this.label,
    required this.button,
    required this.onSubmit,
  });

  @override
  State<CodeEntry> createState() => _CodeEntryState();
}

class _CodeEntryState extends State<CodeEntry> {
  final _code = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _code,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6),
          ],
          decoration: InputDecoration(label: TrText(widget.label)),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 8),
        ElevatedButton(
          onPressed: _busy || _code.text.length != 6
              ? null
              : () async {
                  setState(() => _busy = true);
                  await widget.onSubmit(_code.text);
                  if (mounted) setState(() => _busy = false);
                },
          child: TrText(widget.button),
        ),
      ],
    );
  }
}
