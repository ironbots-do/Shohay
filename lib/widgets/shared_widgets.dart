import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class ShohayScaffold extends StatefulWidget {
  const ShohayScaffold({
    super.key,
    required this.title,
    required this.body,
  });

  final String title;
  final Widget body;

  @override
  State<ShohayScaffold> createState() => _ShohayScaffoldState();
}

class _ShohayScaffoldState extends State<ShohayScaffold> {
  final ValueNotifier<double> _scrollOffset = ValueNotifier(0);

  @override
  void dispose() {
    _scrollOffset.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final foreground = isDark ? ShohayColors.darkText : ShohayColors.maroonText;
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.depth == 0) {
          final nextOffset =
              notification.metrics.pixels.clamp(0.0, 180.0).toDouble();
          if (_scrollOffset.value != nextOffset) {
            _scrollOffset.value = nextOffset;
          }
        }
        return false;
      },
      child: Scaffold(
        backgroundColor:
            isDark ? ShohayColors.darkBackground : ShohayColors.paleRose,
        appBar: AppBar(
          centerTitle: false,
          foregroundColor: foreground,
          titleSpacing: ShohaySpacing.md,
          title: ValueListenableBuilder<double>(
            valueListenable: _scrollOffset,
            builder: (context, offset, _) {
              final progress = (offset / 180).clamp(0.0, 1.0).toDouble();
              return Opacity(
                opacity: 1 - progress * .2,
                child: Transform.translate(
                  offset: Offset(0, -progress * 6),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 40,
                        height: 34,
                        child: CustomPaint(
                          painter: _EcgPainter(ShohayColors.crimson),
                        ),
                      ),
                      const SizedBox(width: ShohaySpacing.sm),
                      Expanded(
                        child: Text(
                          widget.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: ShohayTextStyles.title.copyWith(
                            color: foreground,
                            fontSize: 18,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        body: SafeArea(
          top: false,
          child: Stack(
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: ValueListenableBuilder<double>(
                    valueListenable: _scrollOffset,
                    builder: (context, offset, _) => RepaintBoundary(
                      child: CustomPaint(
                        painter: _WavePainter(
                          isDark,
                          shift: -(offset * .14).clamp(0.0, 24.0).toDouble(),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              widget.body,
            ],
          ),
        ),
      ),
    );
  }
}

class ShohayPrimaryButton extends StatelessWidget {
  const ShohayPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.enabled = true,
  });

  final String label;
  final VoidCallback onPressed;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: ShohaySpacing.sm),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: ShohayColors.crimson,
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 52),
              shape: const StadiumBorder(),
            ),
            onPressed: enabled ? onPressed : null,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                const Icon(Icons.arrow_forward, size: 18),
              ],
            ),
          ),
        ),
      );
}

class ShohaySecondaryButton extends StatelessWidget {
  const ShohaySecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: ShohaySpacing.sm),
        child: SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: Theme.of(context).brightness == Brightness.dark
                  ? ShohayColors.darkCrimson
                  : ShohayColors.crimsonDark,
              side: const BorderSide(color: ShohayColors.crimson),
              minimumSize: const Size(0, 50),
              shape: const StadiumBorder(),
            ),
            onPressed: onPressed,
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ),
      );
}

class BloodGroupChip extends StatelessWidget {
  const BloodGroupChip({
    super.key,
    required this.group,
    required this.selected,
    required this.onSelected,
  });

  final String group;
  final bool selected;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ChoiceChip(
      label: Text(group),
      selected: selected,
      onSelected: onSelected,
      checkmarkColor: Colors.white,
      selectedColor: ShohayColors.crimson,
      backgroundColor: isDark ? ShohayColors.darkCard : Colors.white,
      side: BorderSide(
        color: selected ? ShohayColors.crimson : ShohayColors.muted,
      ),
      labelStyle: TextStyle(
        color: selected
            ? Colors.white
            : isDark
                ? ShohayColors.darkText
                : ShohayColors.maroonText,
        fontWeight: FontWeight.bold,
      ),
    );
  }
}

class ShohayInfoCard extends StatelessWidget {
  const ShohayInfoCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: ShohaySpacing.md),
      padding: const EdgeInsets.all(ShohaySpacing.md),
      decoration: BoxDecoration(
        color: isDark ? ShohayColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(ShohayRadii.card),
        border: Border.all(
          color: isDark ? const Color(0xFF60414A) : const Color(0xFFF2D6DC),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: child,
      ),
    );
  }
}

enum StatusTone { neutral, success, urgent }

class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.label,
    this.tone = StatusTone.neutral,
  });

  final String label;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = switch ((tone, isDark)) {
      (StatusTone.success, true) => ShohayColors.darkSuccess,
      (StatusTone.urgent, true) => ShohayColors.darkCrimson,
      (StatusTone.neutral, true) => ShohayColors.darkMuted,
      (StatusTone.success, false) => ShohayColors.success,
      (StatusTone.urgent, false) => ShohayColors.crimson,
      (StatusTone.neutral, false) => ShohayColors.muted,
    };
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: ShohaySpacing.sm,
        vertical: ShohaySpacing.xs,
      ),
      decoration: BoxDecoration(
        color: color.withAlpha(isDark ? 55 : 26),
        borderRadius: BorderRadius.circular(ShohayRadii.chip),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _EcgPainter extends CustomPainter {
  const _EcgPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, size.height * .54)
      ..lineTo(size.width * .26, size.height * .54)
      ..lineTo(size.width * .38, size.height * .22)
      ..lineTo(size.width * .53, size.height * .82)
      ..lineTo(size.width * .67, size.height * .40)
      ..lineTo(size.width * .77, size.height * .54)
      ..lineTo(size.width, size.height * .54);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _EcgPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _WavePainter extends CustomPainter {
  const _WavePainter(this.isDark, {this.shift = 0});

  final bool isDark;
  final double shift;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(0, shift);
    final paint = Paint()
      ..color = ShohayColors.crimson.withAlpha(isDark ? 22 : 14);
    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..lineTo(size.width * .28, 0)
        ..quadraticBezierTo(size.width * .12, 24, 0, 88)
        ..close(),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(size.width, size.height)
        ..lineTo(size.width * .72, size.height)
        ..quadraticBezierTo(
            size.width * .90, size.height - 24, size.width, size.height - 82)
        ..close(),
      paint,
    );
    canvas.drawCircle(
      Offset(size.width - 8, size.height * .28),
      7,
      paint..color = paint.color.withAlpha(isDark ? 35 : 22),
    );
    canvas.drawCircle(
      Offset(7, size.height * .72),
      5,
      paint,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _WavePainter oldDelegate) =>
      oldDelegate.isDark != isDark || oldDelegate.shift != shift;
}
