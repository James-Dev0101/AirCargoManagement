import 'package:intl/intl.dart';
import '../application/workspace.dart';

import '../domain/account.dart';
import '../domain/cargo.dart';
import 'common.dart';
import 'shipment_form.dart';
import 'details.dart';
import 'customers.dart';
import 'record_dates.dart';

class Dashboard extends ConsumerStatefulWidget {
  const Dashboard({super.key, required this.account, this.onExit});
  final Account account;
  final VoidCallback? onExit;
  @override
  ConsumerState<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends ConsumerState<Dashboard> {
  static const tabs = ['Dashboard', 'Shipments', 'Customers', 'Activity'];
  static const icons = [
    LucideIcons.layoutDashboard,
    LucideIcons.package,
    LucideIcons.users,
    LucideIcons.history,
  ];
  int page = 0;
  RecordDates dates = const RecordDates();
  final search = TextEditingController(), scroll = ScrollController();
  String filter = 'All';
  bool get demo => widget.onExit != null;
  @override
  void dispose() {
    search.dispose();
    scroll.dispose();
    super.dispose();
  }

  void go(int index, [String selected = 'All']) {
    setState(() {
      page = index;
      dates = const RecordDates();
      filter = selected;
      search.clear();
    });
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  void open(Shipment s) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => Details(id: s.id)),
  );
  Future<void> add() async {
    final result = await Navigator.push<Shipment>(
      context,
      MaterialPageRoute(builder: (_) => const ShipmentForm()),
    );
    if (result != null && mounted) {
      go(1);
      open(result);
    }
  }

  Future<void> exit() async {
    if (demo) {
      widget.onExit!();
      return;
    }
    try {
      await ref.read(authProvider).signOut();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ref.read(errorMessageProvider)(e))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final shipmentState = ref.watch(shipmentsProvider);
    final contacts = page == 2 ? ref.watch(contactsProvider) : null;
    final loading = shipmentState.isLoading || contacts?.isLoading == true;
    final error = shipmentState.error ?? contacts?.error;
    void reload() {
      ref.invalidate(shipmentsProvider);
      ref.invalidate(contactsProvider);
    }

    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 860;
    final edge = wide ? 38.0 : 16.0;
    final account = widget.account;
    final profile = PopupMenuButton<int>(
      tooltip: 'Account',
      onSelected: (_) => exit(),
      itemBuilder: (_) => [
        PopupMenuItem(
          enabled: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(account.name, style: labelStyle),
              Text(account.email),
              if (demo) const Text('Changes last until you exit.'),
            ],
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: 1,
          child: Row(
            children: [
              const Icon(LucideIcons.logOut, size: 17),
              const SizedBox(width: 10),
              Text(demo ? 'Exit demo' : 'Sign out'),
            ],
          ),
        ),
      ],
      child: Row(
        children: [
          if (demo) ...[
            const Text(
              'Demo',
              style: TextStyle(color: blue, fontWeight: semi),
            ),
            const SizedBox(width: 10),
          ],
          CircleAvatar(
            radius: 18,
            backgroundColor: const Color(0xffe6edff),
            child: Text(
              account.name.characters.first.toUpperCase(),
              style: labelStyle.copyWith(color: blue),
            ),
          ),
          const SizedBox(width: 6),
          const Icon(LucideIcons.chevronDown, size: 16),
        ],
      ),
    );
    return Scaffold(
      backgroundColor: canvas,
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: page,
              onDestinationSelected: go,
              height: 68,
              backgroundColor: Colors.white,
              indicatorColor: const Color(0xffe4edff),
              destinations: [
                for (int i = 0; i < tabs.length; i++)
                  NavigationDestination(
                    icon: Icon(
                      icons[i],
                      size: 21,
                      color: i == page ? blue : muted,
                    ),
                    label: tabs[i],
                  ),
              ],
            ),
      body: Column(
        children: [
          ColoredBox(
            color: Colors.white,
            child: SafeArea(
              bottom: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1390),
                  child: Container(
                    height: wide ? 76 : 64,
                    padding: EdgeInsets.symmetric(horizontal: edge),
                    child: Row(
                      children: [
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Brand(size: wide ? 23 : 20),
                                if (wide) ...[
                                  const SizedBox(width: 44),
                                  for (int i = 0; i < tabs.length; i++)
                                    TextButton.icon(
                                      onPressed: () => go(i),
                                      style: TextButton.styleFrom(
                                        foregroundColor: i == page
                                            ? blue
                                            : muted,
                                        backgroundColor: i == page
                                            ? const Color(0xffeef3ff)
                                            : null,
                                        shape: const RoundedRectangleBorder(
                                          borderRadius: radius,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 15,
                                          vertical: 16,
                                        ),
                                      ),
                                      icon: Icon(icons[i], size: 17),
                                      label: Text(tabs[i]),
                                    ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Refresh',
                          onPressed: loading ? null : reload,
                          icon: const Icon(
                            LucideIcons.refreshCw,
                            size: 18,
                            color: muted,
                          ),
                        ),
                        SizedBox(width: wide ? 16 : 4),
                        profile,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const Divider(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                reload();
                try {
                  await Future.wait<Object>([
                    ref.read(shipmentsProvider.future),
                    if (page == 2) ref.read(contactsProvider.future),
                  ]);
                } catch (_) {
                  // The provider's error state renders the retry action below.
                }
              },
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1390),
                  child: CustomScrollView(
                    controller: scroll,
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          edge,
                          wide ? 34 : 22,
                          edge,
                          22,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      tabs[page],
                                      style: heading.copyWith(
                                        fontSize: wide ? 32 : 24,
                                        letterSpacing: -1,
                                      ),
                                    ),
                                    if (wide) ...[
                                      const SizedBox(height: 6),
                                      Text(
                                        demo
                                            ? 'Demo workspace · Changes are temporary'
                                            : DateFormat(
                                                'EEEE, MMMM d, y',
                                              ).format(DateTime.now()),
                                        style: const TextStyle(color: muted),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              FilledButton.icon(
                                onPressed:
                                    shipmentState.hasValue &&
                                        !loading &&
                                        error == null
                                    ? page == 2
                                          ? () => createCustomer(context)
                                          : add
                                    : null,
                                style: FilledButton.styleFrom(
                                  minimumSize: Size(0, wide ? 48 : 42),
                                  padding: EdgeInsets.symmetric(
                                    horizontal: wide ? 20 : 13,
                                  ),
                                ),
                                icon: const Icon(LucideIcons.plus, size: 19),
                                label: Text(
                                  wide
                                      ? page == 2
                                            ? 'New customer'
                                            : 'New shipment'
                                      : 'New',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (loading)
                        const SliverToBoxAdapter(
                          child: LinearProgressIndicator(),
                        ),
                      if (error != null)
                        SliverToBoxAdapter(
                          child: Center(
                            child: Column(
                              children: [
                                Text(ref.read(errorMessageProvider)(error)),
                                TextButton(
                                  onPressed: reload,
                                  child: const Text('Retry'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (shipmentState.value case final rows?) ...[
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(edge, 0, edge, 32),
                          sliver: SliverMainAxisGroup(
                            slivers: [
                              if (page == 0)
                                SliverToBoxAdapter(
                                  child: overview(rows, width),
                                ),
                              if (page == 1) ...list(rows, width),
                              if (page == 2 &&
                                  contacts!.hasValue &&
                                  error == null)
                                const CustomerDirectory(),
                              if (page == 3)
                                SliverToBoxAdapter(
                                  child: DateFilters(
                                    dates: dates,
                                    caption: 'Event date',
                                    onChanged: (value) =>
                                        setState(() => dates = value),
                                  ),
                                ),
                              if (page == 3) activity(rows),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget overview(List<Shipment> rows, double width) {
    final now = DateTime.now();
    final metrics = [
      ('All shipments', 'All', LucideIcons.package, rows.length, blue),
      (
        'In transit',
        'In transit',
        LucideIcons.plane,
        rows.where((s) => s.stage == Stage.inTransit).length,
        const Color(0xff6153cc),
      ),
      (
        'Delivered',
        'Delivered',
        LucideIcons.circleCheck,
        rows.where((s) => s.stage == Stage.delivered).length,
        const Color(0xff07845b),
      ),
      (
        'Overdue',
        'Overdue',
        LucideIcons.clock,
        rows.where((s) => s.overdue(now)).length,
        const Color(0xffd16624),
      ),
    ];
    final recent = Panel(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 8, 10),
            child: Row(
              children: [
                const Expanded(child: Text('Recent shipments', style: heading)),
                TextButton(
                  onPressed: () => go(1),
                  child: const Text('View all'),
                ),
              ],
            ),
          ),
          const Divider(),
          if (rows.isEmpty)
            empty(
              'No shipments yet',
              'Select New to record your first shipment.',
            ),
          for (final s in rows.take(6)) shipmentRow(s, width >= 760),
        ],
      ),
    );
    final events = timeline(rows);
    final updates = Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Latest activity', style: heading),
          const SizedBox(height: 12),
          if (events.isEmpty)
            const Text(
              'Shipment updates will appear here.',
              style: TextStyle(color: muted),
            ),
          for (final e in events.take(5)) eventRow(e),
          const Divider(),
          TextButton(
            onPressed: () => go(3),
            child: const Text('View all activity'),
          ),
        ],
      ),
    );
    return Column(
      children: [
        LayoutBuilder(
          builder: (_, box) {
            final count = width >= 860 ? 4 : 2;
            final space = width >= 860 ? 18.0 : 10.0;
            return Wrap(
              spacing: space,
              runSpacing: space,
              children: [
                for (final (title, selected, icon, value, color) in metrics)
                  SizedBox(
                    width: (box.maxWidth - (count - 1) * space) / count,
                    child: Material(
                      color: color == blue ? blue : Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                          color: color == blue ? blue : const Color(0xffe5eaf3),
                        ),
                      ),
                      child: InkWell(
                        onTap: () => go(1, selected),
                        borderRadius: BorderRadius.circular(16),
                        child: Padding(
                          padding: EdgeInsets.all(width >= 860 ? 20 : 13),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    icon,
                                    size: 19,
                                    color: color == blue ? Colors.white : color,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      title,
                                      style: TextStyle(
                                        color: color == blue
                                            ? Colors.white
                                            : muted,
                                        fontSize: width >= 860 ? 14 : 12,
                                        fontWeight: semi,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Text(
                                    '$value',
                                    style: heading.copyWith(
                                      color: color == blue ? Colors.white : ink,
                                      fontSize: width >= 860 ? 32 : 26,
                                    ),
                                  ),
                                  const Spacer(),
                                  if (color == blue)
                                    const Flexible(
                                      flex: 3,
                                      child: Flight(width: 120),
                                    )
                                  else
                                    const Icon(
                                      LucideIcons.arrowUpRight,
                                      color: muted,
                                      size: 16,
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 22),
        if (width >= 1080)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 2, child: recent),
              const SizedBox(width: 20),
              Expanded(child: updates),
            ],
          )
        else ...[
          recent,
          const SizedBox(height: 18),
          updates,
        ],
      ],
    );
  }

  List<Widget> list(List<Shipment> rows, double width) {
    final filtered = rows
        .where(
          (s) =>
              (filter == 'All' ||
                  s.stage.label == filter ||
                  filter == 'Overdue' && s.overdue(DateTime.now())) &&
              dates.includes(s.updated) &&
              s.cargo.matches(search.text),
        )
        .toList();
    return [
      SliverToBoxAdapter(
        child: Column(
          children: [
            TextField(
              controller: search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.white,
                prefixIcon: const Icon(LucideIcons.search, size: 18),
                hintText: 'Search AWB, route, flight or customer',
                suffixIcon: search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear',
                        icon: const Icon(LucideIcons.x),
                        onPressed: () => setState(search.clear),
                      ),
              ),
            ),
            DateFilters(
              dates: dates,
              onChanged: (value) => setState(() => dates = value),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 8,
                children: [
                  for (final label in [
                    'All',
                    ...Stage.values.map((e) => e.label),
                    'Overdue',
                  ])
                    ChoiceChip(
                      showCheckmark: false,
                      selectedColor: blue,
                      backgroundColor: Colors.white,
                      side: BorderSide(color: filter == label ? blue : line),
                      label: Text(
                        label,
                        style: TextStyle(
                          color: filter == label ? Colors.white : muted,
                        ),
                      ),
                      selected: filter == label,
                      onSelected: (_) => setState(() => filter = label),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (filtered.isEmpty)
              empty(
                'No shipments found',
                rows.isEmpty
                    ? 'Select New to create a shipment.'
                    : 'Try a different search or filter.',
              ),
          ],
        ),
      ),
      SliverList.builder(
        itemCount: filtered.length,
        itemBuilder: (_, i) => shipmentRow(filtered[i], width >= 760),
      ),
    ];
  }

  Widget empty(String title, String caption) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 16),
    child: Column(
      children: [
        const Icon(LucideIcons.packageOpen, size: 36, color: blue),
        const SizedBox(height: 16),
        Text(title, style: heading),
        const SizedBox(height: 6),
        Text(
          caption,
          textAlign: TextAlign.center,
          style: const TextStyle(color: muted),
        ),
      ],
    ),
  );

  Widget shipmentRow(Shipment s, bool wide) {
    final c = s.cargo;
    return Material(
      color: Colors.white,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => open(s),
        child: Container(
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: canvas, width: 2)),
          ),
          padding: EdgeInsets.symmetric(
            horizontal: wide ? 20 : 12,
            vertical: 17,
          ),
          child: Row(
            children: [
              if (wide) ...[
                const CircleAvatar(
                  backgroundColor: canvas,
                  child: Icon(LucideIcons.package, color: blue, size: 20),
                ),
                const SizedBox(width: 14),
              ],
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(c.awb, style: labelStyle),
                    const SizedBox(height: 5),
                    if (wide)
                      Text(
                        c.description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: muted, fontSize: 13),
                      )
                    else
                      route(c),
                    if (page == 1 && dates.active)
                      Text(
                        'Updated ${DateFormat.yMMMd().format(s.updated.toLocal())}',
                        style: const TextStyle(color: muted, fontSize: 12),
                      ),
                  ],
                ),
              ),
              if (wide) ...[
                Expanded(flex: 2, child: route(c)),
                Expanded(
                  flex: 2,
                  child: Text(
                    'ETA ${DateFormat('MMM d').format(c.eta)}',
                    style: TextStyle(
                      color: s.overdue(DateTime.now())
                          ? Colors.deepOrange
                          : muted,
                    ),
                  ),
                ),
              ],
              BadgeLabel(s.stage),
              const SizedBox(width: 8),
              const Icon(LucideIcons.chevronRight, color: muted, size: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget route(Cargo c) => Text(
    '${c.origin}  →  ${c.destination}',
    style: const TextStyle(fontWeight: semi, fontSize: 13),
  );
  List<(Shipment, Milestone)> timeline(List<Shipment> rows) => [
    for (final s in rows)
      for (final e in s.history) (s, e),
  ]..sort((a, b) => b.$2.time.compareTo(a.$2.time));
  Widget activity(List<Shipment> rows) {
    final events = timeline(
      rows,
    ).where((e) => dates.includes(e.$2.time)).toList();
    if (events.isEmpty) {
      return SliverToBoxAdapter(
        child: empty(
          dates.active ? 'No activity in this period' : 'No activity yet',
          dates.active
              ? 'Try different dates or reset the filter.'
              : 'Shipment updates will appear here.',
        ),
      );
    }
    return SliverList.builder(
      itemCount: events.length,
      itemBuilder: (_, i) => Material(
        color: Colors.white,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: eventRow(events[i]),
        ),
      ),
    );
  }

  Widget eventRow((Shipment, Milestone) item) {
    final (s, event) = item;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: () => open(s),
      leading: const Icon(LucideIcons.circleDot, color: blue, size: 18),
      title: Text('${s.cargo.awb} · ${event.stage.label}', style: labelStyle),
      subtitle: Text(
        DateFormat('MMM d, y · HH:mm').format(event.time),
        style: const TextStyle(color: muted, fontSize: 13),
      ),
    );
  }
}
