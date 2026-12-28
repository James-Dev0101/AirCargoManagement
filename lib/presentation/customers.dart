import 'package:intl/intl.dart';
import '../application/workspace.dart';
import '../domain/customers.dart';
import 'common.dart';
import 'customer_profile.dart';

Future<void> openCustomer(BuildContext context, String key) => Navigator.push(
  context,
  MaterialPageRoute(builder: (_) => CustomerProfile(customerId: key)),
);

Future<void> createCustomer(BuildContext context) async {
  final contact = await editContact(context);
  if (contact != null && context.mounted) {
    await openCustomer(context, contact.key);
  }
}

class CustomerDirectory extends ConsumerStatefulWidget {
  const CustomerDirectory({super.key});
  @override
  ConsumerState<CustomerDirectory> createState() => _CustomerDirectoryState();
}

class _CustomerDirectoryState extends ConsumerState<CustomerDirectory> {
  final query = TextEditingController();
  Tier? tier;
  bool byPoints = true;
  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final directory = ref.watch(directoryProvider);
    final wide = MediaQuery.sizeOf(context).width >= 820;
    final rows = directory.values
        .where((c) => (tier == null || c.tier == tier) && c.matches(query.text))
        .toList();
    rows.sort((a, b) {
      if (byPoints && a.points != b.points) return b.points.compareTo(a.points);
      return a.contact.key.compareTo(b.contact.key);
    });
    final counts = {
      for (final level in Tier.values)
        level: directory.values.where((c) => c.tier == level).length,
    };
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: query,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.white,
                        hintText: wide
                            ? 'Search by name, phone, email or air waybill'
                            : 'Search customers',
                        prefixIcon: const Icon(LucideIcons.search, size: 19),
                        suffixIcon: query.text.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Clear search',
                                onPressed: () => setState(query.clear),
                                icon: const Icon(LucideIcons.x, size: 18),
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  PopupMenuButton<bool>(
                    tooltip: 'Sort customers',
                    initialValue: byPoints,
                    onSelected: (value) => setState(() => byPoints = value),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: true, child: Text('Highest points')),
                      PopupMenuItem(value: false, child: Text('Name A–Z')),
                    ],
                    child: Panel(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          const Icon(LucideIcons.arrowDownUp, size: 18),
                          if (wide) ...[
                            const SizedBox(width: 10),
                            Text(
                              byPoints ? 'Highest points' : 'Name A–Z',
                              style: labelStyle,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  for (final level in [null, ...Tier.values])
                    ChoiceChip(
                      selected: level == tier,
                      showCheckmark: false,
                      backgroundColor: Colors.white,
                      selectedColor: blue,
                      side: BorderSide(color: tier == level ? blue : line),
                      label: Text(
                        '${level?.label ?? 'All'}  ${level == null ? directory.length : counts[level]}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: semi,
                          color: level == tier ? Colors.white : muted,
                        ),
                      ),
                      onSelected: (_) => setState(() => tier = level),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              if (wide && rows.isNotEmpty)
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 10),
                  child: DefaultTextStyle(
                    style: TextStyle(
                      fontFamily: 'Inter',
                      color: muted,
                      fontWeight: semi,
                      fontSize: 13,
                    ),
                    child: Row(
                      children: [
                        Expanded(flex: 5, child: Text('Customer')),
                        Expanded(flex: 2, child: Text('Shipments')),
                        Expanded(flex: 2, child: Text('Delivered')),
                        Expanded(flex: 3, child: Text('Last update')),
                        Expanded(flex: 2, child: Text('Points')),
                        SizedBox(width: 156, child: Text('Loyalty')),
                      ],
                    ),
                  ),
                ),
              if (rows.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 54),
                    child: Column(
                      children: [
                        const Icon(LucideIcons.users, size: 38, color: blue),
                        const SizedBox(height: 12),
                        Text(
                          directory.isEmpty
                              ? 'No customers yet'
                              : 'No matching customers',
                          style: heading,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          directory.isEmpty
                              ? 'Add a customer or record your first shipment.'
                              : 'Try another search or loyalty tier.',
                          style: const TextStyle(color: muted),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        SliverList.builder(
          itemCount: rows.length,
          itemBuilder: (context, index) {
            final c = rows[index], contact = c.contact;
            final subtitle = [
              contact.email,
              contact.phone,
            ].where((v) => v.isNotEmpty).firstOrNull;
            return Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Material(
                color: Colors.white,
                borderRadius: radius,
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => openCustomer(context, contact.key),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: wide ? 20 : 12,
                      vertical: 16,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 5,
                          child: Row(
                            children: [
                              CustomerAvatar(contact),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      contact.name,
                                      style: labelStyle,
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: wide ? 1 : 2,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      wide
                                          ? subtitle ?? 'No contact details'
                                          : '${c.records.length} ${c.records.length == 1 ? 'shipment' : 'shipments'} · ${c.points} pts',
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: muted,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                          ),
                        ),
                        if (wide) ...[
                          Expanded(
                            flex: 2,
                            child: Text(
                              '${c.records.length}',
                              style: labelStyle,
                            ),
                          ),
                          Expanded(flex: 2, child: Text('${c.delivered}')),
                          Expanded(
                            flex: 3,
                            child: Text(
                              c.lastUpdate == null
                                  ? '—'
                                  : DateFormat.yMMMd().format(c.lastUpdate!),
                              style: const TextStyle(
                                color: muted,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              '${c.points}',
                              style: labelStyle.copyWith(color: blue),
                            ),
                          ),
                        ],
                        SizedBox(
                          width: wide ? 134 : null,
                          child: Align(
                            widthFactor: 1,
                            alignment: Alignment.centerLeft,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: TierBadge(c.tier),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(
                          LucideIcons.chevronRight,
                          size: 16,
                          color: muted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class TierBadge extends StatelessWidget {
  const TierBadge(this.tier, {super.key});
  final Tier tier;
  @override
  Widget build(BuildContext context) {
    final color = switch (tier) {
      Tier.bronze => const Color(0xff994b22),
      Tier.silver => const Color(0xff4f6079),
      Tier.gold => const Color(0xff936000),
      Tier.platinum => const Color(0xff6341b7),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.award, size: 15, color: color),
          const SizedBox(width: 4),
          Text(
            tier.label,
            style: TextStyle(fontSize: 12, color: color, fontWeight: semi),
          ),
        ],
      ),
    );
  }
}

class CustomerAvatar extends StatelessWidget {
  const CustomerAvatar(this.contact, {super.key});
  final Contact contact;
  @override
  Widget build(BuildContext context) => CircleAvatar(
    backgroundColor: const Color(0xffeaf0ff),
    child: Text(
      contact.name
          .split(' ')
          .where((s) => s.isNotEmpty)
          .take(2)
          .map((s) => s.characters.first)
          .join()
          .toUpperCase(),
      style: labelStyle.copyWith(color: blue),
    ),
  );
}

Future<Contact?> editContact(BuildContext context, [Contact? contact]) =>
    showDialog<Contact>(
      context: context,
      builder: (_) => _ContactEditor(contact),
    );

class _ContactEditor extends ConsumerStatefulWidget {
  const _ContactEditor(this.contact);
  final Contact? contact;
  @override
  ConsumerState<_ContactEditor> createState() => _ContactEditorState();
}

class _ContactEditorState extends ConsumerState<_ContactEditor> {
  final form = GlobalKey<FormState>();
  late final name = TextEditingController(text: widget.contact?.name);
  late final phone = TextEditingController(text: widget.contact?.phone);
  late final email = TextEditingController(text: widget.contact?.email);
  late final notes = TextEditingController(text: widget.contact?.notes);
  String? error;
  bool busy = false;
  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    email.dispose();
    notes.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (busy || !form.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final saved = await ref
          .read(contactsProvider.notifier)
          .save(
            Contact(
              displayName(name.text),
              id: widget.contact?.id,
              phone: phone.text.trim(),
              email: email.text.trim(),
              notes: notes.text.trim(),
            ),
          );
      if (mounted) Navigator.pop(context, saved);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = ref.read(errorMessageProvider)(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 14);
    return AlertDialog(
      insetPadding: const EdgeInsets.all(16),
      scrollable: true,
      title: Text(
        widget.contact == null ? 'New customer' : 'Edit contact',
        style: heading,
      ),
      content: SizedBox(
        width: 430,
        child: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FieldLabel(
                'Customer name',
                TextFormField(
                  controller: name,
                  readOnly: widget.contact != null,
                  maxLength: 120,
                  decoration: const InputDecoration(
                    hintText: 'Name or company',
                    counterText: '',
                  ),
                  validator: (v) {
                    if (v!.trim().isEmpty) return 'Enter a name';
                    if (widget.contact == null &&
                        ref
                            .read(directoryProvider)
                            .containsKey(customerKey(v))) {
                      return 'Already listed. Open the profile to edit contact details.';
                    }
                    return null;
                  },
                ),
              ),
              gap,
              FieldLabel(
                'Phone',
                TextFormField(
                  controller: phone,
                  maxLength: 40,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    hintText: 'Optional',
                    counterText: '',
                  ),
                ),
              ),
              gap,
              FieldLabel(
                'Email',
                TextFormField(
                  controller: email,
                  maxLength: 254,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    hintText: 'Optional',
                    counterText: '',
                  ),
                  validator: (v) =>
                      v!.trim().isEmpty ||
                          RegExp(
                            r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                          ).hasMatch(v.trim())
                      ? null
                      : 'Enter a valid email address',
                ),
              ),
              gap,
              FieldLabel(
                'Notes',
                TextFormField(
                  controller: notes,
                  maxLines: 3,
                  maxLength: 1000,
                  decoration: const InputDecoration(
                    hintText: 'Delivery preferences or instructions',
                    counterText: '',
                  ),
                ),
              ),
              if (error != null)
                Text(error!, style: const TextStyle(color: Colors.red)),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: busy ? null : save,
          child: busy ? const Busy() : const Text('Save customer'),
        ),
      ],
    );
  }
}
