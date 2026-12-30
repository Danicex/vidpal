import 'package:flutter/material.dart';

import '../config/app_style.dart';
import 'animations.dart';

/// Centered icon + text + optional button. Used for empty and error states.
class MessageView extends StatelessWidget {
  const MessageView({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppStyle.spacing * 2),
        child: FadeSlideIn(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 64, color: theme.colorScheme.primary),
              const SizedBox(height: AppStyle.spacing),
              Text(
                title,
                style: theme.textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              if (message != null) ...[
                const SizedBox(height: 8),
                Text(message!, textAlign: TextAlign.center),
              ],
              if (onAction != null) ...[
                const SizedBox(height: AppStyle.spacing),
                FilledButton(
                  onPressed: onAction,
                  child: Text(actionLabel ?? 'Try again'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Pulsing placeholder cards shown while data loads.
class SkeletonList extends StatefulWidget {
  const SkeletonList({super.key, this.count = 6});

  final int count;

  @override
  State<SkeletonList> createState() => _SkeletonListState();
}

class _SkeletonListState extends State<SkeletonList>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween(begin: 0.35, end: 0.9).animate(_pulse),
      child: ListView.separated(
        padding: const EdgeInsets.all(AppStyle.spacing),
        itemCount: widget.count,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, _) => Container(
          height: 68,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(AppStyle.radius),
          ),
        ),
      ),
    );
  }
}
