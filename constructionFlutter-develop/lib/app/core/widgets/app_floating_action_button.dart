import 'package:flutter/material.dart';

import '../../config/app_colors.dart';

/// Bouton flottant standardisé pour toute l'application.
///
/// - Si l'action crée/ajoute un élément : utiliser [Icons.add].
/// - Sinon : garder l'icône métier avec le même style visuel.
class AppFloatingActionButton extends StatelessWidget {
  const AppFloatingActionButton({
    required this.icon,
    this.tooltip,
    this.onPressed,
    this.size = 56,
    this.elevation = 4,
    this.child,
    this.label,
    super.key,
  });

  final IconData icon;
  final String? tooltip;
  final VoidCallback? onPressed;
  final double size;
  final double elevation;
  final Widget? child;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final iconSize = size > 50 ? 28.0 : 22.0;

    if (label != null) {
      return FloatingActionButton.extended(
        backgroundColor: AppColors.primaryColor,
        foregroundColor: Colors.white,
        elevation: elevation,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        tooltip: tooltip,
        onPressed: onPressed,
        icon: child ?? Icon(icon, color: Colors.white, size: iconSize),
        label: Text(
          label!,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }

    return SizedBox(
      width: size,
      height: size,
      child: FloatingActionButton(
        backgroundColor: AppColors.primaryColor,
        foregroundColor: Colors.white,
        elevation: elevation,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        tooltip: tooltip,
        onPressed: onPressed,
        child: child ?? Icon(icon, color: Colors.white, size: iconSize),
      ),
    );
  }
}
