import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'app_state.dart';
import 'models.dart';
import 'theme.dart';

void showMsg(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

/// Full-width button. Always place it where the width is bounded.
class BigButton extends StatelessWidget {
  const BigButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.outlined = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool outlined;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      label,
      style: const TextStyle(fontWeight: FontWeight.w600),
    );
    final Widget button;
    if (outlined) {
      button = icon == null
          ? OutlinedButton(onPressed: onPressed, child: text)
          : OutlinedButton.icon(
              onPressed: onPressed,
              icon: Icon(icon),
              label: text,
            );
    } else {
      button = icon == null
          ? FilledButton(onPressed: onPressed, child: text)
          : FilledButton.icon(
              onPressed: onPressed,
              icon: Icon(icon),
              label: text,
            );
    }
    return SizedBox(width: double.infinity, height: 48, child: button);
  }
}

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(14),
    this.color,
    this.selected = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final Color? color;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      color: color ?? scheme.surface,
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected ? scheme.primary : scheme.outline,
          width: selected ? 1.8 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class InfoRow extends StatelessWidget {
  const InfoRow(this.label, this.value, {super.key, this.bold = false});
  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = TextStyle(
      fontWeight: bold ? FontWeight.w700 : FontWeight.normal,
      fontSize: bold ? 16 : 14,
      color: bold ? scheme.onSurface : scheme.onSurfaceVariant,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label, style: style)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              style: style.copyWith(color: scheme.onSurface),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});
  final OrderStatus status;

  Color _color(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = context.appColors;
    return switch (status) {
      OrderStatus.placed => scheme.onSurfaceVariant,
      OrderStatus.pickedUp => colors.info,
      OrderStatus.washing => scheme.primary,
      OrderStatus.ready => colors.warning,
      OrderStatus.outForDelivery => scheme.tertiary,
      OrderStatus.completed => colors.success,
    };
  }

  @override
  Widget build(BuildContext context) {
    final c = _color(context);
    return Semantics(
      label: 'Order status: ${status.label}',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: c.withAlpha(28),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          status.label,
          style: TextStyle(
            color: c,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class QtyStepper extends StatelessWidget {
  const QtyStepper({
    super.key,
    required this.qty,
    required this.onMinus,
    required this.onPlus,
  });
  final double qty;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    final text = qty == qty.roundToDouble()
        ? qty.toStringAsFixed(0)
        : qty.toStringAsFixed(1);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.outlined(
          tooltip: 'Decrease quantity',
          onPressed: qty > 0 ? onMinus : null,
          icon: const Icon(Icons.remove, size: 18),
          style: IconButton.styleFrom(
            minimumSize: const Size(42, 42),
            tapTargetSize: MaterialTapTargetSize.padded,
          ),
        ),
        SizedBox(
          width: 32,
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        IconButton.filledTonal(
          tooltip: 'Increase quantity',
          onPressed: onPlus,
          icon: const Icon(Icons.add, size: 18),
          style: IconButton.styleFrom(
            minimumSize: const Size(42, 42),
            tapTargetSize: MaterialTapTargetSize.padded,
          ),
        ),
      ],
    );
  }
}

/// Vertical six-stage timeline used on the tracking pages.
class StatusTimeline extends StatelessWidget {
  const StatusTimeline({super.key, required this.order});
  final Order order;

  Widget _step(BuildContext context, int i, int cur, bool last) {
    final scheme = Theme.of(context).colorScheme;
    final s = OrderStatus.values[i];
    final reached = i <= cur;
    final entries = order.history.where((h) => h.status == s).toList();
    final sub = entries.isNotEmpty
        ? '${shortDate(entries.first.time)}, ${timeLabel(entries.first.time)}'
        : (i == cur ? 'In progress' : 'Waiting');
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Icon(
              i < cur
                  ? Icons.check_circle
                  : (i == cur
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked),
              size: 22,
              color: reached ? scheme.primary : scheme.outline,
            ),
            if (!last)
              Container(
                width: 2,
                height: 30,
                color: i < cur ? scheme.primary : scheme.outline,
              ),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.label,
                style: TextStyle(
                  fontWeight: reached ? FontWeight.w600 : FontWeight.normal,
                  color: reached ? scheme.onSurface : scheme.onSurfaceVariant,
                ),
              ),
              Text(
                sub,
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final cur = order.status == OrderStatus.completed
        ? OrderStatus.values.length
        : order.status.index;
    return Column(
      children: [
        for (var i = 0; i < OrderStatus.values.length; i++)
          _step(context, i, cur, i == OrderStatus.values.length - 1),
      ],
    );
  }
}

class NotificationButton extends StatelessWidget {
  const NotificationButton({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final n = state.unreadCount;
    return IconButton(
      tooltip: 'Notifications',
      onPressed: () async {
        await showModalBottomSheet<void>(
          context: context,
          showDragHandle: true,
          builder: (_) => _NotificationSheet(items: state.myNotifications),
        );
        state.markNotificationsRead();
      },
      icon: Badge(
        isLabelVisible: n > 0,
        label: Text('$n'),
        child: const Icon(Icons.notifications_outlined),
      ),
    );
  }
}

class _NotificationSheet extends StatelessWidget {
  const _NotificationSheet({required this.items});
  final List<AppNotification> items;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 40),
        child: Text(
          'No notifications yet.',
          style: TextStyle(color: scheme.onSurfaceVariant),
        ),
      );
    }
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.6,
      ),
      child: ListView.separated(
        shrinkWrap: true,
        itemCount: items.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (_, i) {
          final parts = items[i].title.split('\n');
          return ListTile(
            leading: Icon(
              items[i].read
                  ? Icons.notifications_none
                  : Icons.notifications_active,
              color: items[i].read ? scheme.onSurfaceVariant : scheme.primary,
            ),
            title: Text(
              parts.first,
              style: TextStyle(
                fontWeight: items[i].read ? FontWeight.normal : FontWeight.w700,
              ),
            ),
            subtitle: Text(
              '${parts.length > 1 ? '${parts[1]}\n' : ''}${shortDate(items[i].time)}, ${timeLabel(items[i].time)}',
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
            isThreeLine: parts.length > 1,
          );
        },
      ),
    );
  }
}

/// Asks for one line of text. Returns null when cancelled.
Future<String?> promptText(
  BuildContext context, {
  required String title,
  required String label,
  String initial = '',
  bool number = false,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _PromptDialog(
      title: title,
      label: label,
      initial: initial,
      number: number,
    ),
  );
}

class _PromptDialog extends StatefulWidget {
  const _PromptDialog({
    required this.title,
    required this.label,
    required this.initial,
    required this.number,
  });
  final String title;
  final String label;
  final String initial;
  final bool number;

  @override
  State<_PromptDialog> createState() => _PromptDialogState();
}

class _PromptDialogState extends State<_PromptDialog> {
  late final TextEditingController _c = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _c,
        autofocus: true,
        keyboardType: widget.number
            ? const TextInputType.numberWithOptions(decimal: true)
            : TextInputType.text,
        decoration: InputDecoration(labelText: widget.label),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _c.text),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

/// Service photo from Cloudinary, or a placeholder icon when there is none.
class ServiceImage extends StatelessWidget {
  const ServiceImage({super.key, required this.service, this.size = 52});
  final Service service;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final url = service.imageUrl;
    final placeholder = Container(
      width: size,
      height: size,
      color: scheme.primaryContainer,
      child: Icon(
        service.unit == PriceUnit.kg
            ? Icons.scale_outlined
            : Icons.checkroom_outlined,
        color: scheme.primary,
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: size,
        height: size,
        child: url == null
            ? placeholder
            : Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => placeholder,
                loadingBuilder: (context, child, progress) =>
                    progress == null ? child : placeholder,
              ),
      ),
    );
  }
}