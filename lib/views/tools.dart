import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/views/about.dart';
import 'package:fl_clash/views/access.dart';
import 'package:fl_clash/views/backup_and_restore.dart';
import 'package:fl_clash/views/config/general.dart';
import 'package:fl_clash/views/hotkey.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'config/advanced.dart';
import 'developer.dart';
import 'disclaimer.dart';
import 'theme.dart';

class _SettingsGlyph extends StatelessWidget {
  const _SettingsGlyph(this.glyph);
  final Glyph glyph;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: scheme.primary.withValues(alpha: .11),
        shape: AppShape.all(10),
      ),
      child: SizedBox.square(
        dimension: 30,
        child: Center(child: GlyphIcon(glyph, size: 18, color: scheme.primary)),
      ),
    );
  }
}

class ToolsView extends ConsumerStatefulWidget {
  const ToolsView({super.key});

  @override
  ConsumerState<ToolsView> createState() => _ToolViewState();
}

class _ToolViewState extends ConsumerState<ToolsView> {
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

  Widget _buildNavigationMenuItem(NavigationItem navigationItem) {
    return ListItem.open(
      leading: _SettingsGlyph(navigationItem.glyph),
      title: Text(navigationItem.label.label),
      widget: navigationItem.builder(context),
      forceFull: navigationItem.modes.contains(NavigationItemMode.moreFull),
    );
  }

  Widget _buildGroupedGlassCard(List<Widget> items) {
    final palette = AetherGlassPalette.of(context);
    return AetherGlassCard(
      radius: AetherRadius.card,
      padding: EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (index, item) in items.indexed) ...[
            if (index > 0)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 56),
                child: ColoredBox(
                  color: palette.hairline,
                  child: const SizedBox(height: 0.6, width: double.infinity),
                ),
              ),
            item,
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    final developerMode = ref.watch(
      appSettingProvider.select((state) => state.developerMode),
    );
    final moreItems = ref.watch(moreToolsSelectorStateProvider).navigationItems;

    return Scaffold(
      backgroundColor: Colors.transparent,
      title: appLocalizations.tools,
      body: ListView(
        key: toolsStoreKey,
        controller: _controller,
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: context.listInsets.page(
          top: context.contentTopPadding + 6,
          bottom: 24 + context.bottomInset,
        ),
        children: [
          const _AetherBrandBannerCard(),
          if (moreItems.isNotEmpty) ...[
            const SizedBox(height: 16),
            _buildGroupedGlassCard([
              for (final item in moreItems) _buildNavigationMenuItem(item),
            ]),
          ],
          const SizedBox(height: 18),
          AetherSectionHeader(title: appLocalizations.settings),
          _buildGroupedGlassCard([
            const _LocaleItem(),
            const _ThemeItem(),
            if (system.isDesktop) const _HotkeyItem(),
            if (system.isAndroid) const _AccessItem(),
            const _BackupItem(),
            const _AdvancedConfigItem(),
            const _GeneralItem(),
          ]),
          const SizedBox(height: 18),
          AetherSectionHeader(title: appLocalizations.other),
          _buildGroupedGlassCard([
            const _DisclaimerItem(),
            if (developerMode) const _DeveloperItem(),
          ]),
        ],
      ),
    );
  }
}

class _AetherBrandBannerCard extends StatelessWidget {
  const _AetherBrandBannerCard();

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final about = context.appLocalizations.about;
    return AetherGlassCard(
      radius: AetherRadius.card,
      padding: EdgeInsets.zero,
      onTap: () => BaseNavigator.push(context, const AboutView()),
      child: NianBackdrop(
        panel: true,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(22, 6, 14, 6),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = (constraints.maxWidth * .36).clamp(72.0, 144.0);
              return Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 10,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            appName,
                            style: AppTextStyle.title1.of(
                              context,
                              emphasized: true,
                            ),
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: 4,
                          children: [
                            Flexible(
                              child: Text(
                                about,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyle.subheadline
                                    .of(context, emphasized: true)
                                    .copyWith(color: scheme.onSurfaceVariant),
                              ),
                            ),
                            GlyphIcon(
                              AppGlyphs.chevronForward,
                              size: 15,
                              color: scheme.onSurfaceVariant,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  NianSection.tools.art(size),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _LocaleItem extends ConsumerWidget {
  const _LocaleItem();

  String _getLocaleString(BuildContext context, Locale? locale) {
    if (locale == null) return context.appLocalizations.defaultText;
    return locale.label;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(
      appSettingProvider.select((state) => state.locale),
    );
    final currentLocale = getLocaleForString(locale);
    return ListItem<Locale?>.options(
      leading: const _SettingsGlyph(AppGlyphs.language),
      title: Text(context.appLocalizations.language),
      options: [null, ...AppLocalizations.supportedLocales],
      onChanged: (Locale? locale) {
        ref
            .read(appSettingProvider.notifier)
            .update((state) => state.copyWith(locale: locale?.toString()));
      },
      textBuilder: (locale) => _getLocaleString(context, locale),
      value: currentLocale == null
          ? null
          : basicLocaleListResolution([
              currentLocale,
            ], AppLocalizations.supportedLocales),
    );
  }
}

class _ThemeItem extends StatelessWidget {
  const _ThemeItem();

  @override
  Widget build(BuildContext context) {
    return ListItem.open(
      leading: const _SettingsGlyph(AppGlyphs.paintbrush),
      title: Text(context.appLocalizations.theme),
      widget: const ThemeView(),
    );
  }
}

class _BackupItem extends StatelessWidget {
  const _BackupItem();

  @override
  Widget build(BuildContext context) {
    return ListItem.open(
      leading: const _SettingsGlyph(AppGlyphs.cloudSync),
      title: Text(context.appLocalizations.backupAndRestore),
      widget: const BackupAndRestore(),
    );
  }
}

class _HotkeyItem extends StatelessWidget {
  const _HotkeyItem();

  @override
  Widget build(BuildContext context) {
    return ListItem.open(
      leading: const _SettingsGlyph(AppGlyphs.keyboard),
      title: Text(context.appLocalizations.hotkeyManagement),
      widget: const HotKeyView(),
    );
  }
}

class _AccessItem extends StatelessWidget {
  const _AccessItem();

  @override
  Widget build(BuildContext context) {
    return ListItem.open(
      leading: const _SettingsGlyph(AppGlyphs.appsList),
      title: Text(context.appLocalizations.accessControl),
      widget: const AccessView(),
    );
  }
}

class _GeneralItem extends StatelessWidget {
  const _GeneralItem();

  @override
  Widget build(BuildContext context) {
    return ListItem.open(
      leading: const _SettingsGlyph(AppGlyphs.settings),
      title: Text(context.appLocalizations.general),
      widget: const GeneralView(),
    );
  }
}

class _AdvancedConfigItem extends StatelessWidget {
  const _AdvancedConfigItem();

  @override
  Widget build(BuildContext context) {
    return ListItem.open(
      leading: const _SettingsGlyph(AppGlyphs.wrench),
      title: Text(context.appLocalizations.advancedConfig),
      widget: const AdvancedConfigView(),
    );
  }
}

class _DisclaimerItem extends StatelessWidget {
  const _DisclaimerItem();

  @override
  Widget build(BuildContext context) {
    return ListItem.open(
      leading: const _SettingsGlyph(AppGlyphs.gavel),
      title: Text(context.appLocalizations.disclaimer),
      widget: const DisclaimerView(),
    );
  }
}

class _DeveloperItem extends StatelessWidget {
  const _DeveloperItem();

  @override
  Widget build(BuildContext context) {
    return ListItem.open(
      leading: const _SettingsGlyph(AppGlyphs.cpu),
      title: Text(context.appLocalizations.developerMode),
      widget: const DeveloperView(),
    );
  }
}
