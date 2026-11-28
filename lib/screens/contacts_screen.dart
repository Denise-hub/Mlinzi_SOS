import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/mock_session.dart';
import '../theme/app_theme.dart';
import '../widgets/components.dart';

class ContactsScreen extends StatelessWidget {
  const ContactsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<MockSession>();
    final t = session.t;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(t.contacts, style: Theme.of(context).textTheme.headlineLarge),
            const SizedBox(height: 6),
            Text(t.contactsNote, style: const TextStyle(color: AppColors.mutedBlue)),
            const SizedBox(height: 16),
            Expanded(
              child: session.contacts.isEmpty
                  ? EmptyState(title: t.emptyStateTitle, body: t.emptyContacts)
                  : ListView.separated(
                      itemCount: session.contacts.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final contact = session.contacts[index];
                        return ContactCard(
                          contact: contact,
                          onEdit: () => _edit(context, contact),
                          onRemove: () async {
                            final ok = await ConfirmSheet.ask(
                              context: context,
                              title: t.remove,
                              body: contact.name,
                              confirm: t.remove,
                              cancel: t.cancel,
                            );
                            if (ok && context.mounted) {
                              context.read<MockSession>().removeContact(contact.id);
                            }
                          },
                        );
                      },
                    ),
            ),
            PrimaryButton(
              label: t.addContact,
              onPressed: session.contacts.length >= 3
                  ? null
                  : () => _edit(context, null),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _edit(BuildContext context, TrustedContact? existing) async {
    final session = context.read<MockSession>();
    final t = session.t;
    final name = TextEditingController(text: existing?.name);
    final phone = TextEditingController(text: existing?.phone);
    var relation = existing?.relation ?? t.family;
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.steel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModal) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                20 + MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppField(controller: name, hint: t.name),
                  const SizedBox(height: 10),
                  AppField(
                    controller: phone,
                    hint: t.phone,
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: relation,
                    dropdownColor: AppColors.steel,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: AppColors.panel,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    items: [t.family, t.friend, t.colleague]
                        .map((item) => DropdownMenuItem(value: item, child: Text(item)))
                        .toList(),
                    onChanged: (value) => setModal(() => relation = value ?? relation),
                  ),
                  const SizedBox(height: 16),
                  PrimaryButton(
                    label: t.save,
                    urgent: true,
                    onPressed: () => Navigator.pop(context, true),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    if (saved != true || !context.mounted) return;
    if (name.text.trim().isEmpty || phone.text.trim().isEmpty) return;
    final error = context.read<MockSession>().saveContact(
          TrustedContact(
            id: existing?.id ?? session.newId(),
            name: name.text.trim(),
            phone: phone.text.trim(),
            relation: relation,
          ),
        );
    if (error != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
    }
  }
}
