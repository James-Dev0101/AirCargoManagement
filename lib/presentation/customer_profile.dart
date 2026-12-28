import 'package:intl/intl.dart';
import '../application/workspace.dart';
import '../domain/cargo.dart';
import '../domain/customers.dart';
import 'common.dart';
import 'customers.dart';
import 'details.dart';
import 'shipment_form.dart';
import 'record_dates.dart';

class CustomerProfile extends ConsumerStatefulWidget {
  const CustomerProfile({super.key, required this.customerId});
  final String customerId;
  @override
  ConsumerState<CustomerProfile> createState() => _CustomerProfileState();
}

class _CustomerProfileState extends ConsumerState<CustomerProfile> {
  RecordDates dates = const RecordDates();
  Future<void> book(BuildContext context, Contact contact) async {
    final result = await Navigator.push<Shipment>(
      context,
      MaterialPageRoute(builder: (_) => ShipmentForm(shipper: contact)),
    );
    if (context.mounted && result != null) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => Details(id: result.id)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final customer = ref.watch(directoryProvider)[widget.customerId];
    final wide = MediaQuery.sizeOf(context).width >= 900;
    if (customer == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(
          child: Text('This customer is no longer on a shipment.'),
        ),
      );
    }
    final c = customer.contact;
    final period = Customer(
      c,
      customer.records.where((s) => dates.includes(s.updated)).toList(),
    );
    final summary = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CustomerAvatar(c),
                  const SizedBox(width: 12),
                  Expanded(child: Text(c.name, style: heading)),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(),
              const SizedBox(height: 14),
              if (c.phone.isEmpty && c.email.isEmpty && c.notes.isEmpty)
                const Text(
                  'No contact details yet',
                  style: TextStyle(color: muted),
                ),
              for (final (icon, text) in [
                (LucideIcons.phone, c.phone),
                (LucideIcons.mail, c.email),
                (LucideIcons.notebookText, c.notes),
              ])
                if (text.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(icon, size: 17, color: muted),
                        const SizedBox(width: 10),
                        Expanded(child: SelectableText(text)),
                      ],
                    ),
                  ),
              TextButton.icon(
                onPressed: () => editContact(context, c),
                icon: const Icon(LucideIcons.pencil, size: 16),
                label: const Text('Edit contact'),
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => book(context, c),
                  icon: const Icon(LucideIcons.plus, size: 18),
                  label: const Text('New shipment'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _Loyalty(customer),
      ],
    );
    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(title: const Text('Customer profile')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.all(wide ? 28 : 16),
                  sliver: SliverCrossAxisGroup(
                    slivers: [
                      if (wide) ...[
                        SliverCrossAxisExpanded(
                          flex: 4,
                          sliver: SliverToBoxAdapter(child: summary),
                        ),
                        const SliverConstrainedCrossAxis(
                          maxExtent: 20,
                          sliver: SliverToBoxAdapter(child: SizedBox.shrink()),
                        ),
                      ],
                      SliverCrossAxisExpanded(
                        flex: 7,
                        sliver: SliverMainAxisGroup(
                          slivers: [
                            if (!wide)
                              SliverToBoxAdapter(
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 16),
                                  child: summary,
                                ),
                              ),
                            SliverToBoxAdapter(
                              child: Panel(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Shipment history',
                                      style: heading,
                                    ),
                                    DateFilters(
                                      dates: dates,
                                      onChanged: (value) =>
                                          setState(() => dates = value),
                                    ),
                                    Wrap(
                                      spacing: 16,
                                      runSpacing: 6,
                                      children: [
                                        Text(
                                          '${period.records.length} total',
                                          style: labelStyle,
                                        ),
                                        Text(
                                          '${period.open} open',
                                          style: const TextStyle(
                                            color: blue,
                                            fontWeight: semi,
                                          ),
                                        ),
                                        Text(
                                          '${period.delivered} delivered',
                                          style: const TextStyle(
                                            color: Color(0xff07845b),
                                            fontWeight: semi,
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (period.records.isEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 20),
                                        child: Text(
                                          dates.active
                                              ? 'No shipments updated in this period.'
                                              : 'No shipments recorded yet.',
                                          style: const TextStyle(color: muted),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            SliverList.builder(
                              itemCount: period.records.length,
                              itemBuilder: (context, i) {
                                final s = period.records[i], cargo = s.cargo;
                                final role = customer.sent(s)
                                    ? (customer.received(s)
                                          ? 'Sent & received'
                                          : 'Sent')
                                    : 'Received';
                                final points = customer.credit(s);
                                return Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Material(
                                    color: Colors.white,
                                    borderRadius: radius,
                                    clipBehavior: Clip.antiAlias,
                                    child: InkWell(
                                      onTap: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => Details(id: s.id),
                                        ),
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.all(16),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    cargo.awb,
                                                    style: labelStyle,
                                                  ),
                                                ),
                                                BadgeLabel(s.stage),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              '$role · ${cargo.origin} → ${cargo.destination}',
                                              style: labelStyle,
                                            ),
                                            const SizedBox(height: 8),
                                            Wrap(
                                              spacing: 14,
                                              runSpacing: 6,
                                              children: [
                                                Text(
                                                  DateFormat.yMMMd().format(
                                                    s.updated.toLocal(),
                                                  ),
                                                  style: const TextStyle(
                                                    color: muted,
                                                  ),
                                                ),
                                                Text(
                                                  '${cargo.weight} kg',
                                                  style: const TextStyle(
                                                    color: muted,
                                                  ),
                                                ),
                                                if (points > 0)
                                                  Text(
                                                    '+$points pts',
                                                    style: const TextStyle(
                                                      color: blue,
                                                      fontWeight: bold,
                                                    ),
                                                  ),
                                              ],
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
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Loyalty extends StatelessWidget {
  const _Loyalty(this.customer);
  final Customer customer;
  @override
  Widget build(BuildContext context) {
    final next = customer.tier.next;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 8,
            children: [
              const Text('Lifetime loyalty', style: heading),
              TierBadge(customer.tier),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            '${customer.points} points',
            style: heading.copyWith(fontSize: 28, color: blue),
          ),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: next == null ? 1 : customer.points / next.minimum,
            minHeight: 7,
            borderRadius: radius,
            backgroundColor: canvas,
          ),
          const SizedBox(height: 10),
          Text(
            next == null
                ? 'Highest tier reached'
                : '${next.minimum - customer.points} points to ${next.label}',
            style: labelStyle,
          ),
          const SizedBox(height: 14),
          const Text(
            'Each delivered outbound shipment earns ${Customer.pointsPerDelivery} points.',
            style: TextStyle(color: muted, height: 1.5),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 6,
            children: [
              for (final tier in Tier.values)
                Text(
                  '${tier.label} ${tier.minimum}+',
                  style: const TextStyle(fontSize: 12, color: muted),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
