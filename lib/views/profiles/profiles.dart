import 'dart:async';
import 'dart:math' as math;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/views/profiles/custom/custom.dart';
import 'package:fl_clash/views/profiles/extend/extend.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'add.dart';
import 'edit.dart';
import 'preview.dart';

const _profileCardPadding = EdgeInsets.all(16);
const _usageFooterMinGap = 10.0;
const _usageFooterStackGap = 2.0;

String _usagePercentText(SubscriptionInfo info) {
  final used = info.upload + info.download;
  final share = (used / info.total).clamp(0.0, 1.0).toDouble();
  return '${(share * 100).round()}%';
}

bool _shouldStackUsageFooter(
  BuildContext context, {
  required Profile profile,
  required double contentWidth,
}) {
  final info = profile.type == ProfileType.url
      ? profile.subscriptionInfo
      : null;
  final lastUpdateDate = profile.lastUpdateDate;
  if (info == null || info.total <= 0 || lastUpdateDate == null) {
    return false;
  }
  final measure = MeasureScope.of(context);
  final percentStyle = AppTextStyle.caption2
      .of(context, emphasized: true)
      .toTabular;
  final timeStyle = AppTextStyle.footnote.of(context).toLighter;
  final percentWidth = measure
      .computeTextSize(Text(_usagePercentText(info), style: percentStyle))
      .width;
  final timeText = lastUpdateDate.getLastUpdateTimeDesc(context, compact: true);
  final timeWidth = measure
      .computeTextSize(Text(timeText, style: timeStyle))
      .width;
  return percentWidth + _usageFooterMinGap + timeWidth + 2.0 > contentWidth;
}

double _profileItemHeightOf(
  BuildContext context,
  List<Profile> profiles, {
  required double itemWidth,
}) {
  final measure = MeasureScope.of(context);
  final titleHeight = measure.textHeight(AppTextStyle.headline);
  final subtitleHeight = measure.textHeight(AppTextStyle.caption1);
  final topBlock = math.max(36.0, titleHeight + 3 + subtitleHeight);
  final percentHeight = measure.textHeight(AppTextStyle.caption2);
  final trailingHeight = measure.textHeight(AppTextStyle.footnote);
  final singleLineFooter = math.max(percentHeight, trailingHeight);
  final cardPadding = Card.paddingOf(context, _profileCardPadding);
  final contentWidth = math.max(0.0, itemWidth - cardPadding.horizontal);
  final hasUsage = profiles.any(
    (profile) =>
        profile.type == ProfileType.url &&
        (profile.subscriptionInfo?.total ?? 0) > 0,
  );
  final stacksUsageFooter =
      hasUsage &&
      profiles.any(
        (profile) => _shouldStackUsageFooter(
          context,
          profile: profile,
          contentWidth: contentWidth,
        ),
      );
  final hasFooter =
      hasUsage ||
      profiles.any(
        (profile) =>
            profile.type != ProfileType.custom &&
            profile.lastUpdateDate != null,
      );
  final usageFooterHeight = stacksUsageFooter
      ? percentHeight + _usageFooterStackGap + trailingHeight
      : math.max(24.0, singleLineFooter);
  final extra = hasUsage
      ? 12.0 + 4.5 + 6.0 + usageFooterHeight
      : hasFooter
      ? 6.0 + math.max(24.0, singleLineFooter)
      : 0.0;
  return (cardPadding.vertical + topBlock + extra + 4.0).ceilToDouble();
}

class ProfilesView extends ConsumerStatefulWidget {
  const ProfilesView({super.key, this.picker = false});

  /// Clears the bar and opens at the top, for switching profiles from a sheet.
  final bool picker;

  @override
  ConsumerState<ProfilesView> createState() => _ProfilesViewState();
}

class _ProfilesViewState extends ConsumerState<ProfilesView> {
  bool _isUpdating = false;

  Future<void> _updateProfiles(List<Profile> profiles) async {
    if (_isUpdating == true) {
      return;
    }
    _isUpdating = true;
    final appLocalizations = context.appLocalizations;
    final profilesAction = ref.read(profilesActionProvider.notifier);
    final List<UpdatingMessage> messages = [];
    final updateProfiles = profiles.map<Future>((profile) async {
      if (profile.type != ProfileType.url) return;
      try {
        await profilesAction.updateProfile(profile, showLoading: true);
      } catch (e) {
        messages.add(
          UpdatingMessage(
            label: profile.realLabel,
            message: userFacingErrorMessage(e, appLocalizations),
          ),
        );
      }
    });
    await Future.wait(updateProfiles);
    dialogs.showFailures(messages);
    _isUpdating = false;
  }

  List<IconButtonData> _buildActions(List<Profile> profiles) {
    return profiles.isNotEmpty
        ? [
            IconButtonData(
              glyph: AppGlyphs.sync,
              onPressed: () {
                _updateProfiles(profiles);
              },
              tooltip: context.appLocalizations.update,
            ),
            IconButtonData(
              glyph: AppGlyphs.sort,
              onPressed: () {
                showNestedSheet(
                  context,
                  builder: (_) {
                    return ReorderableProfilesSheet(profiles: profiles);
                  },
                );
              },
              tooltip: context.appLocalizations.profilesSort,
            ),
          ]
        : [];
  }

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (_, ref, _) {
        final appLocalizations = context.appLocalizations;
        final isLoading = ref.watch(loadingProvider(LoadingTag.profiles));
        final state = ref.watch(profilesStateProvider);
        final spacing = cardSpacingOf(context, ref.watch(viewModeProvider));
        final picker = widget.picker;
        return Scaffold(
          backgroundColor: picker ? null : Colors.transparent,
          isLoading: isLoading,
          section: picker ? null : NianSection.profiles,
          sectionCount: state.profiles.length,
          title: appLocalizations.profiles,
          titleWidget: !picker && state.profiles.isEmpty
              ? Text(appLocalizations.profiles)
              : null,
          iconActions: picker ? const [] : _buildActions(state.profiles),
          actions: state.profiles.isEmpty || picker
              ? null
              : [
                  AddProfileMenu(
                    builder: (open) => IconButton(
                      tooltip: appLocalizations.addProfile,
                      onPressed: open,
                      icon: const GlyphIcon(AppGlyphs.addCircle),
                    ),
                  ),
                ],
          body: NullStatusSwitcher(
            isEmpty: state.profiles.isEmpty,
            nullStatus: NianEmpty(
              section: NianSection.envelope,
              label: appLocalizations.nullTip(appLocalizations.profiles),
              description: appLocalizations.nullProfileDesc,
              illustration: NullStatusIllustration.profile,
              action: AddProfileMenu(
                builder: (open) => TonalButton(
                  size: TonalButtonSize.bar,
                  glyph: AppGlyphs.addCircle,
                  label: appLocalizations.addProfile,
                  onPressed: open,
                ),
              ),
            ),
            child: _ProfilesGrid(
              profiles: state.profiles,
              currentProfileId: state.currentProfileId,
              spacing: spacing,
              revealsSelected: !picker,
            ),
          ),
        );
      },
    );
  }
}

class _ProfilesGrid extends ConsumerStatefulWidget {
  const _ProfilesGrid({
    required this.profiles,
    required this.currentProfileId,
    required this.spacing,
    required this.revealsSelected,
  });

  final List<Profile> profiles;
  final int? currentProfileId;
  final double spacing;
  final bool revealsSelected;

  @override
  ConsumerState<_ProfilesGrid> createState() => _ProfilesGridState();
}

class _ProfilesGridState extends ConsumerState<_ProfilesGrid> {
  ScrollController? _controller;
  var _revealed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_revealed ||
        !widget.revealsSelected ||
        !PageActivityScope.isActiveOf(context)) {
      return;
    }
    _revealed = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _revealSelected());
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  double get _horizontalPadding => context.listInsets.margin;

  EdgeInsets get _padding => EdgeInsets.only(
    left: _horizontalPadding,
    right: _horizontalPadding,
    top: context.contentTopPadding + 6,
    bottom: 24 + context.bottomInset,
  );

  int _columnsFor(double width) => getProfilesColumns(
    width - _horizontalPadding * 2,
    spacing: widget.spacing,
    minItemWidth: profileItemMinWidth.ap(context),
  );

  double _itemWidthFor(double width) {
    final columns = _columnsFor(width);
    return math.max(
      0.0,
      (width - _horizontalPadding * 2 - widget.spacing * (columns - 1)) /
          columns,
    );
  }

  double? _revealOffset({
    required double width,
    required double viewport,
    required double pixels,
    required double maxScrollExtent,
    required double itemHeight,
  }) {
    final index = widget.profiles.indexWhere(
      (profile) => profile.id == widget.currentProfileId,
    );
    if (index == -1) {
      return null;
    }
    final row = index ~/ _columnsFor(width);
    final atTop = row * (itemHeight + widget.spacing);
    final atBottom = atTop + _padding.vertical + itemHeight - viewport;
    if (pixels >= atBottom && pixels <= atTop) {
      return null;
    }
    return ((atTop + atBottom) / 2).clamp(0.0, maxScrollExtent);
  }

  /// A tab switch draws the page it brings in from a snapshot of its first
  /// frame, so a reveal after that frame would only show once the switch ends.
  double _initialOffset(Size size, double itemHeight) {
    if (!_revealed) {
      return 0;
    }
    final rows = (widget.profiles.length / _columnsFor(size.width)).ceil();
    final extent =
        _padding.vertical +
        rows * itemHeight +
        math.max(0, rows - 1) * widget.spacing;
    return _revealOffset(
          width: size.width,
          viewport: size.height,
          pixels: 0,
          maxScrollExtent: math.max(0, extent - size.height),
          itemHeight: itemHeight,
        ) ??
        0;
  }

  void _revealSelected() {
    final controller = _controller;
    if (!mounted || controller == null || !controller.hasClients) {
      return;
    }
    final position = controller.position;
    final width = context.size!.width;
    final offset = _revealOffset(
      width: width,
      viewport: position.viewportDimension,
      pixels: position.pixels,
      maxScrollExtent: position.maxScrollExtent,
      itemHeight: _profileItemHeightOf(
        context,
        widget.profiles,
        itemWidth: _itemWidthFor(width),
      ),
    );
    if (offset != null) {
      controller.jumpTo(offset);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profiles = widget.profiles;
    return LayoutBuilder(
      builder: (context, constraints) {
        final itemHeight = _profileItemHeightOf(
          context,
          profiles,
          itemWidth: _itemWidthFor(constraints.maxWidth),
        );
        _controller ??= sheetScrollController(
          context,
          initialScrollOffset: _initialOffset(constraints.biggest, itemHeight),
        );
        final columns = _columnsFor(constraints.maxWidth);
        return GridView.builder(
          key: profilesStoreKey,
          controller: _controller,
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: _padding,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: widget.spacing,
            crossAxisSpacing: widget.spacing,
            mainAxisExtent: itemHeight,
          ),
          itemCount: profiles.length,
          itemBuilder: (context, index) {
            final profile = profiles[index];
            return ProfileItem(
              key: ValueKey(profile.id),
              profile: profile,
              groupValue: widget.currentProfileId,
              onChanged: (profileId) {
                ref.read(currentProfileIdProvider.notifier).value = profileId;
              },
            );
          },
        );
      },
    );
  }
}

class ProfileItem extends ConsumerWidget {
  final Profile profile;
  final int? groupValue;
  final void Function(int? value) onChanged;

  const ProfileItem({
    super.key,
    required this.profile,
    required this.groupValue,
    required this.onChanged,
  });

  Future<void> _handleDeleteProfile(BuildContext context, WidgetRef ref) async {
    final profilesAction = ref.read(profilesActionProvider.notifier);
    final appLocalizations = context.appLocalizations;
    final users = await profilesAction.providerUsers(profile);
    final res = await dialogs.showMessage(
      title: appLocalizations.tip,
      message: TextSpan(
        text: users.isEmpty
            ? appLocalizations.deleteTip(appLocalizations.profile)
            : appLocalizations.providerInUse(
                profile.realLabel,
                users.map((item) => item.realLabel).join(', '),
              ),
      ),
      destructive: true,
      confirmText: appLocalizations.delete,
    );
    if (res != true) {
      return;
    }
    await profilesAction.deleteProfile(profile.id);
  }

  Future<void> _handlePreview(BuildContext context) async {
    unawaited(
      pushNestedPage<void>(context, PreviewProfileView(profile: profile)),
    );
  }

  Future updateProfile(WidgetRef ref) async {
    if (profile.type != ProfileType.url) return;
    await globalState.loadingRun(() async {
      await ref
          .read(profilesActionProvider.notifier)
          .updateProfile(profile, showLoading: true);
    }, tag: LoadingTag.profiles);
  }

  void _handleShowEditExtendPage(BuildContext context) {
    showNestedExtend(
      context,
      builder: (context) => EditProfileView(profile: profile),
    );
  }

  SubscriptionInfo? get _subscriptionInfo =>
      profile.type == ProfileType.url ? profile.subscriptionInfo : null;

  String _subtitle(BuildContext context) {
    final info = _subscriptionInfo;
    if (info != null && info.usage != null) {
      final used = info.upload + info.download;
      return '${used.traffic.show} / ${info.total.traffic.show}';
    }
    final appLocalizations = context.appLocalizations;
    return switch (profile.type) {
      ProfileType.url => appLocalizations.remote,
      ProfileType.file => appLocalizations.local,
      ProfileType.custom => appLocalizations.custom,
    };
  }

  Widget _buildTrailing(BuildContext context, {required bool isUpdating}) {
    return AnimatedSwitcher(
      duration: context.motionDuration(commonDuration),
      layoutBuilder: (currentChild, previousChildren) => Stack(
        alignment: AlignmentDirectional.centerEnd,
        children: [...previousChildren, ?currentChild],
      ),
      child: isUpdating
          ? const ActivityIndicator(key: ValueKey('updating'), size: 24)
          : LastUpdateTimeText(
              key: const ValueKey('lastUpdate'),
              lastUpdateDate: profile.lastUpdateDate,
              style: AppTextStyle.footnote.of(context).toLighter,
              compact: true,
            ),
    );
  }

  Future<void> _handleCopyLink(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: profile.url));
    if (context.mounted) {
      dialogs.showBanner(
        context.appLocalizations.copySuccess,
        level: BannerLevel.success,
      );
    }
  }

  Future<void> _handleExportFile(BuildContext context) async {
    final appLocalizations = context.appLocalizations;
    final res = await globalState.safeRun<bool>(() async {
      final mFile = await profile.file;
      final value = await picker.saveFile(
        profile.exportFileName,
        mFile.readAsBytesSync(),
      );
      if (value == null) return false;
      return true;
    }, title: appLocalizations.tip);
    if (res == true && context.mounted) {
      dialogs.showBanner(
        appLocalizations.exportSuccess,
        level: BannerLevel.success,
      );
    }
  }

  void _handlePushGenProfilePage(BuildContext context, int id) {
    BaseNavigator.push(context, ExtendView(profileId: id));
  }

  void _handlePushCustomProfilePage(BuildContext context, int id) {
    BaseNavigator.push(context, CustomProfileView(profileId: id));
  }

  void _handleEdit(BuildContext context) {
    if (profile.type == ProfileType.custom) {
      _handlePushCustomProfilePage(context, profile.id);
    } else {
      _handleShowEditExtendPage(context);
    }
  }

  List<PopupMenuItem> _menuItems(BuildContext context, WidgetRef ref) {
    final appLocalizations = context.appLocalizations;
    final isUrl = profile.type == ProfileType.url;
    final isCustom = profile.type == ProfileType.custom;
    return [
      PopupMenuItem(
        glyph: AppGlyphs.edit,
        label: appLocalizations.edit,
        onPressed: () => _handleEdit(context),
      ),
      if (isCustom) ...[
        PopupMenuItem(
          glyph: AppGlyphs.textShort,
          label: appLocalizations.rename,
          onPressed: () {
            renameProfile(context, ref, profile);
          },
        ),
        PopupMenuItem(
          glyph: AppGlyphs.eye,
          label: appLocalizations.runtimeConfig,
          onPressed: () {
            _handlePreview(context);
          },
        ),
      ] else
        PopupMenuItem(
          glyph: AppGlyphs.puzzle,
          label: appLocalizations.extend,
          onPressed: () {
            _handlePushGenProfilePage(context, profile.id);
          },
        ),
      if (isUrl)
        PopupMenuItem(
          glyph: AppGlyphs.sync,
          label: appLocalizations.sync,
          onPressed: () {
            updateProfile(ref);
          },
        ),
      if (!isCustom)
        PopupMenuItem(
          glyph: AppGlyphs.moreCircle,
          label: appLocalizations.more,
          subItems: [
            PopupMenuItem(
              glyph: AppGlyphs.eye,
              label: appLocalizations.runtimeConfig,
              onPressed: () {
                _handlePreview(context);
              },
            ),
            if (isUrl)
              PopupMenuItem(
                glyph: AppGlyphs.copy,
                label: appLocalizations.copyLink,
                onPressed: () {
                  _handleCopyLink(context);
                },
              ),
            if (isUrl)
              PopupMenuItem(
                glyph: AppGlyphs.qrCode,
                label: appLocalizations.qrcode,
                onPressed: () {
                  dialogs.showQrCode(
                    title: profile.realLabel,
                    data: profile.url,
                    message: appLocalizations.shareQrcodeTip,
                  );
                },
              ),
            PopupMenuItem(
              glyph: AppGlyphs.export,
              label: appLocalizations.exportFile,
              onPressed: () {
                _handleExportFile(context);
              },
            ),
          ],
        ),
      PopupMenuItem(
        danger: true,
        glyph: AppGlyphs.delete,
        label: appLocalizations.delete,
        onPressed: () {
          _handleDeleteProfile(context, ref);
        },
      ),
    ];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isUpdating = ref.watch(isUpdatingProvider(profile.updatingKey));
    final subscriptionInfo = _subscriptionInfo;
    final isSelected = profile.id == groupValue;
    final scheme = context.colorScheme;
    final palette = AetherGlassPalette.of(context, active: isSelected);
    final menuItems = isUpdating ? null : _menuItems(context, ref);
    final hasUsage = subscriptionInfo != null && subscriptionInfo.total > 0;
    final used = hasUsage
        ? subscriptionInfo.upload + subscriptionInfo.download
        : 0;
    final share = hasUsage
        ? (used / subscriptionInfo.total).clamp(0.0, 1.0).toDouble()
        : 0.0;

    return ContextMenuRegion(
      menuItems: menuItems,
      child: AetherGlassCard(
        key: Key(profile.id.toString()),
        radius: AetherRadius.card,
        active: isSelected,
        sky: isSelected,
        elevated: isSelected,
        padding: EdgeInsets.zero,
        child: Card(
          radius: AetherRadius.card,
          fill: Colors.transparent,
          isSelected: isSelected,
          padding: const EdgeInsets.all(16),
          onPressed: () {
            HapticFeedback.selectionClick();
            onChanged(profile.id);
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                spacing: 12,
                children: [
                  AetherIconBadge(
                    glyph: isSelected
                        ? AppGlyphs.checkCircle
                        : switch (profile.type) {
                            ProfileType.url => AppGlyphs.cloudDownload,
                            ProfileType.file => AppGlyphs.profiles,
                            ProfileType.custom => AppGlyphs.wrench,
                          },
                    colors: isSelected
                        ? AetherBadgeColors.teal
                        : switch (profile.type) {
                            ProfileType.url => AetherBadgeColors.blue,
                            ProfileType.file => AetherBadgeColors.indigo,
                            ProfileType.custom => AetherBadgeColors.violet,
                          },
                    size: 32,
                    iconSize: 18,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 3,
                      children: [
                        ChipTitle(
                          title: profile.realLabel,
                          expire: subscriptionInfo?.expireDate,
                          style: AppTextStyle.headline.of(
                            context,
                            emphasized: true,
                          ),
                        ),
                        Text(
                          _subtitle(context),
                          style: AppTextStyle.caption1
                              .of(context)
                              .toTabular
                              .copyWith(color: scheme.onSurfaceVariant),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  if (profile.type == ProfileType.custom)
                    _GroupsCountChip(profileId: profile.id)
                  else if (profile.type == ProfileType.url)
                    SizedBox.square(
                      dimension: 32,
                      child: isUpdating
                          ? const Center(child: ActivityIndicator(size: 16))
                          : PressSurface(
                              fill: palette.insetFill,
                              shape: AppShape.circle,
                              onPressed: () => updateProfile(ref),
                              child: Center(
                                child: GlyphIcon(
                                  AppGlyphs.sync,
                                  size: 15,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                    ),
                  if (menuItems != null)
                    PopupAnchor(
                      targetBuilder: (open) => SizedBox.square(
                        dimension: 32,
                        child: PressSurface(
                          fill: palette.insetFill,
                          shape: AppShape.circle,
                          onPressed: open,
                          child: Center(
                            child: GlyphIcon(
                              AppGlyphs.more,
                              size: 15,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                      popupBuilder: (_) => PopupMenu(items: menuItems),
                    ),
                ],
              ),
              if (hasUsage) ...[
                const SizedBox(height: 12),
                AetherGlassProgressBar(
                  gradient: share >= .9 ? null : nianMeterGradient,
                  value: share,
                  color: share >= 0.9 ? scheme.warning : scheme.primary,
                  height: 4.5,
                ),
                const SizedBox(height: 6),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final percentText = Text(
                      _usagePercentText(subscriptionInfo),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyle.caption2
                          .of(context, emphasized: true)
                          .toTabular
                          .copyWith(
                            color: share >= 0.9
                                ? scheme.warning
                                : scheme.onSurfaceVariant,
                          ),
                    );
                    final trailing = !isUpdating
                        ? _buildTrailing(context, isUpdating: false)
                        : null;
                    final stacked = _shouldStackUsageFooter(
                      context,
                      profile: profile,
                      contentWidth: constraints.maxWidth,
                    );
                    if (stacked) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        spacing: _usageFooterStackGap,
                        children: [
                          percentText,
                          if (trailing != null)
                            Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: trailing,
                            ),
                        ],
                      );
                    }
                    return Row(
                      spacing: _usageFooterMinGap,
                      children: [
                        percentText,
                        if (trailing != null)
                          Expanded(
                            child: Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: trailing,
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ] else if (profile.type != ProfileType.custom &&
                  profile.lastUpdateDate != null) ...[
                const SizedBox(height: 6),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: profile.type == ProfileType.url && isUpdating
                      ? const SizedBox(height: 24)
                      : _buildTrailing(context, isUpdating: isUpdating),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Square-cornered so a lone digit never reads as a second [SelectionBadge].
class _GroupsCountChip extends ConsumerWidget {
  const _GroupsCountChip({required this.profileId});

  final int profileId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(profileGroupsCountProvider(profileId)).value;
    if (count == null) {
      return const SizedBox.shrink();
    }
    final colorScheme = context.colorScheme;
    return Tooltip(
      message: context.appLocalizations.proxyGroupsCount(count, count.compact),
      child: TonalChip(
        label: count.compact,
        color: colorScheme.primary.opacity15,
        foregroundColor: colorScheme.primary,
      ),
    );
  }
}

class ReorderableProfilesSheet extends ConsumerStatefulWidget {
  final List<Profile> profiles;

  const ReorderableProfilesSheet({super.key, required this.profiles});

  @override
  ConsumerState<ReorderableProfilesSheet> createState() =>
      _ReorderableProfilesSheetState();
}

class _ReorderableProfilesSheetState
    extends ConsumerState<ReorderableProfilesSheet> {
  late List<Profile> profiles;

  @override
  void initState() {
    super.initState();
    profiles = List.from(widget.profiles);
  }

  Widget _buildItem(int index) {
    final position = ItemPosition.get(index, profiles.length);
    final profile = profiles[index];
    return ReorderDragStartListener(
      key: Key(profile.id.toString()),
      index: index,
      child: ItemPositionProvider(
        position: position,
        child: DecorationListItem(
          contentPadding: EdgeInsetsDirectional.only(
            start: context.listInsets.leading,
          ),
          trailing: SortHandle(index: index),
          title: Text(profile.realLabel),
        ),
      ),
    );
  }

  void _handleSave() {
    Navigator.of(context).pop();
    final latest = ref.read(profilesProvider);
    final ids = {for (final profile in profiles) profile.id};
    ref.read(profilesProvider.notifier).reorder([
      for (final profile in profiles) ?latest.getProfile(profile.id),
      for (final profile in latest)
        if (!ids.contains(profile.id)) profile,
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    return Scaffold(
      confirmationAction: IconButtonData(
        glyph: AppGlyphs.check,
        onPressed: _handleSave,
        tooltip: context.appLocalizations.save,
      ),
      body: PrismReorderableListView(
        padding: context.listInsets.page(
          top: context.contentTopPadding,
          bottom: 32 + context.bottomInset,
        ),
        proxyDecorator: (child, index, animation) {
          return commonProxyDecorator(_buildItem(index), index, animation);
        },
        onReorderItem: (oldIndex, newIndex) {
          setState(() {
            profiles = profiles.copyAndReorder(oldIndex, newIndex);
          });
        },
        itemBuilder: (_, index) {
          return _buildItem(index);
        },
        itemCount: profiles.length,
      ),
      title: appLocalizations.profilesSort,
    );
  }
}
