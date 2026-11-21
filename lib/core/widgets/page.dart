import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/palette.dart';
import '../theme/tokens.dart';
import '../theme/typography.dart';
import 'aurora.dart';
import 'buttons.dart';
import 'edge_blur.dart';
import 'glass.dart';
import 'pressable.dart';

/// Website chrome supplied by the app (top bar and footer), so pages in
/// `core` can show it on wide screens without depending on features.
class WebChrome extends InheritedWidget {
  const WebChrome({super.key, required this.topBar, required this.footer, required super.child});

  final WidgetBuilder topBar;
  final WidgetBuilder footer;

  static WebChrome? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<WebChrome>();

  @override
  bool updateShouldNotify(WebChrome oldWidget) => topBar != oldWidget.topBar || footer != oldWidget.footer;
}

/// Wraps slivers written for the phone gutter so that, on wide screens,
/// they line up in the centred website column.
class WideSlivers extends StatelessWidget {
  const WideSlivers({super.key, required this.slivers});

  final List<Widget> slivers;

  @override
  Widget build(BuildContext context) {
    final inset = Layout.isWide(context) ? Layout.sideInset(context) - Space.gutter : 0.0;
    return SliverPadding(
      padding: EdgeInsets.symmetric(horizontal: inset),
      sliver: SliverMainAxisGroup(slivers: slivers),
    );
  }
}

/// A screen title. On phones: an iOS large title that scrolls away beneath
/// a compact glass bar, which fades in, blurs whatever passes under it and
/// shows a centred title. On wide screens: a website page — a generous
/// header in the centred column, content beneath and the site footer.
class NTPage extends StatefulWidget {
  const NTPage({
    super.key,
    required this.title,
    required this.slivers,
    this.subtitle,
    this.eyebrow,
    this.trailing,
    this.showBack = false,
    this.bottomPadding,
    this.titleGap = Space.xl,
    this.footer = true,
    this.maxContentWidth,
    this.hero,
    this.heroHeight = 0,
  });

  final String title;
  final String? subtitle;
  final String? eyebrow;
  final Widget? trailing;
  final List<Widget> slivers;
  final bool showBack;
  final double? bottomPadding;
  final double titleGap;

  /// Whether wide layouts end with the site footer.
  final bool footer;

  /// On wide screens, keeps content to a reading width (left-aligned under
  /// the title) instead of the full site column — for forms and long text.
  final double? maxContentWidth;

  /// Phones only: a full-bleed header that replaces the large title and
  /// starts beneath the status bar (e.g. Today's sky and orbit). The compact
  /// bar fades in once the first [heroHeight] pixels have scrolled away.
  final Widget? hero;
  final double heroHeight;

  @override
  State<NTPage> createState() => _NTPageState();
}

class _NTPageState extends State<NTPage> {
  final _scroll = ScrollController();
  final _progress = ValueNotifier<double>(0);

  /// Scroll offset at which the compact bar starts to appear.
  double _collapseAt = 26;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final v = ((_scroll.offset - _collapseAt) / 34).clamp(0.0, 1.0);
      if (v != _progress.value) _progress.value = v;
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Layout.isWide(context) ? _wide(context) : _phone(context);

  Widget _phone(BuildContext context) {
    final p = context.nt;
    final top = MediaQuery.paddingOf(context).top;
    final barHeight = top + Chrome.headerHeight;
    _collapseAt = widget.hero == null ? 26 : widget.heroHeight - barHeight - 30;
    return Stack(
      children: [
        CustomScrollView(
          controller: _scroll,
          slivers: [
            if (widget.hero != null)
              SliverToBoxAdapter(child: widget.hero)
            else ...[
              SliverToBoxAdapter(child: SizedBox(height: barHeight + (widget.showBack ? Space.md : -4))),
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(Space.gutter, 0, Space.gutter, widget.titleGap),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (widget.eyebrow != null)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: Space.xs),
                                  child: Text(widget.eyebrow!.toUpperCase(), style: NTType.overline.copyWith(color: p.accent)),
                                ),
                              Text(widget.title, style: NTType.largeTitle.copyWith(color: p.textPrimary)),
                              if (widget.subtitle != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: Space.xs),
                                  child: Text(widget.subtitle!, style: NTType.callout.copyWith(color: p.textSecondary)),
                                ),
                            ],
                          ),
                        ),
                      ),
                      if (widget.trailing != null) ...[const SizedBox(width: Space.md), widget.trailing!],
                    ],
                  ),
                ),
              ),
            ],
            ...widget.slivers,
            SliverToBoxAdapter(child: SizedBox(height: widget.bottomPadding ?? Chrome.bottomInset(context))),
          ],
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: barHeight,
          child: ValueListenableBuilder<double>(
            valueListenable: _progress,
            builder: (context, t, _) {
              final bar = _CompactBar(t: t, title: widget.title, top: top, showBack: widget.showBack);
              // Once the frosted bar covers a hero (e.g. a night sky), its
              // own background decides the status-bar icons.
              if (widget.hero == null || t < 0.5) return bar;
              final style = p.isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark;
              return AnnotatedRegion<SystemUiOverlayStyle>(
                value: style.copyWith(statusBarColor: Colors.transparent, systemNavigationBarColor: Colors.transparent),
                child: bar,
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _wide(BuildContext context) {
    final p = context.nt;
    final top = MediaQuery.paddingOf(context).top;
    final inset = Layout.sideInset(context);
    final footer = widget.footer ? WebChrome.maybeOf(context)?.footer(context) : null;
    return CustomScrollView(
      controller: _scroll,
      slivers: [
        SliverToBoxAdapter(child: SizedBox(height: top + Chrome.webBarHeight + (widget.showBack ? Space.xxl : Space.huge))),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(inset, 0, inset, Space.xxxl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (widget.showBack) ...[
                  BackPill(onTap: () => Navigator.of(context).maybePop()),
                  const SizedBox(height: Space.xxl),
                ],
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (widget.eyebrow != null)
                              Padding(
                                padding: const EdgeInsets.only(bottom: Space.sm),
                                child: Text(widget.eyebrow!.toUpperCase(), style: NTType.overline.copyWith(color: p.accent, fontSize: 12)),
                              ),
                            Text(widget.title, style: NTType.display.copyWith(color: p.textPrimary, fontSize: 48)),
                            if (widget.subtitle != null)
                              Padding(
                                padding: const EdgeInsets.only(top: Space.sm),
                                child: Text(widget.subtitle!, style: NTType.title3.copyWith(color: p.textSecondary, fontWeight: FontWeight.w400)),
                              ),
                          ],
                        ),
                      ),
                    ),
                    if (widget.trailing != null) ...[const SizedBox(width: Space.xl), widget.trailing!],
                  ],
                ),
              ],
            ),
          ),
        ),
        WideSlivers(
          slivers: widget.maxContentWidth == null
              ? widget.slivers
              : [
                  SliverConstrainedCrossAxis(
                    maxExtent: widget.maxContentWidth! + Space.gutter * 2,
                    sliver: SliverMainAxisGroup(slivers: widget.slivers),
                  ),
                ],
        ),
        SliverToBoxAdapter(child: SizedBox(height: footer == null ? Space.huge * 2 : Space.huge * 1.5)),
        if (footer != null) SliverToBoxAdapter(child: footer),
      ],
    );
  }
}

/// "‹ Back" capsule used at the top of website sub-pages.
class BackPill extends StatelessWidget {
  const BackPill({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    return Pressable(
      onTap: onTap,
      semanticLabel: 'Back',
      excludeSemantics: true,
      child: GlassSurface(
        radius: Radii.pill,
        strong: true,
        padding: const EdgeInsets.fromLTRB(Space.md, Space.sm, Space.lg, Space.sm),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(CupertinoIcons.chevron_back, size: 16, color: p.textPrimary),
            const SizedBox(width: Space.xs),
            Text('Back', style: NTType.subhead.copyWith(color: p.textPrimary, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

class _CompactBar extends StatelessWidget {
  const _CompactBar({required this.t, required this.title, required this.top, required this.showBack});

  final double t;
  final String title;
  final double top;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final p = context.nt;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (t > 0)
          ClipRect(
            child: BackdropFilter(
              filter: frostFilter(22 * t, saturation: 1 + 0.5 * t),
              child: ColoredBox(color: p.bg.withValues(alpha: (p.isDark ? 0.5 : 0.56) * t)),
            ),
          ),
        Align(
          alignment: Alignment.bottomCenter,
          child: Container(height: 0.6, color: p.hairline.withValues(alpha: p.hairline.a * t)),
        ),
        Padding(
          padding: EdgeInsets.only(top: top),
          child: Row(
            children: [
              const SizedBox(width: Space.lg),
              SizedBox(
                width: 44,
                child: showBack
                    ? GlassIconButton(
                        icon: CupertinoIcons.chevron_back,
                        semanticLabel: 'Back',
                        onPressed: () => Navigator.of(context).maybePop(),
                      )
                    : null,
              ),
              Expanded(
                child: ExcludeSemantics(
                  excluding: t < 0.5,
                  child: Opacity(
                    opacity: t,
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: NTType.headline.copyWith(color: p.textPrimary),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 44 + Space.lg),
            ],
          ),
        ),
      ],
    );
  }
}

/// Full-screen pushed page: aurora backdrop, large-title scroll view with a
/// back button, and a frosted bottom edge. On wide screens the site's top
/// bar stays in place above it, so a detail page reads as part of the site.
class DetailScaffold extends StatelessWidget {
  const DetailScaffold({
    super.key,
    required this.title,
    required this.slivers,
    this.subtitle,
    this.eyebrow,
    this.trailing,
    this.scheme = AuroraScheme.insights,
    this.bottomBar,
    this.maxContentWidth,
  });

  final String title;
  final String? subtitle;
  final String? eyebrow;
  final Widget? trailing;
  final List<Widget> slivers;
  final AuroraScheme scheme;
  final Widget? bottomBar;
  final double? maxContentWidth;

  @override
  Widget build(BuildContext context) {
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final wide = Layout.isWide(context);
    final topBar = wide ? WebChrome.maybeOf(context)?.topBar(context) : null;
    return Scaffold(
      backgroundColor: context.nt.bg,
      body: Stack(
        children: [
          Positioned.fill(child: AuroraBackground(scheme: scheme)),
          NTPage(
            title: title,
            subtitle: subtitle,
            eyebrow: eyebrow,
            trailing: trailing,
            showBack: true,
            maxContentWidth: maxContentWidth,
            slivers: [
              ...slivers,
              if (wide && bottomBar != null)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(Space.gutter, Space.xxxl, Space.gutter, 0),
                  sliver: SliverToBoxAdapter(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420), child: bottomBar),
                    ),
                  ),
                ),
            ],
            bottomPadding: safeBottom + (bottomBar != null ? 110 : 40),
          ),
          if (!wide) ...[
            Positioned(left: 0, right: 0, bottom: 0, child: EdgeBlur.bottom(height: safeBottom + (bottomBar != null ? 110 : 36))),
            if (bottomBar != null)
              Positioned(
                left: Space.gutter,
                right: Space.gutter,
                bottom: safeBottom + Space.lg,
                child: bottomBar!,
              ),
          ],
          if (topBar != null) Positioned(top: 0, left: 0, right: 0, child: topBar),
        ],
      ),
    );
  }
}
