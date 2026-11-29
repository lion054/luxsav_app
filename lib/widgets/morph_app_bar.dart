import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/text_styles.dart';

/// The top bar for every page: a large title at rest that morphs into a compact
/// one-line bar as the page scrolls, the way a native large-title bar does. A
/// hairline appears once the content slides under it, and a light haptic tick
/// marks the moment it settles into either state.
///
/// Use it as the first sliver of a [CustomScrollView], or let [LuxPage] wrap a
/// whole page. It reads its colours from `context.brand`, so it suits LuxSav
/// and Tanova alike.
class MorphAppBar extends StatefulWidget {
  const MorphAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.showBack,
    this.onBack,
    this.actions = const [],
    this.leading,
    this.leadingWidth = 40,
    this.titleWhenCollapsed = true,
    this.largeSize = 33,
  });

  final String title;

  /// The title's size at rest.
  final double largeSize;

  /// A quiet line under the large title; it fades out as the bar collapses.
  final String? subtitle;

  /// Show the back button. Null shows it whenever there is a page to go back to.
  final bool? showBack;
  final VoidCallback? onBack;
  final List<Widget> actions;

  /// Replaces the back button (a brand mark on a tab, say).
  final Widget? leading;

  /// How wide [leading] is, so the collapsed title can sit beside it.
  final double leadingWidth;

  /// False when the leading widget says enough once collapsed, and the large
  /// title only belongs to the top of the page.
  final bool titleWhenCollapsed;

  /// The height of the toolbar row that stays when collapsed.
  static const double toolbar = 56;

  @override
  State<MorphAppBar> createState() => _MorphAppBarState();
}

class _MorphAppBarState extends State<MorphAppBar> {
  bool? _collapsed;
  bool _reportedOnce = false;

  void _onShrink(double t) {
    final collapsed = t < 0.06;
    if (collapsed == _collapsed) return;
    _collapsed = collapsed;
    // The first report is the initial layout: opening a page shouldn't buzz.
    if (_reportedOnce) HapticFeedback.selectionClick();
    _reportedOnce = true;
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final hasSubtitle = widget.subtitle != null && widget.subtitle!.isNotEmpty;
    final route = ModalRoute.of(context);
    final showBack =
        widget.leading == null &&
        (widget.showBack ?? (route?.canPop ?? Navigator.canPop(context)));
    final collapsed = top + MorphAppBar.toolbar;
    final expanded = collapsed + 46 + (hasSubtitle ? 22 : 0);
    return SliverPersistentHeader(
      pinned: true,
      delegate: _MorphDelegate(
        title: widget.title,
        subtitle: hasSubtitle ? widget.subtitle : null,
        leading: widget.leading,
        leadingWidth: widget.leadingWidth,
        titleWhenCollapsed: widget.titleWhenCollapsed,
        largeSize: widget.largeSize,
        showBack: showBack,
        onBack: widget.onBack,
        actions: widget.actions,
        brand: context.brand,
        top: top,
        minExtent: collapsed,
        maxExtent: expanded,
        onShrink: _onShrink,
        textStyles: TextStyles(context),
      ),
    );
  }
}

class _MorphDelegate extends SliverPersistentHeaderDelegate {
  _MorphDelegate({
    required this.title,
    required this.subtitle,
    required this.leading,
    required this.leadingWidth,
    required this.titleWhenCollapsed,
    required this.largeSize,
    required this.showBack,
    required this.onBack,
    required this.actions,
    required this.brand,
    required this.top,
    required this.minExtent,
    required this.maxExtent,
    required this.onShrink,
    required this.textStyles,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final double leadingWidth;
  final bool titleWhenCollapsed;
  final double largeSize;
  final bool showBack;
  final VoidCallback? onBack;
  final List<Widget> actions;
  final BrandTokens brand;
  final double top;
  final ValueChanged<double> onShrink;
  final TextStyles textStyles;

  @override
  final double minExtent;
  @override
  final double maxExtent;

  static const _small = 21.0;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) {
    final range = (maxExtent - minExtent).clamp(1.0, double.infinity);
    // 1 at rest, 0 once collapsed.
    final t = (1 - shrinkOffset / range).clamp(0.0, 1.0);
    onShrink(t);
    final eased = Curves.easeOutCubic.transform(t);

    final backWidth = showBack || leading != null ? 24.0 + leadingWidth : 24.0;
    final actionsWidth = actions.isEmpty ? 16.0 : actions.length * 44.0 + 12;
    final size = _small + (largeSize - _small) * eased;
    // Rest: the title sits under the toolbar row. Collapsed: it sits in it.
    final left = backWidth + (24 - backWidth) * eased;
    final bottom = 14 + 3 * (1 - eased);
    final subtitleOpacity = ((t - 0.4) / 0.6).clamp(0.0, 1.0);

    // The bar has a fixed height, so its text grows only a little with the
    // phone's text size; the page below carries the rest.
    final media = MediaQuery.of(context);
    return MediaQuery(
      data: media.copyWith(
        textScaler: media.textScaler.clamp(maxScaleFactor: 1.15),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: brand.scaffold,
          border: Border(
            bottom: BorderSide(
              color: brand.hairline.withValues(
                alpha: brand.hairline.a * (1 - t),
              ),
              width: 1,
            ),
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: top,
              height: MorphAppBar.toolbar,
              child: Row(
                children: [
                  const SizedBox(width: 12),
                  if (leading != null)
                    leading!
                  else if (showBack)
                    MorphBackButton(onPressed: onBack),
                  const Spacer(),
                  ...actions,
                  const SizedBox(width: 8),
                ],
              ),
            ),
            Positioned(
              left: left,
              right: actionsWidth * (1 - eased) + 16,
              bottom: subtitle == null
                  ? bottom
                  : bottom + 20 * subtitleOpacity * eased,
              child: Opacity(
                opacity: titleWhenCollapsed ? 1 : eased,
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textStyles
                        .heading(fontSize: size)
                        .copyWith(color: brand.text, height: 1.1),
                  ),
                ),
              ),
            ),
            if (subtitle != null)
              Positioned(
                left: 24,
                right: 24,
                bottom: 12,
                child: Opacity(
                  opacity: subtitleOpacity,
                  child: Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textStyles.description().copyWith(fontSize: 14),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _MorphDelegate old) =>
      old.title != title ||
      old.subtitle != subtitle ||
      old.showBack != showBack ||
      old.brand != brand ||
      old.top != top ||
      old.actions != actions ||
      old.leading != leading ||
      old.leadingWidth != leadingWidth ||
      old.titleWhenCollapsed != titleWhenCollapsed ||
      old.largeSize != largeSize;
}

/// The round back button used by every top bar.
class MorphBackButton extends StatelessWidget {
  const MorphBackButton({super.key, this.onPressed, this.icon});

  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    return Semantics(
      button: true,
      label: MaterialLocalizations.of(context).backButtonTooltip,
      child: ExcludeSemantics(
        child: Material(
          color: b.fill,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed ?? () => Navigator.maybePop(context),
            child: SizedBox(
              width: 40,
              height: 40,
              child: Icon(icon ?? Icons.arrow_back, size: 20, color: b.text),
            ),
          ),
        ),
      ),
    );
  }
}

/// A round icon action for the right of a top bar.
class MorphAction extends StatelessWidget {
  const MorphAction({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.badge = false,
    this.filled = true,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  /// A small dot for something unread.
  final bool badge;

  /// A tonal circle (the default), or a bare icon.
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Tooltip(
        message: tooltip,
        child: Semantics(
          button: true,
          label: tooltip,
          child: ExcludeSemantics(
            child: Material(
              color: filled ? b.fill : Colors.transparent,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onPressed,
                child: SizedBox(
                  width: 40,
                  height: 40,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Icon(icon, size: 21, color: b.text),
                      if (badge)
                        Positioned(
                          top: 9,
                          right: 10,
                          child: Container(
                            width: 9,
                            height: 9,
                            decoration: BoxDecoration(
                              color: b.accent,
                              shape: BoxShape.circle,
                              border: Border.all(color: b.fill, width: 1.5),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A whole page under a [MorphAppBar]: the bar, then the content, scrolling
/// together. [children] are laid out in a padded list; pass [slivers] instead
/// for anything more elaborate.
class LuxPage extends StatelessWidget {
  const LuxPage({
    super.key,
    required this.title,
    this.subtitle,
    this.children = const [],
    this.slivers,
    this.actions = const [],
    this.leading,
    this.leadingWidth = 40,
    this.titleWhenCollapsed = true,
    this.largeSize = 33,
    this.showBack,
    this.onBack,
    this.padding = const EdgeInsets.fromLTRB(24, 12, 24, 40),
    this.bottomBar,
    this.scaffold = true,
    this.controller,
  });

  final String title;
  final String? subtitle;
  final List<Widget> children;
  final List<Widget>? slivers;
  final List<Widget> actions;
  final Widget? leading;
  final double leadingWidth;
  final bool titleWhenCollapsed;
  final double largeSize;
  final bool? showBack;
  final VoidCallback? onBack;
  final EdgeInsetsGeometry padding;

  /// Pinned under the content (a price and a "Book" button, say).
  final Widget? bottomBar;

  /// False on the shell's tabs, which sit inside the shell's own scaffold.
  final bool scaffold;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    final body = CustomScrollView(
      controller: controller,
      slivers: [
        MorphAppBar(
          title: title,
          subtitle: subtitle,
          actions: actions,
          leading: leading,
          leadingWidth: leadingWidth,
          titleWhenCollapsed: titleWhenCollapsed,
          largeSize: largeSize,
          showBack: showBack ?? (scaffold ? null : false),
          onBack: onBack,
        ),
        ...?slivers,
        if (children.isNotEmpty)
          SliverPadding(
            padding: padding,
            sliver: SliverList.list(children: children),
          ),
      ],
    );
    if (!scaffold) {
      return ColoredBox(color: context.brand.scaffold, child: body);
    }
    return Scaffold(
      backgroundColor: context.brand.scaffold,
      body: body,
      bottomNavigationBar: bottomBar,
    );
  }
}

/// The compact top bar for pages whose body is not one scrolling list (a map,
/// a chat, a form with a pinned footer). Same look as the collapsed
/// [MorphAppBar]: round back button, serif title, round actions.
class LuxAppBar extends StatelessWidget implements PreferredSizeWidget {
  const LuxAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
    this.showBack = true,
    this.onBack,
    this.titleWidget,
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final bool showBack;
  final VoidCallback? onBack;

  /// Replaces the title text (a wordmark, say).
  final Widget? titleWidget;

  @override
  Size get preferredSize => const Size.fromHeight(MorphAppBar.toolbar + 2);

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final styles = TextStyles(context);
    // A bar keeps its height, so its text grows only a little with the phone's
    // text size; the page below carries the rest.
    final media = MediaQuery.of(context);
    return MediaQuery(
      data: media.copyWith(
        textScaler: media.textScaler.clamp(maxScaleFactor: 1.15),
      ),
      child: Material(
        color: b.scaffold,
        child: Container(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: b.hairline)),
          ),
          child: SafeArea(
            bottom: false,
            child: SizedBox(
              height: MorphAppBar.toolbar,
              child: Row(
                children: [
                  const SizedBox(width: 12),
                  if (showBack) MorphBackButton(onPressed: onBack),
                  SizedBox(width: showBack ? 14 : 12),
                  Expanded(
                    child:
                        titleWidget ??
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: styles
                                    .heading(fontSize: 22)
                                    .copyWith(color: b.text, height: 1.1),
                              ),
                            ),
                            if (subtitle != null)
                              Text(
                                subtitle!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: styles.description().copyWith(
                                  fontSize: 12.5,
                                ),
                              ),
                          ],
                        ),
                  ),
                  ...actions,
                  const SizedBox(width: 8),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
