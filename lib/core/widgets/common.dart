import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/colors.dart';
import '../../app/theme/spacing.dart';
import '../l10n/generated/app_localizations.dart';

/// App bar used on every screen.
///
/// On pushed screens it shows a back arrow. The arrow pops the current
/// stack with `maybePop`, so a screen's `PopScope` (e.g. the discard
/// dialog) still runs – unlike a hard `pop`.
class EasyFarmAppBar extends StatelessWidget implements PreferredSizeWidget {
  const EasyFarmAppBar({super.key, required this.title, this.actions, this.bottom});

  final String title;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    return AppBar(
      automaticallyImplyLeading: false,
      leading: canPop
          ? IconButton(
              icon: const Icon(Icons.arrow_back),
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              onPressed: () => Navigator.of(context).maybePop(),
            )
          : null,
      title: Text(title),
      actions: actions,
      bottom: bottom,
    );
  }

  @override
  Size get preferredSize => Size.fromHeight(kToolbarHeight + (bottom?.preferredSize.height ?? 0));
}

/// Heading above a group of cards, with an optional action on the right.
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.action});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: Spacing.xl, bottom: Spacing.sm),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(title, style: Theme.of(context).textTheme.titleMedium),
            ),
          ),
          ?action,
        ],
      ),
    );
  }
}

/// Rounded card with an optional icon, title, body text and extra content.
class InfoCard extends StatelessWidget {
  const InfoCard({
    super.key,
    this.icon,
    this.title,
    this.body,
    this.child,
    this.footer,
    this.onTap,
    this.trailing,
    this.color,
  });

  final IconData? icon;
  final String? title;
  final String? body;
  final Widget? child;
  final Widget? footer;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: color,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Spacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (icon != null || title != null)
                Row(
                  children: [
                    if (icon != null) ...[
                      Icon(icon, color: theme.colorScheme.primary),
                      const SizedBox(width: Spacing.md),
                    ],
                    if (title != null) Expanded(child: Text(title!, style: theme.textTheme.titleMedium)),
                    ?trailing,
                  ],
                ),
              if (body != null) ...[
                if (icon != null || title != null) const SizedBox(height: Spacing.sm),
                Text(body!, style: theme.textTheme.bodyMedium),
              ],
              if (child != null) ...[
                if (icon != null || title != null || body != null) const SizedBox(height: Spacing.md),
                child!,
              ],
              if (footer != null) ...[const SizedBox(height: Spacing.md), footer!],
            ],
          ),
        ),
      ),
    );
  }
}

enum CropStatus { good, watch, actNow }

/// Small coloured label: good / watch / act now. Always has text, never colour alone.
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status, this.label});

  final CropStatus status;

  /// Overrides the default words ("Good", "Watch", "Act now").
  final String? label;

  @override
  Widget build(BuildContext context) {
    final c = EasyFarmColors.of(context);
    final l10n = AppLocalizations.of(context);
    final (bg, fg, icon, text) = switch (status) {
      CropStatus.good => (c.good, c.onGood, Icons.check_circle_outline, l10n.statusGood),
      CropStatus.watch => (c.watch, c.onWatch, Icons.visibility_outlined, l10n.statusWatch),
      CropStatus.actNow => (c.actNow, c.onActNow, Icons.priority_high, l10n.statusActNow),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Spacing.sm + Spacing.xs, vertical: Spacing.xs),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: fg),
          const SizedBox(width: Spacing.xs),
          Flexible(
            child: Text(
              label ?? text,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(color: fg),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// Friendly message when there is nothing to show.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.message, this.action});

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Spacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 44,
              backgroundColor: theme.colorScheme.primaryContainer,
              child: Icon(icon, size: 44, color: theme.colorScheme.onPrimaryContainer),
            ),
            const SizedBox(height: Spacing.xl),
            Text(title, style: theme.textTheme.titleLarge, textAlign: TextAlign.center),
            if (message != null) ...[
              const SizedBox(height: Spacing.sm),
              Text(message!, style: theme.textTheme.bodyMedium, textAlign: TextAlign.center),
            ],
            if (action != null) ...[const SizedBox(height: Spacing.xl), action!],
          ],
        ),
      ),
    );
  }
}

/// Error message with a retry button.
class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return EmptyState(
      icon: Icons.cloud_off_outlined,
      title: message,
      action: onRetry == null
          ? null
          : OutlinedButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: Text(l10n.retry)),
    );
  }
}

/// Grey placeholder blocks shown while content loads.
class LoadingSkeleton extends StatefulWidget {
  const LoadingSkeleton({super.key, this.cards = 3});

  final int cards;

  @override
  State<LoadingSkeleton> createState() => _LoadingSkeletonState();
}

class _LoadingSkeletonState extends State<LoadingSkeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).colorScheme.surfaceContainerHighest;
    return Semantics(
      label: MaterialLocalizations.of(context).refreshIndicatorSemanticLabel,
      child: FadeTransition(
        opacity: Tween<double>(begin: 0.45, end: 1).animate(_controller),
        child: ListView.separated(
          padding: Spacing.screen,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: widget.cards,
          separatorBuilder: (_, _) => const SizedBox(height: Spacing.lg),
          itemBuilder: (_, _) => Container(
            height: 112,
            decoration: BoxDecoration(color: base, borderRadius: BorderRadius.circular(Sizes.cardRadius)),
          ),
        ),
      ),
    );
  }
}

/// "Guidance, not a guarantee" note with a way to reach a human expert.
class DisclaimerBanner extends StatelessWidget {
  const DisclaimerBanner({super.key, this.onTalkToExpert, this.message});

  final VoidCallback? onTalkToExpert;

  /// Replaces the default "guidance, not a guarantee" text.
  final String? message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(Spacing.lg),
      decoration: BoxDecoration(
        color: theme.colorScheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(Sizes.cardRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline, color: theme.colorScheme.onTertiaryContainer),
              const SizedBox(width: Spacing.md),
              Expanded(
                child: Text(
                  message ?? l10n.guidanceNote,
                  style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onTertiaryContainer),
                ),
              ),
            ],
          ),
          if (onTalkToExpert != null)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: onTalkToExpert,
                style: TextButton.styleFrom(foregroundColor: theme.colorScheme.onTertiaryContainer),
                child: Text(l10n.talkToExpert),
              ),
            ),
        ],
      ),
    );
  }
}

/// Combines two async values into one record that is ready when both are.
AsyncValue<(A, B)> combineAsync<A, B>(AsyncValue<A> a, AsyncValue<B> b) {
  if (a is AsyncError) return AsyncError(a.error!, a.stackTrace!);
  if (b is AsyncError) return AsyncError(b.error!, b.stackTrace!);
  if (a.hasValue && b.hasValue) return AsyncData((a.requireValue, b.requireValue));
  return const AsyncLoading();
}

/// Loading skeleton, error-with-retry, or the content.
class AsyncValueView<T> extends StatelessWidget {
  const AsyncValueView({super.key, required this.value, required this.builder, this.onRetry});

  final AsyncValue<T> value;
  final Widget Function(BuildContext context, T data) builder;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return value.when(
      data: (data) => builder(context, data),
      loading: () => const LoadingSkeleton(),
      error: (error, stack) => ErrorState(message: AppLocalizations.of(context).loadError, onRetry: onRetry),
    );
  }
}
