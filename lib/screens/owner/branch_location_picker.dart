import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../location_service.dart';
import '../../models.dart';
import '../../widgets.dart';
import '../../widgets/fresh_map.dart';

/// Lets an owner or manager place a branch on the map by tapping it, or by
/// using the device position. Setting a location is optional.
class BranchLocationPicker extends StatefulWidget {
  const BranchLocationPicker({super.key, required this.branch});
  final Branch branch;

  @override
  State<BranchLocationPicker> createState() => _BranchLocationPickerState();
}

class _BranchLocationPickerState extends State<BranchLocationPicker> {
  late double? _lat = widget.branch.lat;
  late double? _lng = widget.branch.lng;
  bool _busy = false;
  String? _error;

  Future<void> _useMyLocation() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final r = await currentLocation();
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (r.ok) {
        _lat = r.lat;
        _lng = r.lng;
      } else {
        _error = r.error;
      }
    });
  }

  Future<void> _save() async {
    final lat = _lat;
    final lng = _lng;
    if (lat == null || lng == null) return;
    final ok = await context.read<AppState>().setBranchLocation(
      widget.branch,
      lat,
      lng,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
      showMsg(context, 'Map location saved.');
    } else {
      setState(() => _error = 'The location could not be saved.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final lat = _lat;
    final lng = _lng;
    return Scaffold(
      appBar: AppBar(title: Text('Locate ${widget.branch.name}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Tap the map where the shop is, or use your current position.',
          ),
          const SizedBox(height: 12),
          FreshMap(
            // A new key rebuilds the map so it re-centres on the new pin.
            key: ValueKey('$lat,$lng'),
            height: 340,
            semanticLabel: 'Map. Tap to place the branch.',
            pins: [
              if (lat != null && lng != null)
                MapPin(lat: lat, lng: lng, label: widget.branch.name),
            ],
            onTap: (a, b) => setState(() {
              _lat = a;
              _lng = b;
            }),
          ),
          const SizedBox(height: 12),
          if (_error != null) ...[
            ErrorBanner(_error!),
            const SizedBox(height: 12),
          ],
          BigButton(
            label: 'Use my current location',
            outlined: true,
            icon: Icons.my_location,
            busy: _busy,
            onPressed: _useMyLocation,
          ),
          const SizedBox(height: 10),
          BigButton(
            label: 'Save location',
            icon: Icons.check,
            onPressed: lat == null ? null : _save,
          ),
        ],
      ),
    );
  }
}
