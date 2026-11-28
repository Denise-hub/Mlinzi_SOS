import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../services/phone_format.dart';
import '../theme/app_theme.dart';
import 'components.dart';
import 'glass_panel.dart';

/// Name, international phone number and relationship for one trusted contact.
class TrustedContactFields extends StatefulWidget {
  const TrustedContactFields({
    super.key,
    required this.t,
    required this.name,
    required this.phone,
    required this.relation,
    required this.onRelation,
    required this.onSave,
    this.initialCountry,
    this.title,
    this.busy = false,
  });

  final S t;
  final TextEditingController name;
  final TextEditingController phone;
  final String relation;
  final ValueChanged<String> onRelation;
  final void Function(String e164) onSave;
  final DialCountry? initialCountry;
  final String? title;
  final bool busy;

  @override
  State<TrustedContactFields> createState() => _TrustedContactFieldsState();
}

class _TrustedContactFieldsState extends State<TrustedContactFields> {
  late DialCountry _country;
  String? _phoneError;
  String? _nameError;

  @override
  void initState() {
    super.initState();
    _country = widget.initialCountry ?? DialCountry.deviceDefault();
  }

  void _submit() {
    final t = widget.t;
    final nameError = widget.name.text.trim().isEmpty ? t.requiredField : null;
    final e164 = toE164(_country, widget.phone.text);
    setState(() {
      _nameError = nameError;
      _phoneError = e164 == null ? t.phoneInvalidFor(_country.name(french: t.isFr), _country.lengths) : null;
    });
    if (nameError != null || e164 == null) return;
    widget.onSave(e164);
  }

  Future<void> _pickCountry() async {
    final picked = await showModalBottomSheet<DialCountry>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) => _CountrySheet(t: widget.t),
    );
    if (picked != null && mounted) setState(() => _country = picked);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = widget.t;
    final options = [t.family, t.friend, t.colleague];
    return GlassPanel(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const IconBadge(icon: Icons.person_add_alt_1_rounded, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  widget.title ?? t.addTrusted,
                  style: TextStyle(color: p.ink, fontWeight: FontWeight.w700, fontSize: 17),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          AppField(
            controller: widget.name,
            hint: t.name,
            prefixIcon: Icons.person_outline,
            errorText: _nameError,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Material(
                color: p.field,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSpace.radius),
                  side: BorderSide(color: p.fieldBorder),
                ),
                child: InkWell(
                  onTap: _pickCountry,
                  borderRadius: BorderRadius.circular(AppSpace.radius),
                  child: SizedBox(
                    height: 58,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_country.flag, style: const TextStyle(fontSize: 20)),
                          const SizedBox(width: 6),
                          Text(
                            '+${_country.dial}',
                            style: TextStyle(color: p.ink, fontWeight: FontWeight.w700, fontSize: 15),
                          ),
                          Icon(Icons.expand_more, color: p.accentText, size: 18),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: AppField(
                  controller: widget.phone,
                  hint: t.phoneHint,
                  prefixIcon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  errorText: _phoneError,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                ),
              ),
            ],
          ),
          if (_country.example.isNotEmpty && _phoneError == null) ...[
            const SizedBox(height: 6),
            Text(
              '${t.exampleLabel} ${_country.example}',
              style: TextStyle(color: p.inkMuted, fontSize: 12),
            ),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in options)
                ChoiceChip(
                  label: Text(option),
                  selected: widget.relation == option,
                  onSelected: (_) => widget.onRelation(option),
                  labelStyle: TextStyle(
                    color: widget.relation == option ? Colors.white : p.ink,
                    fontWeight: FontWeight.w600,
                  ),
                  selectedColor: p.accent,
                  backgroundColor: p.field,
                  checkmarkColor: Colors.white,
                  side: BorderSide(color: widget.relation == option ? p.accent : p.fieldBorder),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                ),
            ],
          ),
          const SizedBox(height: 20),
          PrimaryButton(
            label: t.save,
            icon: Icons.check_rounded,
            busy: widget.busy,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}

class _CountrySheet extends StatefulWidget {
  const _CountrySheet({required this.t});
  final S t;

  @override
  State<_CountrySheet> createState() => _CountrySheetState();
}

class _CountrySheetState extends State<_CountrySheet> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final french = widget.t.isFr;
    final list = DialCountry.search(_query.text, french: french).toList()
      ..sort((a, b) => a.name(french: french).compareTo(b.name(french: french)));
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.8,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: Text(
              widget.t.phoneCountry,
              style: TextStyle(color: p.ink, fontWeight: FontWeight.w700, fontSize: 16),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: AppField(
              controller: _query,
              hint: widget.t.searchCountry,
              prefixIcon: Icons.search_rounded,
              compact: true,
              onChanged: (_) => setState(() {}),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: list.length,
              itemBuilder: (context, index) {
                final country = list[index];
                return ListTile(
                  leading: Text(country.flag, style: const TextStyle(fontSize: 22)),
                  title: Text(
                    country.name(french: french),
                    style: TextStyle(color: p.ink, fontWeight: FontWeight.w600),
                  ),
                  trailing: Text(
                    '+${country.dial}',
                    style: TextStyle(color: p.brand, fontWeight: FontWeight.w700),
                  ),
                  onTap: () => Navigator.pop(context, country),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
