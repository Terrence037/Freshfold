import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../models.dart';
import '../../theme.dart';
import '../../widgets.dart';
import 'owner_branch_selector.dart';

class OwnerReportScreen extends StatefulWidget {
  const OwnerReportScreen({super.key, this.fixedBranchId});

  /// Set for a branch manager: the report is locked to that branch.
  final String? fixedBranchId;

  @override
  State<OwnerReportScreen> createState() => _OwnerReportScreenState();
}

class _OwnerReportScreenState extends State<OwnerReportScreen> {
  late DateTime _from;
  late DateTime _to;
  late String? _branchId = widget.fixedBranchId;

  @override
  void initState() {
    super.initState();
    final n = context.read<AppState>().now;
    _to = DateTime(n.year, n.month, n.day);
    _from = _to.subtract(const Duration(days: 6));
  }

  Future<void> _pick(bool isFrom) async {
    final now = context.read<AppState>().now;
    final picked = await showDatePicker(
      context: context,
      initialDate: isFrom ? _from : _to,
      firstDate: DateTime(2024),
      lastDate: DateTime(now.year, now.month, now.day),
    );
    if (picked == null) return;
    setState(() {
      if (isFrom) {
        _from = picked;
        if (_from.isAfter(_to)) _to = picked;
      } else {
        _to = picked;
        if (_to.isBefore(_from)) _from = picked;
      }
    });
  }

  Future<void> _copyCsv(List<DaySales> rows) async {
    final csv = context.read<AppState>().reportCsv(rows);
    await Clipboard.setData(ClipboardData(text: csv));
    if (!mounted) return;
    showMsg(context, 'Report copied as CSV. Paste it into a spreadsheet.');
  }

  Widget _cell(
    String text, {
    bool bold = false,
    TextAlign align = TextAlign.left,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Text(
        text,
        textAlign: align,
        style: TextStyle(
          fontWeight: bold ? FontWeight.w700 : FontWeight.normal,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final colors = context.appColors;
    final rows = state.salesReport(_from, _to, branchId: _branchId);
    final totalOrders = rows.fold<int>(0, (s, r) => s + r.orders);
    final totalSales = round2(rows.fold<double>(0, (s, r) => s + r.sales));

    return Scaffold(
      appBar: AppBar(title: const Text('Sales report')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pick(true),
                  icon: const Icon(Icons.calendar_today, size: 16),
                  label: Text('From ${shortDate(_from)}'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pick(false),
                  icon: const Icon(Icons.calendar_today, size: 16),
                  label: Text('To ${shortDate(_to)}'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (widget.fixedBranchId == null)
            BranchSelector(
              value: _branchId,
              onChanged: (v) => setState(() => _branchId = v),
            ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: AppCard(
                  color: colors.mintSurface,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total orders',
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        '$totalOrders',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppCard(
                  color: colors.mintSurface,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total sales',
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        money(totalSales),
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: scheme.outline),
            ),
            child: Table(
              columnWidths: const {
                0: FlexColumnWidth(2),
                1: FlexColumnWidth(1),
                2: FlexColumnWidth(1.4),
              },
              children: [
                TableRow(
                  decoration: BoxDecoration(color: colors.mintSoft),
                  children: [
                    _cell('Date', bold: true),
                    _cell('Orders', bold: true, align: TextAlign.right),
                    _cell('Sales', bold: true, align: TextAlign.right),
                  ],
                ),
                for (final r in rows)
                  TableRow(
                    children: [
                      _cell(shortDate(r.date)),
                      _cell('${r.orders}', align: TextAlign.right),
                      _cell(money(r.sales), align: TextAlign.right),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          BigButton(
            label: 'Copy report as CSV',
            outlined: true,
            icon: Icons.copy,
            onPressed: () => _copyCsv(rows),
          ),
        ],
      ),
    );
  }
}