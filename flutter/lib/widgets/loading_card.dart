import 'package:flutter/material.dart';
import '../theme.dart';
import '../l10n.dart';

class LoadingCard extends StatelessWidget {
  final String? message;
  const LoadingCard({super.key, this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: context.appCardDeco,
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(color: AppTheme.primary),
          if (message != null) ...[
            const SizedBox(height: 16),
            Text(message!, style: TextStyle(color: context.appTextSecondary)),
          ],
        ],
      ),
    );
  }
}

class ErrorCard extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const ErrorCard({super.key, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: context.appCardDeco,
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, color: AppTheme.danger, size: 40),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 16),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh, color: AppTheme.primary),
            label: Text(tr('retry'),
                style: const TextStyle(color: AppTheme.primary)),
          ),
        ],
      ),
    );
  }
}

class EmptyCard extends StatelessWidget {
  final String message;
  final IconData icon;

  const EmptyCard(
      {super.key, required this.message, this.icon = Icons.inbox_outlined});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: context.appCardDeco,
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: context.appTextSecondary, size: 40),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: context.appTextSecondary, fontSize: 14),
          ),
        ],
      ),
    );
  }
}
