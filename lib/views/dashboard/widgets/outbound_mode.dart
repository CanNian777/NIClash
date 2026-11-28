import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:fl_clash/views/dashboard/layout.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/widgets.dart';

import 'card.dart';

Glyph _glyphOf(Mode mode) => switch (mode) {
  Mode.rule => AppGlyphs.rules,
  Mode.global => AppGlyphs.proxies,
  Mode.direct => AppGlyphs.target,
};

void _changeMode(WidgetRef ref, Mode mode) {
  ref.read(setupActionProvider.notifier).changeMode(mode);
}

class OutboundModeCard extends ConsumerWidget {
  const OutboundModeCard({super.key});

  static const _outer = 22.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(
      patchClashConfigProvider.select((state) => state.mode),
    );
    final palette = AetherGlassPalette.of(context);
    final style = AppTextStyle.footnote.of(context, emphasized: true);
    return DashboardCard(
      semanticLabel: context.appLocalizations.outboundMode,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Column(
        children: [
          DashboardCardHeader(
            glyph: AppGlyphs.split,
            title: context.appLocalizations.outbound,
          ),
          const SizedBox(height: 10),
          DecoratedBox(
            decoration: ShapeDecoration(
              color: palette.pillTrack,
              shape: AppShape.all(_outer + 4).copyWith(
                side: BorderSide(
                  color: palette.rimMid.withValues(alpha: 0.4),
                  width: 0.75,
                ),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: ConnectedButtonGroup(
                children: [
                  for (final (index, item) in Mode.values.indexed)
                    Expanded(
                      child: ConnectedButton(
                        selected: item == mode,
                        first: index == 0,
                        last: index == Mode.values.length - 1,
                        outer: _outer,
                        inner: 12,
                        background: palette.insetFill,
                        semanticLabel: item.label,
                        onTap: () => _changeMode(ref, item),
                        builder: (foreground) => SizedBox(
                          height: 44,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              spacing: 5,
                              children: [
                                GlyphIcon(
                                  _glyphOf(item),
                                  size: 16,
                                  color: foreground,
                                ),
                                Flexible(
                                  child: Text(
                                    item.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: style.copyWith(color: foreground),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The desktop control bar's Liquid Glass mode capsule, matching the iOS 26
/// recessed pill track aesthetic of the mobile card.
class OutboundModeBar extends ConsumerWidget {
  const OutboundModeBar({super.key});

  static const _inset = 4.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final density = DashboardDensityScope.of(context);
    final mode = ref.watch(
      patchClashConfigProvider.select((state) => state.mode),
    );
    final palette = AetherGlassPalette.of(context);
    final appLocalizations = context.appLocalizations;
    final outer = (dashboardCardRadius(density) - _inset - 4).clamp(14.0, 22.0);
    final style = AppTextStyle.footnote.of(context, emphasized: true);
    return DashboardCard(
      semanticLabel: appLocalizations.outboundMode,
      padding: const EdgeInsets.all(_inset),
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: palette.pillTrack,
          shape: AppShape.all(outer + 4).copyWith(
            side: BorderSide(
              color: palette.rimMid.withValues(alpha: 0.42),
              width: 0.75,
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: ConnectedButtonGroup(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, item) in Mode.values.indexed)
                Expanded(
                  child: ConnectedButton(
                    selected: item == mode,
                    first: index == 0,
                    last: index == Mode.values.length - 1,
                    outer: outer,
                    inner: 11,
                    background: palette.insetFill,
                    semanticLabel: item.label,
                    onTap: () => _changeMode(ref, item),
                    builder: (foreground) => Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        spacing: 6,
                        children: [
                          GlyphIcon(
                            _glyphOf(item),
                            size: 16,
                            color: foreground,
                          ),
                          Flexible(
                            child: Text(
                              item.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: style.copyWith(color: foreground),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
