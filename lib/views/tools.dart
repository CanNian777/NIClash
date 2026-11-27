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

const _settingsBadgeSize = 28.0;
const _settingsIconSize = 15.0;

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

  (Color, Color) _badgeColorFor(PageLabel label) => switch (label) {
    PageLabel.requests => AetherBadgeColors.indigo,
    PageLabel.resources => AetherBadgeColors.teal,
    PageLabel.logs => AetherBadgeColors.orange,
    PageLabel.proxies => AetherBadgeColors.blue,
    PageLabel.profiles => AetherBadgeColors.violet,
    _ => AetherBadgeColors.slate,
  };

  Widget _buildNavigationMenuItem(NavigationItem navigationItem) {
    return ListItem.open(
      leading: AetherIconBadge(
        glyph: navigationItem.glyph,
        colors: _badgeColorFor(navigationItem.label),
        size: _settingsBadgeSize,
        iconSize: _settingsIconSize,
      ),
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
            const _InfoItem(),
          ]),
        ],
      ),
    );
  }
}

class _AetherBrandBannerCard extends ConsumerWidget {
  const _AetherBrandBannerCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = context.colorScheme;
    final appLocalizations = context.appLocalizations;
    final isStart = ref.watch(isStartProvider);
    final profile = ref.watch(currentProfileProvider);

    return AetherGlassCard(
      radius: AetherRadius.card,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      onTap: () => BaseNavigator.push(context, const AboutView()),
      child: Row(
        spacing: 14,
        children: [
          Image.asset(
            'assets/images/icon.png',
            width: 48,
            height: 48,
            fit: BoxFit.contain,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  appName,
                  style: AppTextStyle.headline.of(context, emphasized: true),
                ),
                Text(
                  profile?.realLabel ??
                      (isStart
                          ? appLocalizations.running
                          : appLocalizations.notRunning),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.footnote
                      .of(context)
                      .copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          GlyphIcon(
            AppGlyphs.chevronForward,
            size: 16,
            color: scheme.onSurfaceVariant,
          ),
        ],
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
      leading: const AetherIconBadge(
        glyph: AppGlyphs.language,
        colors: AetherBadgeColors.blue,
        size: _settingsBadgeSize,
        iconSize: _settingsIconSize,
      ),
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
      leading: const AetherIconBadge(
        glyph: AppGlyphs.paintbrush,
        colors: AetherBadgeColors.violet,
        size: _settingsBadgeSize,
        iconSize: _settingsIconSize,
      ),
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
      leading: const AetherIconBadge(
        glyph: AppGlyphs.cloudSync,
        colors: AetherBadgeColors.cyan,
        size: _settingsBadgeSize,
        iconSize: _settingsIconSize,
      ),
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
      leading: const AetherIconBadge(
        glyph: AppGlyphs.keyboard,
        colors: AetherBadgeColors.indigo,
        size: _settingsBadgeSize,
        iconSize: _settingsIconSize,
      ),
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
      leading: const AetherIconBadge(
        glyph: AppGlyphs.appsList,
        colors: AetherBadgeColors.emerald,
        size: _settingsBadgeSize,
        iconSize: _settingsIconSize,
      ),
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
      leading: const AetherIconBadge(
        glyph: AppGlyphs.settings,
        colors: AetherBadgeColors.slate,
        size: _settingsBadgeSize,
        iconSize: _settingsIconSize,
      ),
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
      leading: const AetherIconBadge(
        glyph: AppGlyphs.wrench,
        colors: AetherBadgeColors.indigo,
        size: _settingsBadgeSize,
        iconSize: _settingsIconSize,
      ),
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
      leading: const AetherIconBadge(
        glyph: AppGlyphs.gavel,
        colors: AetherBadgeColors.orange,
        size: _settingsBadgeSize,
        iconSize: _settingsIconSize,
      ),
      title: Text(context.appLocalizations.disclaimer),
      widget: const DisclaimerView(),
    );
  }
}

class _InfoItem extends StatelessWidget {
  const _InfoItem();

  @override
  Widget build(BuildContext context) {
    return ListItem.open(
      leading: const AetherIconBadge(
        glyph: AppGlyphs.info,
        colors: AetherBadgeColors.blue,
        size: _settingsBadgeSize,
        iconSize: _settingsIconSize,
      ),
      title: Text(context.appLocalizations.about),
      widget: const AboutView(),
    );
  }
}

class _DeveloperItem extends StatelessWidget {
  const _DeveloperItem();

  @override
  Widget build(BuildContext context) {
    return ListItem.open(
      leading: const AetherIconBadge(
        glyph: AppGlyphs.cpu,
        colors: AetherBadgeColors.rose,
        size: _settingsBadgeSize,
        iconSize: _settingsIconSize,
      ),
      title: Text(context.appLocalizations.developerMode),
      widget: const DeveloperView(),
    );
  }
}
