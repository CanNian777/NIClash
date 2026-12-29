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

class OutboundModeCard extends StatelessWidget {
  const OutboundModeCard({super.key, this.embedded = false});
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final bar = SizedBox(
      height: 52 * DashboardDensityScope.scaleOf(context),
      child: const _ModeSelector(),
    );
    if (embedded) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: bar,
      );
    }
    return DashboardCard(
      semanticLabel: context.appLocalizations.outboundMode,
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      child: bar,
    );
  }
}

/// One set of controls for the phone card, desktop strip and network panel.
class OutboundModeBar extends StatelessWidget {
  const OutboundModeBar({super.key, this.embedded = false});
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    if (embedded) return const _ModeSelector();
    return DashboardCard(
      semanticLabel: context.appLocalizations.outboundMode,
      padding: const EdgeInsets.all(4),
      child: const _ModeSelector(),
    );
  }
}

class _ModeSelector extends ConsumerWidget {
  const _ModeSelector();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(
      patchClashConfigProvider.select((state) => state.mode),
    );
    final palette = AetherGlassPalette.of(context);
    final style = AppTextStyle.footnote.of(context, emphasized: true);
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: palette.pillTrack,
        shape: AppShape.all(17),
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
                  outer: 14,
                  inner: 9,
                  background: Colors.transparent,
                  semanticLabel: item.label,
                  onTap: () => _changeMode(ref, item),
                  builder: (foreground) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: 5,
                      children: [
                        GlyphIcon(_glyphOf(item), size: 16, color: foreground),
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
    );
  }
}
