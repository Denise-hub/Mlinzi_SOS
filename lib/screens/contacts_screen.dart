import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../models/models.dart';
import '../services/phone_format.dart';
import '../state/mock_session.dart';
import '../theme/app_theme.dart';
import '../widgets/components.dart';
import '../widgets/trusted_contact_fields.dart';

class ContactsScreen extends StatefulWidget {
  const ContactsScreen({super.key});

  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  late String _relation;

  @override
  void initState() {
    super.initState();
    _relation = context.read<MockSession>().t.family;
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _afterFirstSave(MockSession session) async {
    // An SOS should not stop to ask for SMS permission, so ask now.
    final granted = await session.ensureSmsPermission();
    if (!mounted || granted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(session.t.smsPermissionNeeded)));
  }

  void _saveInline(String e164) {
    final session = context.read<MockSession>();
    final error = session.saveContact(
      TrustedContact(id: session.newId(), name: _name.text.trim(), phone: e164, relation: _relation),
    );
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    _name.clear();
    _phone.clear();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(session.t.contactSaved)));
    if (session.contacts.length == 1) _afterFirstSave(session);
  }

  Future<void> _edit(TrustedContact? existing) async {
    final session = context.read<MockSession>();
    final result = await showDialog<TrustedContact>(
      context: context,
      builder: (_) => _ContactEditor(t: session.t, existing: existing, newId: session.newId()),
    );
    if (result == null || !mounted) return;
    final error = context.read<MockSession>().saveContact(result);
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(session.t.contactSaved)));
    if (existing == null && session.contacts.length == 1) _afterFirstSave(session);
  }

  Future<void> _remove(TrustedContact contact) async {
    final t = context.read<MockSession>().t;
    final ok = await ConfirmSheet.ask(
      context: context,
      title: t.remove,
      body: t.removeContactBody(contact.name),
      confirm: t.remove,
      cancel: t.cancel,
      icon: Icons.person_remove_rounded,
    );
    if (ok && mounted) context.read<MockSession>().removeContact(contact.id);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final session = context.watch<MockSession>();
    final t = session.t;
    final count = session.contacts.length;
    final badge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        gradient: AppDecor.urgentGradient,
        borderRadius: BorderRadius.circular(AppSpace.pill),
      ),
      child: Text(
        '$count/3',
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
      ),
    );
    if (session.contacts.isEmpty) {
      return SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(AppSpace.page, 4, AppSpace.page, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeader(title: t.trustedNav, subtitle: t.contactsNote, trailing: badge),
            const SizedBox(height: 22),
            TrustedContactFields(
              t: t,
              name: _name,
              phone: _phone,
              relation: _relation,
              onRelation: (value) => setState(() => _relation = value),
              onSave: _saveInline,
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.page, 4, AppSpace.page, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(title: t.trustedNav, subtitle: t.contactsNote, trailing: badge),
          const SizedBox(height: 18),
          Expanded(
            child: ListView.separated(
              physics: const BouncingScrollPhysics(),
              itemCount: session.contacts.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final contact = session.contacts[index];
                return ContactCard(
                  contact: contact,
                  onEdit: () => _edit(contact),
                  onRemove: () => _remove(contact),
                );
              },
            ),
          ),
          if (count < 3) ...[
            const SizedBox(height: 12),
            PrimaryButton(
              icon: Icons.person_add_alt_1_rounded,
              label: t.addContact,
              onPressed: () => _edit(null),
            ),
          ] else
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                t.maxContacts,
                textAlign: TextAlign.center,
                style: TextStyle(color: p.onBgMuted, fontSize: 12.5),
              ),
            ),
        ],
      ),
    );
  }
}

/// Add/edit dialog. It owns its text controllers and disposes them only after
/// the dialog route has fully closed, which fixes the red-screen crash that
/// happened when the parent disposed them during the closing animation.
class _ContactEditor extends StatefulWidget {
  const _ContactEditor({required this.t, required this.newId, this.existing});

  final S t;
  final String newId;
  final TrustedContact? existing;

  @override
  State<_ContactEditor> createState() => _ContactEditorState();
}

class _ContactEditorState extends State<_ContactEditor> {
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final DialCountry _country;
  late String _relation;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    final stored = existing == null ? null : readPhone(existing.phone);
    _name = TextEditingController(text: existing?.name ?? '');
    _phone = TextEditingController(text: stored?.national ?? '');
    _country = stored?.country ?? DialCountry.deviceDefault();
    _relation = existing?.relation ?? widget.t.family;
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    return Dialog(
      alignment: const Alignment(0, -0.3),
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: EdgeInsets.fromLTRB(18, 24, 18, 24 + inset),
      child: SingleChildScrollView(
        child: TrustedContactFields(
          t: widget.t,
          title: widget.existing == null ? widget.t.addTrusted : widget.t.editContact,
          name: _name,
          phone: _phone,
          relation: _relation,
          initialCountry: _country,
          onRelation: (value) => setState(() => _relation = value),
          onSave: (e164) {
            Navigator.pop(
              context,
              TrustedContact(
                id: widget.existing?.id ?? widget.newId,
                name: _name.text.trim(),
                phone: e164,
                relation: _relation,
              ),
            );
          },
        ),
      ),
    );
  }
}
