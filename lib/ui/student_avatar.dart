// Purpose: Outlined circular portrait avatar backed by offline assets with initials fallback.
import 'package:material_ui/material_ui.dart';

import '../models.dart';
import 'theme.dart';

/// Outlined circular portrait avatar with safe fallback to initials.
class StudentAvatar extends StatelessWidget {
  const StudentAvatar({
    super.key,
    required this.student,
    this.radius = 16,
    this.borderColor = AppColors.border,
    this.borderWidth = 1.5,
  });

  final Student student;
  final double radius;
  final Color borderColor;
  final double borderWidth;

  @override
  Widget build(BuildContext context) {
    final size = radius * 2;
    final asset = student.avatarAsset;
    return Container(
      width: size + borderWidth * 2,
      height: size + borderWidth * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: borderColor, width: borderWidth),
        color: AppColors.primary,
      ),
      child: ClipOval(
        child: asset != null
            ? Image.asset(
                asset,
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _initialsFallback(),
              )
            : _initialsFallback(),
      ),
    );
  }

  Widget _initialsFallback() => ColoredBox(
    color: AppColors.primary,
    child: Center(
      child: Text(
        student.initials,
        style: TextStyle(
          color: Colors.white,
          fontSize: radius * 0.72,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );
}
