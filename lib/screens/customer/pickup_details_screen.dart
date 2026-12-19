import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../models.dart';
import '../../psgc.dart';
import '../../widgets.dart';
import 'payment_confirmation_screens.dart';

class PickupDetailsScreen extends StatefulWidget {
  const PickupDetailsScreen({super.key});

  @override
  State<PickupDetailsScreen> createState() => _PickupDetailsScreenState();
}

class _PickupDetailsScreenState extends State<PickupDetailsScreen> {
  final _psgc = PsgcService();
  List<PsgcItem> _provinces = [];
  List<PsgcItem> _cities = [];
  List<PsgcItem> _barangays = [];
  PsgcItem? _province;
  PsgcItem? _city;
  PsgcItem? _barangay;
  bool _loading = true;
  bool _manual = false;

  final _street = TextEditingController();
  final _provinceText = TextEditingController();
  final _cityText = TextEditingController();
  final _barangayText = TextEditingController();
  final _note = TextEditingController();

  late DateTime _date;
  String _slot = AppState.timeSlots.first;
  bool _sameAddress = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    final n = context.read<AppState>().now;
    _date = DateTime(n.year, n.month, n.day).add(const Duration(days: 1));
    _loadProvinces();
  }

  @override
  void dispose() {
    for (final c in [_street, _provinceText, _cityText, _barangayText, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadProvinces() async {
    try {
      final list = await _psgc.provinces();
      if (!mounted) return;
      setState(() {
        _provinces = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _manual = true;
      });
    }
  }

  Future<void> _pickProvince(PsgcItem? p) async {
    if (p == null) return;
    setState(() {
      _province = p;
      _city = null;
      _barangay = null;
      _cities = [];
      _barangays = [];
    });
    try {
      final list = await _psgc.cities(p);
      if (!mounted) return;
      setState(() => _cities = list);
    } catch (_) {
      if (!mounted) return;
      setState(() => _manual = true);
    }
  }

  Future<void> _pickCity(PsgcItem? c) async {
    if (c == null) return;
    setState(() {
      _city = c;
      _barangay = null;
      _barangays = [];
    });
    try {
      final list = await _psgc.barangays(c);
      if (!mounted) return;
      setState(() => _barangays = list);
    } catch (_) {
      if (!mounted) return;
      setState(() => _manual = true);
    }
  }

  Future<void> _pickDate() async {
    final n = context.read<AppState>().now;
    final today = DateTime(n.year, n.month, n.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: today,
      lastDate: today.add(const Duration(days: 30)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Widget _menu({
    required Key key,
    required String label,
    required List<PsgcItem> items,
    required ValueChanged<PsgcItem?> onSelected,
    bool enabled = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: LayoutBuilder(
        builder: (context, c) => DropdownMenu<PsgcItem>(
          key: key,
          width: c.maxWidth,
          label: Text(label),
          enabled: enabled,
          enableFilter: true,
          requestFocusOnTap: true,
          menuHeight: 260,
          dropdownMenuEntries: [
            for (final i in items)
              DropdownMenuEntry<PsgcItem>(value: i, label: i.name),
          ],
          onSelected: onSelected,
        ),
      ),
    );
  }

  /// Lets the customer pick rider service or shop drop-off. Branches without
  /// delivery only offer drop-off, and say so.
  Widget _handling(AppState state, Branch branch, ColorScheme scheme) {
    if (!branch.offersDelivery) {
      return AppCard(
        color: scheme.primaryContainer,
        child: Row(
          children: [
            Icon(Icons.storefront_outlined, color: scheme.onPrimaryContainer),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                '${branch.name} does not offer delivery. Drop your laundry at ${branch.address} and collect it when it is ready.',
                style: TextStyle(color: scheme.onPrimaryContainer),
              ),
            ),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle('How should we handle your laundry?'),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment<bool>(
                value: true,
                icon: Icon(Icons.delivery_dining),
                label: Text('Rider service'),
              ),
              ButtonSegment<bool>(
                value: false,
                icon: Icon(Icons.storefront_outlined),
                label: Text('I will drop off'),
              ),
            ],
            selected: {state.cartDelivery},
            onSelectionChanged: (v) => state.setCartDelivery(v.first),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          state.cartDelivery
              ? 'A rider collects your laundry and brings it back. A delivery fee of ${money(AppState.deliveryFee)} applies.'
              : 'Bring your laundry to ${branch.address} and collect it when it is ready. No delivery fee.',
          style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
        ),
      ],
    );
  }

  Widget _textField(TextEditingController c, String label, {int lines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: c,
        maxLines: lines,
        decoration: InputDecoration(labelText: label),
      ),
    );
  }

  void _continue() {
    // Drop-off orders need no address: the customer brings the laundry in.
    if (!context.read<AppState>().cartDelivery) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PaymentScreen(
            draft: PickupDraft(
              address: '',
              date: _date,
              slot: _slot,
              note: _note.text,
            ),
          ),
        ),
      );
      return;
    }
    if (_street.text.trim().isEmpty) {
      setState(() => _error = 'Enter your street and house number.');
      return;
    }
    final String area;
    if (_manual) {
      if (_provinceText.text.trim().isEmpty ||
          _cityText.text.trim().isEmpty ||
          _barangayText.text.trim().isEmpty) {
        setState(() => _error = 'Enter your province, city, and barangay.');
        return;
      }
      area =
          'Brgy. ${_barangayText.text.trim()}, ${_cityText.text.trim()}, ${_provinceText.text.trim()}';
    } else {
      final p = _province;
      final c = _city;
      final b = _barangay;
      if (p == null || c == null || b == null) {
        setState(() => _error = 'Select your province, city, and barangay.');
        return;
      }
      area = 'Brgy. ${b.name}, ${c.name}, ${p.name}';
    }
    setState(() => _error = null);
    final draft = PickupDraft(
      address: '${_street.text.trim()}, $area',
      date: _date,
      slot: _slot,
      note: _note.text,
    );
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => PaymentScreen(draft: draft)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final byRider = state.cartDelivery;
    final branch = state.cartBranch;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              byRider ? 'Book pickup' : 'Book drop-off',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            Text(
              'Step 1 of 2: Pickup details',
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Row(
            children: [
              Expanded(child: LinearProgressIndicator(value: 1, minHeight: 4)),
              SizedBox(width: 10),
              Expanded(child: LinearProgressIndicator(value: 0, minHeight: 4)),
            ],
          ),
          if (branch != null) _handling(state, branch, scheme),
          if (byRider) ...[
          const SectionTitle('Pickup address'),
          if (_loading)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: LinearProgressIndicator(),
            ),
          if (_manual) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                'The address list could not be loaded. Please type your address.',
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontSize: 13,
                ),
              ),
            ),
            _textField(_provinceText, 'Province'),
            _textField(_cityText, 'City / Municipality'),
            _textField(_barangayText, 'Barangay'),
          ] else ...[
            _menu(
              key: const ValueKey('province'),
              label: 'Province',
              items: _provinces,
              onSelected: _pickProvince,
              enabled: !_loading,
            ),
            _menu(
              key: ValueKey('city-${_province?.code}'),
              label: 'City / Municipality',
              items: _cities,
              onSelected: _pickCity,
              enabled: _province != null,
            ),
            _menu(
              key: ValueKey('brgy-${_city?.code}'),
              label: 'Barangay',
              items: _barangays,
              onSelected: (b) => setState(() => _barangay = b),
              enabled: _city != null,
            ),
          ],
          _textField(_street, 'Street / House no.'),
          ],
          SectionTitle(byRider ? 'Pickup schedule' : 'Drop-off schedule'),
          BigButton(
            label: '${byRider ? 'Pickup' : 'Drop-off'} date: ${shortDate(_date)}',
            outlined: true,
            icon: Icons.calendar_today,
            onPressed: _pickDate,
          ),
          const SizedBox(height: 12),
          Text('Time slot', style: TextStyle(color: scheme.onSurfaceVariant)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: [
              for (final s in AppState.timeSlots)
                ChoiceChip(
                  label: Text(s),
                  selected: _slot == s,
                  onSelected: (_) => setState(() => _slot = s),
                ),
            ],
          ),
          const SizedBox(height: 14),
          _textField(
            _note,
            byRider ? 'Note to rider (optional)' : 'Note to the shop (optional)',
            lines: 2,
          ),
          if (byRider)
            CheckboxListTile(
              value: _sameAddress,
              onChanged: (v) => setState(() => _sameAddress = v ?? true),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
              title: const Text('Deliver back to the same address'),
            ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                _error!,
                style: TextStyle(color: scheme.error),
              ),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          decoration: BoxDecoration(
            color: scheme.surface,
            border: Border(top: BorderSide(color: scheme.outline)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Subtotal',
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      money(state.cartSubtotal),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 190,
                child: BigButton(
                  label: 'Continue to payment',
                  onPressed: _continue,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}