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
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool outlined;
  final IconData? icon;

  /// Shows a progress indicator and ignores taps while work is in progress,
  /// so the person always sees that something is happening.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      label,
      style: const TextStyle(fontWeight: FontWeight.w700),
    );
    final VoidCallback? action = busy ? null : onPressed;
    final Widget? leading = busy
        ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2.4),
          )
        : (icon == null ? null : Icon(icon));
    final Widget button;
    if (outlined) {
      button = leading == null
          ? OutlinedButton(onPressed: action, child: text)
          : OutlinedButton.icon(
              onPressed: action,
              icon: leading,
              label: text,
            );
    } else {
      button = leading == null
          ? FilledButton(onPressed: action, child: text)
          : FilledButton.icon(
              onPressed: action,
              icon: leading,
              label: text,
            );
    }
    return SizedBox(width: double.infinity, height: 52, child: button);
  }
}

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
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
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: selected ? scheme.primary : scheme.outline,
          width: selected ? 2 : 1,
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
  const StatusChip(this.status, {super.key, this.delivery = true});
  final OrderStatus status;

  /// False for orders the customer drops off and collects themselves, which
  /// changes the wording of some stages.
  final bool delivery;

  IconData get _icon => switch (status) {
    OrderStatus.placed => Icons.schedule,
    OrderStatus.pickedUp => Icons.inventory_2_outlined,
    OrderStatus.washing => Icons.local_laundry_service_outlined,
    OrderStatus.ready => Icons.check_circle_outline,
    OrderStatus.outForDelivery => Icons.delivery_dining,
    OrderStatus.completed => Icons.task_alt,
  };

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
    final text = status.labelFor(delivery);
    return Semantics(
      label: 'Order status: $text',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: c.withAlpha(30),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // The icon means the status is not shown by colour alone.
            Icon(_icon, size: 14, color: c),
            const SizedBox(width: 5),
            Text(
              text,
              style: TextStyle(
                color: c,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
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
    final s = order.stages[i];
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
                s.labelFor(order.delivery),
                style: TextStyle(
                  fontWeight: reached ? FontWeight.w700 : FontWeight.normal,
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
    final stages = order.stages;
    final cur = order.status == OrderStatus.completed
        ? stages.length
        : stages.indexOf(order.status);
    return Column(
      children: [
        for (var i = 0; i < stages.length; i++)
          _step(context, i, cur, i == stages.length - 1),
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
      return const Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, 32),
        child: EmptyState(
          icon: Icons.notifications_none,
          title: 'You are all caught up',
          message: 'New order updates will show up here.',
          compact: true,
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

// ---------------------------------------------------------------------------
// Shared building blocks used across the owner, manager, employee and
// customer screens, so the whole app behaves and looks the same.
// ---------------------------------------------------------------------------

/// Gradient banner at the top of a screen: where the person is and the one
/// thing that matters most right now.
class HeroHeader extends StatelessWidget {
  const HeroHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.trailing,
    this.child,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget? trailing;

  /// Extra content below the title, such as a key figure or a button.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    const onHero = Colors.white;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: colors.heroGradient,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(40),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: onHero),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: onHero,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (subtitle != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          subtitle!,
                          style: TextStyle(
                            color: Colors.white.withAlpha(235),
                            fontSize: 14,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
          if (child != null) ...[const SizedBox(height: 16), child!],
        ],
      ),
    );
  }
}

/// Friendly message for a list with nothing in it yet. It says what the
/// screen is for and what to do next.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
    this.compact = false,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: EdgeInsets.all(compact ? 8 : 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 34, color: scheme.onPrimaryContainer),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            if (message != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  message!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              ),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}

/// Small labelled pill, for example "Delivery" or "Hand wash". It always
/// carries a text label, so it never relies on colour alone.
class InfoBadge extends StatelessWidget {
  const InfoBadge(this.label, {super.key, this.icon, this.on = true});

  final String label;
  final IconData? icon;

  /// When false the badge looks muted, to show something is switched off.
  final bool on;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = on ? scheme.onPrimaryContainer : scheme.onSurfaceVariant;
    final bg = on ? scheme.primaryContainer : scheme.surfaceContainerHighest;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Big number with a caption, for dashboards.
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: onTap != null,
      label: '$label: $value',
      child: AppCard(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: scheme.primary),
            const SizedBox(height: 10),
            Text(
              value,
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
            ),
            Text(label, style: TextStyle(color: scheme.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}

/// Asks the person to confirm something they cannot easily undo. Returns
/// true only when they choose the confirm button.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  String cancelLabel = 'Cancel',
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(cancelLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Switch with a title and a plain-language explanation of what it changes.
class OptionSwitch extends StatelessWidget {
  const OptionSwitch({
    super.key,
    required this.title,
    required this.description,
    required this.value,
    required this.onChanged,
    this.icon,
  });

  final String title;
  final String description;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      value: value,
      onChanged: onChanged,
      secondary: icon == null ? null : Icon(icon, color: scheme.primary),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(
        description,
        style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
      ),
    );
  }
}

/// Makes icon buttons inside a [HeroHeader] white so they stay readable on
/// the gradient.
class OnHero extends StatelessWidget {
  const OnHero({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(
        iconButtonTheme: IconButtonThemeData(
          style: IconButton.styleFrom(
            foregroundColor: Colors.white,
            minimumSize: const Size(48, 48),
          ),
        ),
      ),
      child: child,
    );
  }
}

/// Error message with an icon and a role for screen readers, so an error is
/// never shown by colour alone.
class ErrorBanner extends StatelessWidget {
  const ErrorBanner(this.message, {super.key});
  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: scheme.error.withAlpha(28),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: scheme.error.withAlpha(90)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline, size: 20, color: scheme.error),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  color: scheme.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
