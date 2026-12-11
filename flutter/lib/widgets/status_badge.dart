import 'package:flutter/material.dart';
import '../theme.dart';

class StatusBadge extends StatelessWidget {
  final String label;

  const StatusBadge({super.key, required this.label});

  Color get _color {
    switch (label.toLowerCase()) {
      case 'healthy':
        return AppTheme.success;
      case 'stressed':
        return AppTheme.warning;
      case 'diseased':
        return AppTheme.danger;
      case 'low':
        return AppTheme.danger;
      case 'medium':
        return AppTheme.warning;
      case 'high':
        return AppTheme.success;
      case 'irrigate_now':
        return AppTheme.danger;
      case 'irrigate_soon':
        return AppTheme.warning;
      case 'adequate':
        return AppTheme.success;
      case 'overwatered':
        return const Color(0xFF3B82F6);
      default:
        return AppTheme.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: _color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _color.withOpacity(0.4)),
      ),
      child: Text(
        label.replaceAll('_', ' ').toUpperCase(),
        style: TextStyle(
          color: _color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
