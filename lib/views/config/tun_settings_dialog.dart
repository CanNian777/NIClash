import 'dart:ui' as ui;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Editable draft backing the desktop TUN settings dialog.
class TunSettingsDraft {
  const TunSettingsDraft({
    required this.stack,
    required this.dnsMode,
    required this.device,
    required this.autoRoute,
    required this.strictRoute,
    required this.autoDetectInterface,
    required this.dnsHijack,
    required this.mtu,
    required this.routeExcludeAddress,
  });

  final TunStack stack;
  final String dnsMode;
  final String device;
  final bool autoRoute;
  final bool strictRoute;
  final bool autoDetectInterface;
  final List<String> dnsHijack;
  final int mtu;
  final List<String> routeExcludeAddress;

  factory TunSettingsDraft.fromConfig(PatchClashConfig config) {
    final keys = config.tunOverrideKeys;
    final override = config.tunOverride;
    final rawDnsMode = keys.contains(TunOverrideKey.dnsMode)
        ? override.dnsMode
        : '';
    return TunSettingsDraft(
      stack: config.tun.stack,
      dnsMode: tunDnsModes.contains(rawDnsMode) ? rawDnsMode : '',
      device: config.tun.device.trim().isEmpty ? appName : config.tun.device,
      autoRoute: config.tun.autoRoute,
      strictRoute: keys.contains(TunOverrideKey.strictRoute)
          ? override.strictRoute
          : false,
      autoDetectInterface: keys.contains(TunOverrideKey.autoDetectInterface)
          ? override.autoDetectInterface
          : true,
      dnsHijack: keys.contains(TunOverrideKey.dnsHijack)
          ? List<String>.from(override.dnsHijack)
          : List<String>.from(defaultDnsHijack),
      mtu: keys.contains(TunOverrideKey.mtu) ? override.mtu : defaultTunMtu,
      routeExcludeAddress: keys.contains(TunOverrideKey.routeExcludeAddress)
          ? List<String>.from(override.routeExcludeAddress)
          : const [],
    );
  }

  factory TunSettingsDraft.defaults() {
    return TunSettingsDraft(
      stack: platformDefaultTunStack,
      dnsMode: '',
      device: appName,
      autoRoute: true,
      strictRoute: false,
      autoDetectInterface: true,
      dnsHijack: List<String>.from(defaultDnsHijack),
      mtu: defaultTunMtu,
      routeExcludeAddress: const [],
    );
  }
}

/// Applies [draft] onto [config] cleanly, keeping override keys minimal when
/// values match defaults while honoring explicit user overrides.
PatchClashConfig applyTunSettingsDraft(
  PatchClashConfig config,
  TunSettingsDraft draft,
) {
  final normalizedDevice = draft.device.trim().isEmpty
      ? appName
      : draft.device.trim();
  final normalizedHijack = [
    for (final item in draft.dnsHijack)
      if (item.trim().isNotEmpty) item.trim(),
  ];
  final effectiveHijack = normalizedHijack.isEmpty
      ? defaultDnsHijack
      : normalizedHijack;
  final normalizedExcludes = <String>[];
  for (final item in draft.routeExcludeAddress) {
    final value = item.trim();
    if (value.isNotEmpty && !normalizedExcludes.contains(value)) {
      normalizedExcludes.add(value);
    }
  }
  final effectiveMtu = draft.mtu.clamp(minTunMtu, maxTunMtu);

  final nextKeys = Set<TunOverrideKey>.from(config.tunOverrideKeys);

  void toggleKey(TunOverrideKey key, bool keep) {
    if (keep) {
      nextKeys.add(key);
    } else {
      nextKeys.remove(key);
    }
  }

  toggleKey(TunOverrideKey.dnsMode, draft.dnsMode.isNotEmpty);
  toggleKey(TunOverrideKey.autoDetectInterface, !draft.autoDetectInterface);
  toggleKey(TunOverrideKey.strictRoute, draft.strictRoute);
  toggleKey(
    TunOverrideKey.dnsHijack,
    !stringListEquality.equals(effectiveHijack, defaultDnsHijack),
  );
  toggleKey(TunOverrideKey.mtu, effectiveMtu != defaultTunMtu);
  toggleKey(TunOverrideKey.routeExcludeAddress, normalizedExcludes.isNotEmpty);

  return config.copyWith(
    tun: config.tun.copyWith(
      stack: draft.stack,
      device: normalizedDevice,
      autoRoute: draft.autoRoute,
    ),
    tunOverride: config.tunOverride.copyWith(
      dnsMode: draft.dnsMode,
      autoDetectInterface: draft.autoDetectInterface,
      strictRoute: draft.strictRoute,
      dnsHijack: effectiveHijack,
      mtu: effectiveMtu,
      routeExcludeAddress: normalizedExcludes,
    ),
    tunOverrideKeys: nextKeys,
  );
}

List<String> parseDnsHijackInput(String raw) {
  return [
    for (final token in raw.split(RegExp(r'[\n,;，；]+')))
      if (token.trim().isNotEmpty) token.trim(),
  ];
}

Future<bool?> showTunSettingsDialog(BuildContext context) {
  return dialogs.showCommonDialog<bool>(
    context: context,
    child: const TunSettingsDialog(),
  );
}

class TunSettingsDialog extends ConsumerStatefulWidget {
  const TunSettingsDialog({super.key});

  @override
  ConsumerState<TunSettingsDialog> createState() => _TunSettingsDialogState();
}

class _TunSettingsDialogState extends ConsumerState<TunSettingsDialog> {
  late TunStack _stack;
  late String _dnsMode;
  late bool _autoRoute;
  late bool _strictRoute;
  late bool _autoDetectInterface;
  late List<String> _routeExcludes;

  late final TextEditingController _deviceController;
  late final TextEditingController _dnsHijackController;
  late final TextEditingController _mtuController;
  late final TextEditingController _cidrInputController;
  late final TextEditingController _cidrBatchController;

  bool _batchExcludeMode = false;
  bool _showDnsModeHint = false;
  String? _deviceError;
  String? _mtuError;
  String? _cidrError;

  @override
  void initState() {
    super.initState();
    final draft = TunSettingsDraft.fromConfig(
      ref.read(patchClashConfigProvider),
    );
    _stack = draft.stack;
    _dnsMode = draft.dnsMode;
    _autoRoute = draft.autoRoute;
    _strictRoute = draft.strictRoute;
    _autoDetectInterface = draft.autoDetectInterface;
    _routeExcludes = List<String>.from(draft.routeExcludeAddress);

    _deviceController = TextEditingController(text: draft.device);
    _dnsHijackController = TextEditingController(
      text: draft.dnsHijack.join(', '),
    );
    _mtuController = TextEditingController(text: '${draft.mtu}');
    _cidrInputController = TextEditingController();
    _cidrBatchController = TextEditingController(
      text: _routeExcludes.join('\n'),
    );
  }

  @override
  void dispose() {
    _deviceController.dispose();
    _dnsHijackController.dispose();
    _mtuController.dispose();
    _cidrInputController.dispose();
    _cidrBatchController.dispose();
    super.dispose();
  }

  bool get _isZh =>
      Localizations.localeOf(context).languageCode.toLowerCase().startsWith('zh');

  String _t(String zh, String en) => _isZh ? zh : en;

  void _resetToDefaults() {
    final defaults = TunSettingsDraft.defaults();
    setState(() {
      _stack = defaults.stack;
      _dnsMode = defaults.dnsMode;
      _autoRoute = defaults.autoRoute;
      _strictRoute = defaults.strictRoute;
      _autoDetectInterface = defaults.autoDetectInterface;
      _routeExcludes = List<String>.from(defaults.routeExcludeAddress);
      _deviceController.text = defaults.device;
      _dnsHijackController.text = defaults.dnsHijack.join(', ');
      _mtuController.text = '${defaults.mtu}';
      _cidrInputController.clear();
      _cidrBatchController.clear();
      _deviceError = null;
      _mtuError = null;
      _cidrError = null;
    });
  }

  void _toggleBatchExcludeMode() {
    if (_batchExcludeMode) {
      final parsed = _parseBatchCidrs(_cidrBatchController.text);
      if (parsed == null) {
        return;
      }
      setState(() {
        _routeExcludes = parsed;
        _cidrError = null;
        _batchExcludeMode = false;
      });
    } else {
      setState(() {
        _cidrBatchController.text = _routeExcludes.join('\n');
        _cidrError = null;
        _batchExcludeMode = true;
      });
    }
  }

  List<String>? _parseBatchCidrs(String raw) {
    final l = context.appLocalizations;
    final items = <String>[];
    for (final line in raw.split(RegExp(r'[\r\n,;]+'))) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      final error = validateCidr(trimmed, l);
      if (error != null) {
        setState(() {
          _cidrError = _t(
            '无效网段 "$trimmed"：仅支持 IPv4/IPv6 CIDR',
            'Invalid CIDR "$trimmed": IPv4/IPv6 CIDR only',
          );
        });
        return null;
      }
      if (!items.contains(trimmed)) {
        items.add(trimmed);
      }
    }
    return items;
  }

  void _addSingleCidr() {
    final trimmed = _cidrInputController.text.trim();
    if (trimmed.isEmpty) {
      return;
    }
    final error = validateCidr(trimmed, context.appLocalizations);
    if (error != null) {
      setState(() {
        _cidrError = _t(
          '仅支持 IPv4/IPv6 CIDR，例如 192.168.0.0/16 或 fd00::/8',
          'IPv4/IPv6 CIDR only, e.g. 192.168.0.0/16 or fd00::/8',
        );
      });
      return;
    }
    setState(() {
      if (!_routeExcludes.contains(trimmed)) {
        _routeExcludes = [..._routeExcludes, trimmed];
      }
      _cidrInputController.clear();
      _cidrError = null;
    });
  }

  void _removeCidr(String cidr) {
    setState(() {
      _routeExcludes = [
        for (final item in _routeExcludes)
          if (item != cidr) item,
      ];
      _cidrError = null;
    });
  }

  void _save() {
    final device = _deviceController.text.trim();
    if (device.isEmpty) {
      setState(() {
        _deviceError = _t('请输入虚拟网卡名称', 'Please enter a TUN device name');
      });
      return;
    }
    final mtu = int.tryParse(_mtuController.text.trim());
    if (mtu == null || mtu < minTunMtu || mtu > maxTunMtu) {
      setState(() {
        _mtuError = _t(
          'MTU 范围需在 $minTunMtu – $maxTunMtu 之间',
          'MTU must be between $minTunMtu and $maxTunMtu',
        );
      });
      return;
    }

    var excludes = _routeExcludes;
    if (_batchExcludeMode) {
      final parsed = _parseBatchCidrs(_cidrBatchController.text);
      if (parsed == null) {
        return;
      }
      excludes = parsed;
    } else if (_cidrInputController.text.trim().isNotEmpty) {
      final pending = _cidrInputController.text.trim();
      final error = validateCidr(pending, context.appLocalizations);
      if (error != null) {
        setState(() {
          _cidrError = _t(
            '仅支持 IPv4/IPv6 CIDR，例如 192.168.0.0/16 或 fd00::/8',
            'IPv4/IPv6 CIDR only, e.g. 192.168.0.0/16 or fd00::/8',
          );
        });
        return;
      }
      if (!excludes.contains(pending)) {
        excludes = [...excludes, pending];
      }
    }

    final draft = TunSettingsDraft(
      stack: _stack,
      dnsMode: _dnsMode,
      device: device,
      autoRoute: _autoRoute,
      strictRoute: _strictRoute,
      autoDetectInterface: _autoDetectInterface,
      dnsHijack: parseDnsHijackInput(_dnsHijackController.text),
      mtu: mtu,
      routeExcludeAddress: excludes,
    );

    ref
        .read(patchClashConfigProvider.notifier)
        .update((state) => applyTunSettingsDraft(state, draft));
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final palette = AetherGlassPalette.of(context);
    final media = MediaQuery.sizeOf(context);
    final dialogWidth = (media.width - 32).clamp(320.0, 560.0);
    final maxBodyHeight = (media.height - 180).clamp(260.0, 640.0);

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: dialogWidth),
        child: ClipPath(
          clipper: ShapeBorderClipper(shape: AppShape.all(26)),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 28, sigmaY: 28),
            child: AetherGlassCard(
              radius: 26,
              elevated: true,
              padding: EdgeInsets.zero,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(context, colorScheme, palette),
                  _buildDivider(palette),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: maxBodyHeight),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 14,
                        children: [
                          _GlassGroup(
                            children: [
                              _LabeledRow(
                                label: _t('TUN 模式堆栈', 'TUN Stack'),
                                trailing: _GlassSegmentedControl<TunStack>(
                                  value: _stack,
                                  options: const [
                                    (TunStack.system, 'System'),
                                    (TunStack.gvisor, 'GVisor'),
                                    (TunStack.mixed, 'Mixed'),
                                    (TunStack.mips, 'Mips'),
                                  ],
                                  onChanged: (value) =>
                                      setState(() => _stack = value),
                                ),
                              ),
                              _GroupDivider(palette: palette),
                              _LabeledRow(
                                label: _t('DNS 模式', 'DNS Mode'),
                                labelTrailing: Tooltip(
                                  message: _t(
                                    'Auto：自动；Disabled：禁用；Native：系统原生；Hijack：TUN 劫持',
                                    'Auto: default; Disabled: off; Native: OS native; Hijack: TUN hijack',
                                  ),
                                  child: PressSurface(
                                    fill: Colors.transparent,
                                    shape: AppShape.circle,
                                    onPressed: () => setState(
                                      () => _showDnsModeHint = !_showDnsModeHint,
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.all(4),
                                      child: GlyphIcon(
                                        AppGlyphs.info,
                                        size: 16,
                                        color: _showDnsModeHint
                                            ? colorScheme.primary
                                            : colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ),
                                trailing: _GlassSegmentedControl<String>(
                                  value: _dnsMode,
                                  options: const [
                                    ('', 'Auto'),
                                    ('disabled', 'Disabled'),
                                    ('native', 'Native'),
                                    ('hijack', 'Hijack'),
                                  ],
                                  onChanged: (value) =>
                                      setState(() => _dnsMode = value),
                                ),
                              ),
                              if (_showDnsModeHint)
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    14,
                                    0,
                                    14,
                                    12,
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    decoration: ShapeDecoration(
                                      color: colorScheme.primary.withValues(
                                        alpha: palette.isDark ? 0.14 : 0.08,
                                      ),
                                      shape: AppShape.all(12),
                                    ),
                                    child: Text(
                                      _t(
                                        'Auto 跟随配置或内核默认；Disabled 关闭 TUN DNS 接管；Native 使用系统原生 DNS；Hijack 强制由 TUN 劫持 DNS 流量。',
                                        'Auto follows profile/core defaults; Disabled turns off TUN DNS; Native uses OS DNS; Hijack intercepts DNS via TUN.',
                                      ),
                                      style: AppTextStyle.caption1
                                          .of(context)
                                          .copyWith(
                                            color: colorScheme.onSurfaceVariant,
                                          ),
                                    ),
                                  ),
                                ),
                              _GroupDivider(palette: palette),
                              _InputFieldRow(
                                label: _t('虚拟网卡名称', 'TUN Device'),
                                controller: _deviceController,
                                hintText: appName,
                                errorText: _deviceError,
                                onChanged: (_) {
                                  if (_deviceError != null) {
                                    setState(() => _deviceError = null);
                                  }
                                },
                              ),
                            ],
                          ),
                          _GlassGroup(
                            children: [
                              _SwitchRow(
                                label: _t('自动设置全局路由', 'Auto Route'),
                                value: _autoRoute,
                                onChanged: (value) =>
                                    setState(() => _autoRoute = value),
                              ),
                              _GroupDivider(palette: palette),
                              _SwitchRow(
                                label: _t('严格路由', 'Strict Route'),
                                value: _strictRoute,
                                onChanged: (value) =>
                                    setState(() => _strictRoute = value),
                              ),
                              _GroupDivider(palette: palette),
                              _SwitchRow(
                                label: _t(
                                  '自动选择流量出口接口',
                                  'Auto Detect Interface',
                                ),
                                value: _autoDetectInterface,
                                onChanged: (value) => setState(
                                  () => _autoDetectInterface = value,
                                ),
                              ),
                            ],
                          ),
                          _GlassGroup(
                            children: [
                              _InputFieldRow(
                                label: _t('DNS 劫持', 'DNS Hijack'),
                                controller: _dnsHijackController,
                                hintText: 'any:53, tcp://any:53',
                              ),
                              _GroupDivider(palette: palette),
                              _InputFieldRow(
                                label: _t('最大传输单元', 'MTU'),
                                controller: _mtuController,
                                hintText: '$defaultTunMtu',
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(5),
                                ],
                                errorText: _mtuError,
                                onChanged: (_) {
                                  if (_mtuError != null) {
                                    setState(() => _mtuError = null);
                                  }
                                },
                              ),
                            ],
                          ),
                          _buildRouteExcludeSection(
                            context,
                            colorScheme,
                            palette,
                          ),
                        ],
                      ),
                    ),
                  ),
                  _buildDivider(palette),
                  _buildFooter(context, colorScheme, palette),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    ColorScheme colorScheme,
    AetherGlassPalette palette,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 16, 14),
      child: Row(
        spacing: 12,
        children: [
          AetherIconBadge(
            glyph: AppGlyphs.vpn,
            colors: (
              Color.lerp(colorScheme.primary, Colors.white, 0.24)!,
              colorScheme.primary,
            ),
            size: 36,
            iconSize: 18,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _t('虚拟网卡模式', 'TUN Mode'),
                  style: AppTextStyle.title3.of(context, emphasized: true),
                ),
                Text(
                  _t(
                    '配置虚拟网卡堆栈、DNS 与路由策略',
                    'Configure TUN stack, DNS & routing policy',
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.caption1
                      .of(context)
                      .copyWith(color: colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          PressSurface(
            fill: colorScheme.primary.withValues(
              alpha: palette.isDark ? 0.16 : 0.09,
            ),
            shape: AppShape.full,
            onPressed: _resetToDefaults,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 5,
                children: [
                  GlyphIcon(
                    AppGlyphs.reset,
                    size: 14,
                    color: colorScheme.primary,
                  ),
                  Text(
                    _t('重置为默认值', 'Reset Defaults'),
                    style: AppTextStyle.caption1
                        .of(context, emphasized: true)
                        .copyWith(color: colorScheme.primary),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRouteExcludeSection(
    BuildContext context,
    ColorScheme colorScheme,
    AetherGlassPalette palette,
  ) {
    return _GlassGroup(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 10, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _t('排除自定义网段', 'Route Exclude Address'),
                      style: AppTextStyle.subheadline.of(
                        context,
                        emphasized: true,
                      ),
                    ),
                  ),
                  Tooltip(
                    message: _batchExcludeMode
                        ? _t('切换为列表编辑', 'Switch to list view')
                        : _t('切换为代码批量编辑', 'Switch to batch edit'),
                    child: PressSurface(
                      fill: _batchExcludeMode
                          ? colorScheme.primary.withValues(
                              alpha: palette.isDark ? 0.22 : 0.12,
                            )
                          : Colors.transparent,
                      shape: AppShape.all(10),
                      onPressed: _toggleBatchExcludeMode,
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: GlyphIcon(
                          AppGlyphs.code,
                          size: 17,
                          color: _batchExcludeMode
                              ? colorScheme.primary
                              : colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (_batchExcludeMode)
                TextField(
                  controller: _cidrBatchController,
                  minLines: 3,
                  maxLines: 5,
                  style: AppTextStyle.footnote.of(context),
                  decoration: InputDecoration(
                    hintText: '192.168.0.0/16\nfd00::/8',
                    errorText: _cidrError,
                  ),
                  onChanged: (_) {
                    if (_cidrError != null) {
                      setState(() => _cidrError = null);
                    }
                  },
                )
              else ...[
                if (_routeExcludes.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Text(
                      _t('空空如也', 'No custom excluded ranges'),
                      style: AppTextStyle.footnote
                          .of(context)
                          .copyWith(color: colorScheme.onSurfaceVariant),
                    ),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final cidr in _routeExcludes)
                        Container(
                          padding: const EdgeInsets.fromLTRB(10, 5, 6, 5),
                          decoration: ShapeDecoration(
                            color: colorScheme.primary.withValues(
                              alpha: palette.isDark ? 0.18 : 0.1,
                            ),
                            shape: AppShape.full,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            spacing: 4,
                            children: [
                              Text(
                                cidr,
                                style: AppTextStyle.caption1
                                    .of(context, emphasized: true)
                                    .copyWith(color: colorScheme.onSurface),
                              ),
                              PressSurface(
                                fill: Colors.transparent,
                                shape: AppShape.circle,
                                onPressed: () => _removeCidr(cidr),
                                child: Padding(
                                  padding: const EdgeInsets.all(2),
                                  child: GlyphIcon(
                                    AppGlyphs.close,
                                    size: 12,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _cidrInputController,
                        maxLines: 1,
                        decoration: InputDecoration(
                          hintText: '192.168.0.0/16',
                          errorText: _cidrError,
                        ),
                        onSubmitted: (_) => _addSingleCidr(),
                        onChanged: (_) {
                          if (_cidrError != null) {
                            setState(() => _cidrError = null);
                          }
                        },
                      ),
                    ),
                    PressSurface(
                      fill: palette.insetFill,
                      shape: AppShape.all(12),
                      onPressed: _addSingleCidr,
                      child: Container(
                        height: 44,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        alignment: Alignment.center,
                        child: Text(
                          _t('新建', 'Add'),
                          style: AppTextStyle.subheadline
                              .of(context, emphasized: true)
                              .copyWith(color: colorScheme.primary),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              Text(
                _t(
                  '仅支持 IPv4/IPv6 CIDR，例如 192.168.0.0/16 或 fd00::/8',
                  'Only IPv4/IPv6 CIDR supported, e.g. 192.168.0.0/16 or fd00::/8',
                ),
                style: AppTextStyle.caption2
                    .of(context)
                    .copyWith(color: colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFooter(
    BuildContext context,
    ColorScheme colorScheme,
    AetherGlassPalette palette,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        spacing: 10,
        children: [
          PressSurface(
            fill: palette.insetFill,
            shape: AppShape.full,
            onPressed: () => Navigator.of(context).pop(false),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
              child: Text(
                _t('取消', 'Cancel'),
                style: AppTextStyle.subheadline
                    .of(context, emphasized: true)
                    .copyWith(color: colorScheme.onSurfaceVariant),
              ),
            ),
          ),
          PressSurface(
            fill: colorScheme.primary,
            shape: AppShape.full,
            onPressed: _save,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 9),
              child: Text(
                _t('保存', 'Save'),
                style: AppTextStyle.subheadline
                    .of(context, emphasized: true)
                    .copyWith(color: colorScheme.onPrimary),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider(AetherGlassPalette palette) {
    return SizedBox(
      height: 1,
      child: ColoredBox(
        color: palette.isDark
            ? Colors.white.withValues(alpha: 0.08)
            : Colors.black.withValues(alpha: 0.06),
      ),
    );
  }
}

class _GlassGroup extends StatelessWidget {
  const _GlassGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final palette = AetherGlassPalette.of(context);
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: palette.insetFill,
        shape: RoundedSuperellipseBorder(
          borderRadius: const BorderRadius.all(Radius.circular(18)),
          side: BorderSide(
            color: palette.isDark
                ? Colors.white.withValues(alpha: 0.09)
                : Colors.black.withValues(alpha: 0.06),
            width: 0.8,
          ),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _GroupDivider extends StatelessWidget {
  const _GroupDivider({required this.palette});

  final AetherGlassPalette palette;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: SizedBox(
        height: 1,
        child: ColoredBox(
          color: palette.isDark
              ? Colors.white.withValues(alpha: 0.07)
              : Colors.black.withValues(alpha: 0.05),
        ),
      ),
    );
  }
}

class _LabeledRow extends StatelessWidget {
  const _LabeledRow({
    required this.label,
    required this.trailing,
    this.labelTrailing,
  });

  final String label;
  final Widget? labelTrailing;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final labelWidget = Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.subheadline.of(context, emphasized: true),
                ),
              ),
              ?labelTrailing,
            ],
          );
          final fittedTrailing = FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerEnd,
            child: trailing,
          );
          if (constraints.maxWidth < 460) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                labelWidget,
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: fittedTrailing,
                ),
              ],
            );
          }
          return Row(
            spacing: 12,
            children: [
              Expanded(child: labelWidget),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: constraints.maxWidth * 0.66,
                ),
                child: fittedTrailing,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _GlassSegmentedControl<T> extends StatelessWidget {
  const _GlassSegmentedControl({
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final T value;
  final List<(T, String)> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final palette = AetherGlassPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: ShapeDecoration(
        color: palette.isDark
            ? Colors.black.withValues(alpha: 0.24)
            : Colors.black.withValues(alpha: 0.055),
        shape: AppShape.all(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 2,
        children: [
          for (final (item, label) in options)
            _SegmentChip(
              label: label,
              selected: item == value,
              onTap: () => onChanged(item),
              colorScheme: colorScheme,
            ),
        ],
      ),
    );
  }
}

class _SegmentChip extends StatelessWidget {
  const _SegmentChip({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.colorScheme,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    return PressSurface(
      fill: selected ? colorScheme.primary : Colors.transparent,
      shape: AppShape.all(9),
      onPressed: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Text(
          label,
          style: AppTextStyle.caption1
              .of(context, emphasized: selected)
              .copyWith(
                color: selected
                    ? colorScheme.onPrimary
                    : colorScheme.onSurfaceVariant,
              ),
        ),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return PressSurface(
      fill: Colors.transparent,
      shape: AppShape.all(14),
      onPressed: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          spacing: 12,
          children: [
            Expanded(
              child: Text(
                label,
                style: AppTextStyle.subheadline.of(context, emphasized: true),
              ),
            ),
            Switch(value: value, onChanged: onChanged),
          ],
        ),
      ),
    );
  }
}

class _InputFieldRow extends StatelessWidget {
  const _InputFieldRow({
    required this.label,
    required this.controller,
    required this.hintText,
    this.keyboardType,
    this.inputFormatters,
    this.errorText,
    this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final String hintText;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final String? errorText;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        spacing: 14,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: AppTextStyle.subheadline.of(context, emphasized: true),
            ),
          ),
          Expanded(
            child: TextField(
              controller: controller,
              maxLines: 1,
              keyboardType: keyboardType,
              inputFormatters: inputFormatters,
              onChanged: onChanged,
              decoration: InputDecoration(
                hintText: hintText,
                errorText: errorText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
