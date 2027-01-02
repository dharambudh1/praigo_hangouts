// Purpose: Floating notched bottom navigation bar with centered Start hangout button and live counts.
import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// Floating monochrome rounded bottom navigation bar with a smooth concave
/// center notch cradling the circular `+` action button.
class FloatingNavBar extends StatelessWidget {
  const FloatingNavBar({
    super.key,
    required this.selectedIndex,
    required this.campusCount,
    required this.myPlansCount,
    required this.onSelect,
    required this.onAddPressed,
  });

  final int selectedIndex;
  final int campusCount;
  final int myPlansCount;
  final ValueChanged<int> onSelect;
  final VoidCallback onAddPressed;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.transparent,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: SizedBox(
            height: 86,
            child: Stack(
              alignment: Alignment.bottomCenter,
              children: [
                // Floating rounded bar with true concentric semicircle notch.
                CustomPaint(
                  painter: _FloatingNotchPainter(),
                  child: SizedBox(
                    height: 62,
                    child: Row(
                      children: [
                        _TabItem(
                          icon: HugeIcons.strokeRoundedCompass01,
                          label: 'Campus',
                          count: campusCount,
                          active: selectedIndex == 0,
                          onTap: () => onSelect(0),
                        ),
                        const SizedBox(width: 84),
                        _TabItem(
                          icon: HugeIcons.strokeRoundedCalendar03,
                          label: 'My plans',
                          count: myPlansCount,
                          active: selectedIndex == 1,
                          onTap: () => onSelect(1),
                        ),
                      ],
                    ),
                  ),
                ),
                // Circular "+" button nestled right inside the floating notch.
                Positioned(
                  top: 0,
                  child: Tooltip(
                    message: 'Start hangout',
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.14),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Material(
                        color: AppColors.primary,
                        shape: const CircleBorder(),
                        child: InkWell(
                          onTap: onAddPressed,
                          customBorder: const CircleBorder(),
                          child: const Center(
                            child: HugeIcon(
                              icon: HugeIcons.strokeRoundedAdd01,
                              size: 24,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FloatingNotchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final hostRect = Offset.zero & size;
    // Center a virtual FAB guest matching the 48px button + uniform 10px gap.
    const fabWithGap = 48.0 + 18.0;
    final guestRect = Rect.fromCenter(
      center: Offset(size.width / 2, 0),
      width: fabWithGap,
      height: fabWithGap,
    );
    // Combine Flutter's exact tangent-smooth notch curve with a rounded floating pill.
    final notched = const CircularNotchedRectangle().getOuterPath(hostRect, guestRect);
    final rounded = Path()..addRRect(RRect.fromRectAndRadius(hostRect, const Radius.circular(31)));
    final path = Path.combine(PathOperation.intersect, notched, rounded);

    canvas.drawShadow(path, Colors.black.withValues(alpha: 0.10), 10, false);
    canvas.drawPath(path, Paint()..color = AppColors.surface);
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _TabItem extends StatelessWidget {
  const _TabItem({
    required this.icon,
    required this.label,
    required this.count,
    required this.active,
    required this.onTap,
  });

  final List<List<dynamic>> icon;
  final String label;
  final int count;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = active ? Colors.white : AppColors.textSub;
    final badgeBg = active ? Colors.white.withValues(alpha: 0.22) : AppColors.muted;
    final badgeFg = active ? Colors.white : AppColors.text;

    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
        child: Material(
          color: active ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(999),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  HugeIcon(icon: icon, size: 17, color: fg),
                  const SizedBox(width: 6),
                  Flexible(child: Text(label, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: fg))),
                  if (count > 0) ...[
                    const SizedBox(width: 5),
                    Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: badgeBg, borderRadius: BorderRadius.circular(999)), child: Text('$count', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: badgeFg))),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
