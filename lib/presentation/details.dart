import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../application/workspace.dart';
import '../domain/cargo.dart';

import 'common.dart';
import 'shipment_form.dart';

class Details extends ConsumerStatefulWidget {
  const Details({super.key, required this.id});
  final String id;
  @override
  ConsumerState<Details> createState() => _DetailsState();
}

class _DetailsState extends ConsumerState<Details> {
  bool busy = false;
  Future<void> update(Shipment shipment, Stage target) async {
    final cancel = target == Stage.cancelled;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(cancel ? 'Cancel shipment?' : 'Update status?'),
        content: Text(
          'Mark ${shipment.cargo.awb} as ${target.label.toLowerCase()}? This can’t be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Go back'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => busy = true);
    try {
      await ref.read(shipmentsProvider.notifier).advance(shipment, target);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ref.read(errorMessageProvider)(e))),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget info(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Text(label, style: const TextStyle(color: muted)),
        ),
        Expanded(
          flex: 3,
          child: Text(value, style: labelStyle, textAlign: TextAlign.right),
        ),
      ],
    ),
  );
  @override
  Widget build(BuildContext context) {
    final s = ref
        .watch(shipmentsProvider)
        .value
        ?.where((e) => e.id == widget.id)
        .firstOrNull;
    if (s == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Shipment unavailable.')),
      );
    }
    final c = s.cargo;
    final progress = s.stage.next;
    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        title: const Text('Shipment details'),
        actions: [
          if (!s.stage.closed)
            TextButton.icon(
              onPressed: busy
                  ? null
                  : () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ShipmentForm(original: s),
                      ),
                    ),
              icon: const Icon(LucideIcons.pencil, size: 16),
              label: const Text('Edit'),
            ),
          const SizedBox(width: 10),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xff103cc6), blue],
                      ),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              c.awb,
                              style: heading.copyWith(color: Colors.white),
                            ),
                            IconButton(
                              tooltip: 'Copy air waybill',
                              onPressed: () async {
                                await Clipboard.setData(
                                  ClipboardData(text: c.awb),
                                );
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Air waybill copied'),
                                    ),
                                  );
                                }
                              },
                              icon: const Icon(
                                LucideIcons.copy,
                                size: 16,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              c.origin,
                              style: heading.copyWith(
                                fontSize: 29,
                                color: Colors.white,
                              ),
                            ),
                            const Flexible(
                              child: Padding(
                                padding: EdgeInsets.symmetric(horizontal: 12),
                                child: Flight(width: 180),
                              ),
                            ),
                            Text(
                              c.destination,
                              style: heading.copyWith(
                                fontSize: 29,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'ETA · ${DateFormat.yMMMd().format(c.eta)}${s.overdue(DateTime.now()) ? ' · Overdue' : ''}',
                          style: const TextStyle(color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            const Text('Tracking history', style: heading),
                            BadgeLabel(s.stage),
                          ],
                        ),
                        const SizedBox(height: 12),
                        for (final e in s.history.reversed)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(
                              LucideIcons.circleCheck,
                              color: blue,
                              size: 22,
                            ),
                            title: Text(e.stage.label, style: labelStyle),
                            subtitle: Text(
                              DateFormat('MMM d, y · HH:mm').format(e.time),
                              style: const TextStyle(color: muted),
                            ),
                          ),
                        if (progress != null) ...[
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: busy ? null : () => update(s, progress),
                            child: busy
                                ? const Busy()
                                : Text(
                                    'Mark as ${progress.label.toLowerCase()}',
                                  ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Cargo details', style: heading),
                        const SizedBox(height: 12),
                        info('Shipper', c.shipper),
                        if (c.shipperPhone.isNotEmpty)
                          info('Shipper phone', c.shipperPhone),
                        if (c.shipperAddress.isNotEmpty)
                          info('Shipper address', c.shipperAddress),
                        info('Consignee', c.consignee),
                        info('Contents', c.description),
                        info(
                          'Flight',
                          c.flight.isEmpty ? 'Unassigned' : c.flight,
                        ),
                        info('Pieces', c.pieces.toString()),
                        info(
                          'Weight',
                          '${NumberFormat('#,##0.##').format(c.weight)} kg',
                        ),
                      ],
                    ),
                  ),
                  if (s.stage.cancellable)
                    TextButton(
                      onPressed: busy ? null : () => update(s, Stage.cancelled),
                      child: Text(
                        'Cancel shipment',
                        style: TextStyle(color: Colors.red.shade800),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
