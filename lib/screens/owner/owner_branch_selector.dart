import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';

/// "All branches" plus every branch, shared by the dashboard and the report.
class BranchSelector extends StatelessWidget {
  const BranchSelector({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final branches = context.watch<AppState>().branches;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outline),
      ),
      child: DropdownButton<String?>(
        value: value,
        isExpanded: true,
        underline: const SizedBox.shrink(),
        items: [
          const DropdownMenuItem<String?>(
            value: null,
            child: Text('All branches'),
          ),
          for (final b in branches)
            DropdownMenuItem<String?>(value: b.id, child: Text(b.name)),
        ],
        onChanged: onChanged,
      ),
    );
  }
}