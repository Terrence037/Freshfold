import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../models.dart';
import '../../theme.dart';
import '../../widgets.dart';
import 'customer_orders_screen.dart';

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key, required this.draft});
  final PickupDraft draft;

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  String _method = AppState.paymentMethods.first;
  bool _agree = false;
  bool _busy = false;

  static const _hints = {
    'E-wallet': 'Pay now using your e-wallet',
    'Credit / debit card': 'Pay now by card',
    'Cash on delivery': 'Pay when your laundry is delivered or collected',
  };

  Future<void> _confirm() async {
    if (!_agree) {
      showMsg(context, 'Please agree to the service terms first.');
      return;
    }
    setState(() => _busy = true);
    final state = context.read<AppState>();
    try {
      final order = await state.placeOrder(
        address: widget.draft.address,
        date: widget.draft.date,
        slot: widget.draft.slot,
        payment: _method,
        note: widget.draft.note,
      );
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => ConfirmationScreen(orderId: order.id),
        ),
        (route) => route.isFirst,
      );
    } on StateError catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      showMsg(context, e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      showMsg(context, 'Something went wrong. Please try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final colors = context.appColors;
    final d = widget.draft;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Payment',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            Text(
              'Step 2 of 2: Payment and summary',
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
              Expanded(child: LinearProgressIndicator(value: 1, minHeight: 4)),
            ],
          ),
          const SectionTitle('Payment method'),
          for (final m in AppState.paymentMethods)
            AppCard(
              selected: _method == m,
              onTap: () => setState(() => _method = m),
              child: Row(
                children: [
                  Icon(
                    _method == m
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: _method == m
                        ? scheme.primary
                        : scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          m,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          _hints[m] ?? '',
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          Text(
            'Payments are simulated in this prototype. No money is charged.',
            style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
          ),
          const SectionTitle('Order summary'),
          AppCard(
            color: colors.mintSurface,
            child: Column(
              children: [
                for (final l in state.cartLines)
                  InfoRow(
                    '${l.name} (${qtyLabel(l.qty, l.unit)})',
                    money(l.amount),
                  ),
                if (state.cartDelivery)
                  InfoRow('Pickup and delivery fee', money(state.cartFee)),
                const Divider(),
                InfoRow('Total', money(state.cartTotal), bold: true),
                const SizedBox(height: 6),
                InfoRow(
                  'Handling',
                  state.cartDelivery
                      ? 'Rider pick-up and delivery'
                      : 'Drop-off and collect at the shop',
                ),
                InfoRow(
                  state.cartDelivery ? 'Pickup' : 'Drop-off',
                  '${shortDate(d.date)}, ${d.slot}',
                ),
                InfoRow(
                  state.cartDelivery ? 'Address' : 'Branch',
                  state.cartDelivery
                      ? d.address
                      : (state.cartBranch?.address ?? ''),
                ),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Final price is confirmed after the laundry is weighed.',
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
          CheckboxListTile(
            value: _agree,
            onChanged: (v) => setState(() => _agree = v ?? false),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            title: const Text('I agree to the service terms'),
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
                      'Total to pay',
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      money(state.cartTotal),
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
                width: 170,
                child: BigButton(
                  label: _busy ? 'Placing order...' : 'Confirm and pay',
                  busy: _busy,
                  onPressed: _confirm,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ConfirmationScreen extends StatelessWidget {
  const ConfirmationScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context) {
    final order = context.watch<AppState>().orderById(orderId);
    final scheme = Theme.of(context).colorScheme;
    if (order == null) {
      return const Scaffold(body: Center(child: Text('Order not found.')));
    }
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.elasticOut,
                    builder: (context, v, child) =>
                        Transform.scale(scale: v, child: child),
                    child: Icon(
                      Icons.check_circle,
                      size: 110,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Order placed!',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    'Order #${order.id}',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 20),
                  AppCard(
                    child: Column(
                      children: [
                        InfoRow('Service', order.summary),
                        InfoRow(
                          order.delivery ? 'Pickup' : 'Drop-off',
                          '${shortDate(order.pickupDate)}, ${order.slot}',
                        ),
                        InfoRow(
                          'Payment',
                          order.paid
                              ? '${order.payment} (paid)'
                              : order.payment,
                        ),
                        const Divider(),
                        InfoRow('Total', money(order.total), bold: true),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  BigButton(
                    label: 'Track order',
                    onPressed: () => Navigator.of(context).pushReplacement(
                      MaterialPageRoute<void>(
                        builder: (_) => OrderTrackingScreen(orderId: order.id),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  BigButton(
                    label: 'Back to home',
                    outlined: true,
                    onPressed: () =>
                        Navigator.of(context).popUntil((r) => r.isFirst),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    order.delivery
                        ? "You'll get a notification once your laundry has been picked up."
                        : "You'll get a notification once the shop has received your laundry.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 13,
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