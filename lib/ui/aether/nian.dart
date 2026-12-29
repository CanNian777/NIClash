import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart';

import '../null_status_illustration.dart';
import 'tokens.dart';

/// Carry the sky colors through navigation, filters and list surfaces
/// without changing the user-selected accent or pure black theme.
class NianSurfaces extends StatefulWidget {
  const NianSurfaces({super.key, required this.child});
  final Widget child;

  @override
  State<NianSurfaces> createState() => _NianSurfacesState();
}

class _NianSurfacesState extends State<NianSurfaces> {
  late ThemeData _theme;

  // A fresh ThemeData on a feed tick would rebuild every visible row and
  // invalidate keyboard focus. Derive it only when the parent theme changes.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = AetherGlassPalette.of(context);
    final dark = palette.isDark;
    _theme = palette.pureBlack || scheme.surface == palette.canvasBase
        ? theme
        : theme.copyWith(
            colorScheme: scheme.copyWith(
              surface: palette.canvasBase,
              surfaceBright: dark
                  ? const Color(0xFF243859)
                  : const Color(0xFFFBFDFF),
              surfaceContainer: dark
                  ? const Color(0xFF172640)
                  : const Color(0xFFEDF4FF),
              surfaceContainerHigh: dark
                  ? const Color(0xFF1E304E)
                  : const Color(0xFFE6F0FD),
              surfaceContainerHighest: dark
                  ? const Color(0xFF273D61)
                  : const Color(0xFFDCEBFA),
              onSurfaceVariant: dark
                  ? const Color(0xFFB7CCE7)
                  : const Color(0xFF415976),
              shadow: dark ? Colors.black : const Color(0xFF173862),
            ),
          );
  }

  @override
  Widget build(BuildContext context) =>
      Theme(data: _theme, child: widget.child);
}

enum NianSection {
  proxies,
  requests,
  profiles,
  tools,
  envelope,
  lookout,
  backup,
  flight;

  Widget art(double size) => Image.asset(
    'assets/images/nian/$name.webp',
    width: size,
    height: size,
    fit: BoxFit.contain,
    excludeFromSemantics: true,
    filterQuality: FilterQuality.medium,
  );
}

const nianMeterGradient = LinearGradient(
  colors: [Color(0xFF18C9ED), Color(0xFF3495FF), Color(0xFF9671FA)],
);

/// Keep room for the title and toolbar actions on small screens. All artwork
/// is decorative and leaves the existing hit targets and semantics alone.
class NianTitle extends StatelessWidget {
  const NianTitle(
    this.section,
    this.title, {
    super.key,
    this.count,
    this.compact = false,
  });
  final bool compact;
  final NianSection section;
  final String title;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final room =
            constraints.maxWidth /
            MediaQuery.textScalerOf(context).scale(1).clamp(1, 3);
        return Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 9,
          children: [
            if (room >= (compact ? 150 : 108)) section.art(compact ? 34 : 49),
            Flexible(
              child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            if (count != null && count! > 0 && room > 186)
              DecoratedBox(
                decoration: ShapeDecoration(
                  color: scheme.primary.withValues(alpha: .12),
                  shape: AppShape.full,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  child: Text(
                    '$count',
                    maxLines: 1,
                    style: AppTextStyle.footnote
                        .of(context, emphasized: true)
                        .toTabular
                        .copyWith(color: scheme.onSurface),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// One cached sky per theme. The top of each page fades into a plain canvas
/// so long lists do not compete with the image as they scroll.
class NianBackdrop extends StatelessWidget {
  const NianBackdrop({super.key, required this.child, this.panel = false});

  final Widget child;
  final bool panel;

  static AssetImage image(bool dark) =>
      AssetImage('assets/images/nian/sky-${dark ? 'night' : 'day'}.webp');

  @override
  Widget build(BuildContext context) {
    final palette = AetherGlassPalette.of(context);
    final dark = palette.isDark;
    final canvas = palette.canvasBase;
    final base = panel ? palette.cardGradientTop.withValues(alpha: 1) : canvas;
    final art = Image(
      image: image(dark),
      fit: BoxFit.cover,
      alignment: Alignment.centerRight,
      excludeFromSemantics: true,
    );
    return Stack(
      fit: panel ? StackFit.passthrough : StackFit.expand,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: panel
                  ? const BoxDecoration()
                  : BoxDecoration(color: base),
              child: Align(
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: double.infinity,
                  height: panel ? double.infinity : 360,
                  child: DecoratedBox(
                    position: DecorationPosition.foreground,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: panel
                            ? AlignmentDirectional.centerStart
                            : Alignment.topCenter,
                        end: panel
                            ? AlignmentDirectional.centerEnd
                            : Alignment.bottomCenter,
                        colors: panel
                            ? [
                                base.withValues(alpha: .98),
                                base.withValues(alpha: .85),
                                base.withValues(alpha: .15),
                              ]
                            : [
                                base.withValues(alpha: .18),
                                base.withValues(alpha: dark ? .72 : .6),
                                base,
                              ],
                        stops: const [0, .48, 1],
                      ),
                    ),
                    child: art,
                  ),
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// An illustrated empty page that fits Prism's typed empty-state slot. Prism
/// still handles its loading floor and transitions to and from the list.
class NianEmpty extends NullStatus {
  const NianEmpty({
    super.key,
    required this.section,
    required super.label,
    super.description,
    super.action,
    super.illustration = NullStatusIllustration.data,
  });

  NianEmpty.search(BuildContext context, {super.key})
    : section = NianSection.lookout,
      super(
        label: UiLocalizations.of(context).noSearchResults,
        illustration: Illustration.search,
      );

  final NianSection section;

  @override
  State<NianEmpty> createState() => _NianEmptyState();
}

class _NianEmptyState extends State<NianEmpty> {
  late final ScrollController _controller;

  @override
  void initState() {
    super.initState();
    _controller = sheetScrollController(context);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final padding = EdgeInsets.fromLTRB(
      24,
      context.contentTopPadding,
      24,
      context.bottomInset + 20,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final room = (constraints.maxHeight - padding.vertical).clamp(
          0.0,
          double.infinity,
        );
        final size = (room * .32).clamp(70.0, 170.0);
        return SingleChildScrollView(
          controller: _controller,
          padding: padding,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: room),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 340),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    widget.section.art(size),
                    const SizedBox(height: 14),
                    if (widget.label case final label?)
                      Text(
                        label,
                        textAlign: TextAlign.center,
                        style: AppTextStyle.headline.of(
                          context,
                          emphasized: true,
                        ),
                      ),
                    if (widget.description case final description?) ...[
                      const SizedBox(height: 8),
                      Text(
                        description,
                        textAlign: TextAlign.center,
                        style: AppTextStyle.subheadline
                            .of(context)
                            .copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                    if (widget.action case final action?) ...[
                      const SizedBox(height: 20),
                      Theme(
                        data: Theme.of(
                          context,
                        ).copyWith(visualDensity: VisualDensity.standard),
                        child: action,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
