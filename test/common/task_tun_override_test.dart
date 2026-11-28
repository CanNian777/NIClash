import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

const _overrides = ProfileOverrides(
  tun: ProfileTun(
    mtu: 1400,
    disableIcmpForwarding: true,
    excludeInterface: ['docker0'],
  ),
  tunOverrideKeys: {
    TunOverrideKey.mtu,
    TunOverrideKey.disableIcmpForwarding,
    TunOverrideKey.excludeInterface,
  },
);

Future<YamlMap> _configOf({
  required Map<String, dynamic> rawConfig,
  ProfileOverrides overrides = _overrides,
  bool bypassPrivateRoute = false,
  String? defaultTunDnsMode,
}) async {
  final result = await makeRealProfileTask(
    MakeRealProfileState(
      profilesPath: '/profiles',
      profileId: 1,
      rawConfig: rawConfig,
      realPatchConfig: const PatchClashConfig(),
      overrides: overrides,
      bypassPrivateRoute: bypassPrivateRoute,
      appendSystemDns: false,
      defaultTunDnsMode: defaultTunDnsMode,
      proxyGroups: const [],
      rules: const [],
      addedRules: const [],
      defaultUA: 'FlClash-Test',
    ),
  );
  return loadYaml(result.yaml) as YamlMap;
}

Future<YamlMap> _tunOf({
  required Map<String, dynamic> rawConfig,
  ProfileOverrides overrides = _overrides,
  bool bypassPrivateRoute = false,
  String? defaultTunDnsMode,
}) async {
  final config = await _configOf(
    rawConfig: rawConfig,
    overrides: overrides,
    bypassPrivateRoute: bypassPrivateRoute,
    defaultTunDnsMode: defaultTunDnsMode,
  );
  return config['tun'] as YamlMap;
}

void main() {
  test('fills the default DNS mode only where the profile leaves it', () async {
    final filled = await _tunOf(rawConfig: {}, defaultTunDnsMode: 'native');
    final blank = await _tunOf(
      rawConfig: {
        'tun': {'dns-mode': ''},
      },
      defaultTunDnsMode: 'native',
    );
    final picked = await _tunOf(
      rawConfig: {
        'tun': {'dns-mode': 'disabled'},
      },
      defaultTunDnsMode: 'native',
    );
    final untouched = await _tunOf(rawConfig: {});

    expect(filled['dns-mode'], 'native');
    expect(blank['dns-mode'], 'native');
    expect(picked['dns-mode'], 'disabled');
    expect(untouched.containsKey('dns-mode'), isFalse);
  });

  test('writes the selected keys beside the network settings', () async {
    final tun = await _tunOf(rawConfig: {});

    expect(tun['disable-icmp-forwarding'], true);
    expect(tun['exclude-interface'], ['docker0']);
    expect(tun['mtu'], 1400);
  });

  test('replaces the same keys of the profile and keeps the rest', () async {
    final tun = await _tunOf(
      rawConfig: {
        'tun': {
          'exclude-interface': ['eth1'],
          'include-uid': [1000],
        },
      },
    );

    expect(tun['exclude-interface'], ['docker0']);
    expect(tun['include-uid'], [1000]);
  });

  test('hijacks every port 53 query over the profile unless a key is '
      'picked', () async {
    const profileHijack = {
      'tun': {
        'dns-hijack': ['198.18.0.2:53'],
      },
    };
    final tun = await _tunOf(
      rawConfig: profileHijack,
      overrides: const ProfileOverrides(),
    );
    final picked = await _tunOf(
      rawConfig: profileHijack,
      overrides: const ProfileOverrides(
        tun: ProfileTun(dnsHijack: ['tcp://any:53']),
        tunOverrideKeys: {TunOverrideKey.dnsHijack},
      ),
    );

    expect(tun['dns-hijack'], defaultDnsHijack);
    expect(tun['dns-hijack'], containsAll(['any:53', 'tcp://any:53']));
    expect(picked['dns-hijack'], ['tcp://any:53']);
  });

  test(
    'excludes desktop private ranges without blackholing TUN IPv6 ULA',
    () async {
      final tun = await _tunOf(
        rawConfig: {
          'tun': {
            'route-exclude-address': ['100.64.0.0/10'],
          },
        },
        overrides: const ProfileOverrides(),
        bypassPrivateRoute: true,
      );

      expect(tun['route-exclude-address'], [
        '100.64.0.0/10',
        ...desktopPrivateRouteAddress,
      ]);
      expect(tun['route-exclude-address'], isNot(contains('fc00::/7')));
    },
  );

  test(
    'fills default fake-ip-range6 for IPv6 fake-ip unless overridden',
    () async {
      final filled = await _configOf(
        rawConfig: {
          'dns': {'enable': true, 'ipv6': true, 'enhanced-mode': 'fake-ip'},
        },
        overrides: const ProfileOverrides(),
      );
      final kept = await _configOf(
        rawConfig: {
          'dns': {
            'enable': true,
            'ipv6': true,
            'enhanced-mode': 'fake-ip',
            'fake-ip-range6': 'fc00::/18',
          },
        },
        overrides: const ProfileOverrides(),
      );
      final cleared = await _configOf(
        rawConfig: {
          'dns': {'enable': true, 'ipv6': true, 'enhanced-mode': 'fake-ip'},
        },
        overrides: const ProfileOverrides(
          dns: Dns(fakeIpRange6: ''),
          dnsOverrideKeys: {DnsOverrideKey.fakeIpRange6},
        ),
      );

      expect((filled['dns'] as YamlMap)['fake-ip-range6'], defaultFakeIpRange6);
      expect((kept['dns'] as YamlMap)['fake-ip-range6'], 'fc00::/18');
      expect((cleared['dns'] as YamlMap)['fake-ip-range6'], '');
    },
  );

  test('leaves the profile alone without picked keys', () async {
    final tun = await _tunOf(
      rawConfig: {
        'tun': {
          'mtu': 1500,
          'exclude-interface': ['eth1'],
        },
      },
      overrides: const ProfileOverrides(
        tun: ProfileTun(disableIcmpForwarding: true),
      ),
    );

    expect(tun['mtu'], 1500);
    expect(tun['exclude-interface'], ['eth1']);
    expect(tun.containsKey('disable-icmp-forwarding'), isFalse);
  });
}
