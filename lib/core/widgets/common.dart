import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/text_styles.dart';
import '../l10n/generated/app_localizations.dart';

/// Green app bar with the bold 22 pt title used on every screen.
class EasyFarmAppBar extends StatelessWidget implements PreferredSizeWidget {
  const EasyFarmAppBar({super.key, required this.title, this.leading, this.leadingWidth});

  final String title;
  final Widget? leading;
  final double? leadingWidth;

  @override
  Widget build(BuildContext context) {
    return AppBar(
      automaticallyImplyLeading: leading == null,
      leading: leading,
      leadingWidth: leadingWidth,
      title: Text(title, style: AppTextStyles.appBarTitle),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

/// The centred green "Back" button at the bottom of region and crop pages.
class BackButtonRow extends StatelessWidget {
  const BackButtonRow({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ElevatedButton(
        onPressed: onPressed,
        child: Text(AppLocalizations.of(context).back),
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

/// Shows a spinner while [value] loads and a plain message if it fails.
class AsyncValueView<T> extends StatelessWidget {
  const AsyncValueView({super.key, required this.value, required this.builder});

  final AsyncValue<T> value;
  final Widget Function(BuildContext context, T data) builder;

  @override
  Widget build(BuildContext context) {
    return value.when(
      data: (data) => builder(context, data),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(AppLocalizations.of(context).loadError, textAlign: TextAlign.center),
        ),
      ),
    );
  }
}

/// Expandable section with the original drop-down arrow icons.
class ExpandableSection extends StatefulWidget {
  const ExpandableSection({
    super.key,
    required this.title,
    required this.children,
    this.titleStyle = AppTextStyles.tileTitle,
  });

  final String title;
  final List<Widget> children;
  final TextStyle titleStyle;

  @override
  State<ExpandableSection> createState() => _ExpandableSectionState();
}

class _ExpandableSectionState extends State<ExpandableSection> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return ExpansionTile(
      title: Text(widget.title, style: widget.titleStyle),
      trailing: Icon(_expanded ? Icons.arrow_drop_down_circle : Icons.arrow_drop_down),
      onExpansionChanged: (expanded) => setState(() => _expanded = expanded),
      children: widget.children,
    );
  }
}
