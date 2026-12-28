import 'package:intl/intl.dart';
import '../application/workspace.dart';
import '../domain/cargo.dart';
import '../domain/customers.dart';

import 'common.dart';

class ShipmentForm extends ConsumerStatefulWidget {
  const ShipmentForm({super.key, this.original, this.shipper});
  final Contact? shipper;
  final Shipment? original;
  @override
  ConsumerState<ShipmentForm> createState() => _ShipmentFormState();
}

class _ShipmentFormState extends ConsumerState<ShipmentForm> {
  final form = GlobalKey<FormState>();
  late final c = widget.original?.cargo;
  late DateTime eta = c?.eta ?? DateTime.now().add(const Duration(days: 1));
  late final fields = <String, TextEditingController>{
    for (final e in <String, String?>{
      'Air waybill': c?.awb,
      'Flight': c?.flight,
      'Origin': c?.origin,
      'Destination': c?.destination,
      'Shipper': c?.shipper ?? widget.shipper?.name,
      'Shipper phone': c?.shipperPhone ?? widget.shipper?.phone,
      'Shipper address': c?.shipperAddress,
      'Consignee': c?.consignee,
      'Contents': c?.description,
      'Pieces': c?.pieces.toString(),
      'Weight (kg)': c?.weight.toString(),
    }.entries)
      e.key: TextEditingController(text: e.value),
  };
  bool busy = false;
  String? error;
  String value(String key) => fields[key]!.text.trim();
  @override
  void dispose() {
    for (final controller in fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> save() async {
    if (busy || !form.currentState!.validate()) return;
    final cargo = Cargo(
      awb: normalizeAwb(value('Air waybill')),
      origin: value('Origin').toUpperCase(),
      destination: value('Destination').toUpperCase(),
      shipper: value('Shipper'),
      shipperPhone: value('Shipper phone'),
      shipperAddress: value('Shipper address'),
      consignee: value('Consignee'),
      description: value('Contents'),
      flight: value('Flight').toUpperCase(),
      pieces: int.parse(value('Pieces')),
      weight: double.parse(value('Weight (kg)')),
      eta: eta,
    );
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final saved = await ref
          .read(shipmentsProvider.notifier)
          .save(cargo, widget.original);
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

  String? validate(String label) {
    final text = value(label);
    if (text.isEmpty && label != 'Flight') return 'Required';
    switch (label) {
      case 'Air waybill':
        if (!RegExp(r'^\d{3}-?\d{8}$').hasMatch(text)) {
          return 'Use 123-12345678';
        }
      case 'Destination':
      case 'Origin':
        if (!RegExp(r'^[A-Za-z]{3}$').hasMatch(text)) {
          return 'Use a 3-letter code';
        }
        if (label == 'Destination' &&
            text.toUpperCase() == value('Origin').toUpperCase()) {
          return 'Choose another airport';
        }
      case 'Pieces':
        if (!RegExp(r'^\d{1,6}$').hasMatch(text) || int.parse(text) < 1) {
          return 'Use 1 to 999999';
        }
      case 'Weight (kg)':
        if (!RegExp(r'^\d{1,8}(\.\d{1,2})?$').hasMatch(text) ||
            double.parse(text) <= 0) {
          return 'Enter kg, e.g. 12.5';
        }
    }
    return null;
  }

  Future<void> pickCustomer(String label) async {
    var search = '';
    final result = await showDialog<Contact>(
      context: context,
      builder: (context) => AlertDialog(
        insetPadding: const EdgeInsets.all(16),
        title: Text('Choose ${label.toLowerCase()}'),
        content: SizedBox(
          width: 420,
          height: 360,
          child: Consumer(
            builder: (context, ref, child) {
              final customers = ref.watch(directoryProvider);
              final state = ref.watch(contactsProvider);
              if (state.isLoading) return const Center(child: Busy());
              if (state.hasError) {
                return Center(
                  child: TextButton(
                    onPressed: () => ref.invalidate(contactsProvider),
                    child: const Text('Retry loading customers'),
                  ),
                );
              }
              return StatefulBuilder(
                builder: (context, update) {
                  final list =
                      customers.values.where((c) => c.matches(search)).toList()
                        ..sort(
                          (a, b) => a.contact.key.compareTo(b.contact.key),
                        );
                  return Column(
                    children: [
                      TextField(
                        decoration: const InputDecoration(
                          hintText: 'Search customers',
                          prefixIcon: Icon(LucideIcons.search, size: 18),
                        ),
                        onChanged: (v) => update(() => search = v),
                      ),
                      Expanded(
                        child: list.isEmpty
                            ? const Center(child: Text('No customers found'))
                            : ListView.builder(
                                itemCount: list.length,
                                itemBuilder: (_, i) {
                                  final c = list[i].contact;
                                  return ListTile(
                                    title: Text(c.name),
                                    subtitle: c.phone.isEmpty
                                        ? null
                                        : Text(c.phone),
                                    onTap: () => Navigator.pop(context, c),
                                  );
                                },
                              ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (!mounted || result == null) return;
    if (label == 'Shipper') {
      final changed = customerKey(value(label)) != result.key;
      if (changed || value('Shipper phone').isEmpty) {
        fields['Shipper phone']!.text = result.phone;
      }
      if (changed && value(label).isNotEmpty) {
        fields['Shipper address']!.clear();
      }
    }
    fields[label]!.text = result.name;
  }

  Widget field(
    String label,
    String hint, {
    bool code = false,
    bool number = false,
    int max = 120,
  }) => FieldLabel(
    label,
    TextFormField(
      controller: fields[label],
      maxLength: max,
      validator: (_) => validate(label),
      textInputAction: TextInputAction.next,
      keyboardType: number
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      textCapitalization: code
          ? TextCapitalization.characters
          : TextCapitalization.words,
      decoration: InputDecoration(
        hintText: hint,
        counterText: '',
        suffixIcon: label == 'Shipper' || label == 'Consignee'
            ? IconButton(
                tooltip: 'Choose ${label.toLowerCase()}',
                onPressed: () => pickCustomer(label),
                icon: const Icon(LucideIcons.users, size: 18),
              )
            : null,
      ),
    ),
  );

  Widget pair(Widget a, Widget b) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: a),
      const SizedBox(width: 14),
      Expanded(child: b),
    ],
  );
  @override
  Widget build(BuildContext context) {
    const space = SizedBox(height: 18);
    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(title: Text(c == null ? 'New shipment' : 'Edit shipment')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Panel(
                child: Form(
                  key: form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('Route & schedule', style: heading),
                      space,
                      field(
                        'Air waybill',
                        '123-12345678',
                        max: 12,
                        number: true,
                      ),
                      space,
                      pair(
                        field('Origin', 'RGN', code: true, max: 3),
                        field('Destination', 'BKK', code: true, max: 3),
                      ),
                      space,
                      field(
                        'Flight',
                        'Flight number (optional)',
                        code: true,
                        max: 12,
                      ),
                      space,
                      FieldLabel(
                        'Estimated arrival',
                        OutlinedButton.icon(
                          onPressed: () async {
                            final date = await showDatePicker(
                              context: context,
                              initialDate: eta,
                              firstDate: DateTime(2000),
                              lastDate: DateTime(2100),
                            );
                            if (date != null && mounted) {
                              setState(() => eta = date);
                            }
                          },
                          icon: const Icon(LucideIcons.calendarDays, size: 18),
                          label: Text(DateFormat.yMMMd().format(eta)),
                        ),
                      ),
                      const SizedBox(height: 28),
                      const Text('Cargo details', style: heading),
                      space,
                      field('Shipper', 'Sender name or company'),
                      space,
                      FieldLabel(
                        'Shipper phone (optional)',
                        TextFormField(
                          controller: fields['Shipper phone'],
                          keyboardType: TextInputType.phone,
                          textInputAction: TextInputAction.next,
                          maxLength: 40,
                          decoration: const InputDecoration(
                            prefixIcon: Icon(LucideIcons.phone, size: 18),
                            hintText: 'Phone number with country code',
                            counterText: '',
                          ),
                        ),
                      ),
                      space,
                      FieldLabel(
                        'Shipper address (optional)',
                        TextFormField(
                          controller: fields['Shipper address'],
                          keyboardType: TextInputType.multiline,
                          textCapitalization: TextCapitalization.words,
                          minLines: 2,
                          maxLines: 4,
                          maxLength: 500,
                          decoration: const InputDecoration(
                            prefixIcon: Icon(LucideIcons.mapPin, size: 18),
                            hintText: 'Street, city, postal code and country',
                            counterText: '',
                          ),
                        ),
                      ),
                      space,
                      field('Consignee', 'Recipient name or company'),
                      space,
                      field('Contents', 'Description of goods', max: 180),
                      space,
                      pair(
                        field('Pieces', '1', number: true, max: 6),
                        field('Weight (kg)', '0.00', number: true, max: 11),
                      ),
                      space,
                      if (error != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Text(
                            error!,
                            style: TextStyle(color: Colors.red.shade800),
                          ),
                        ),
                      FilledButton(
                        onPressed: busy ? null : save,
                        child: busy
                            ? const Busy()
                            : Text(
                                c == null ? 'Create shipment' : 'Save changes',
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
