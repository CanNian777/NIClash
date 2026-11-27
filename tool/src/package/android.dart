import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:fl_clash/common/release_asset.dart';
import 'package:fl_clash/common/release_version.dart';
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

import 'context.dart';
import 'steps.dart';

const apkOutputPath = 'build/app/outputs/flutter-apk';

const androidAbis = {
  ReleaseArch.arm64: 'arm64-v8a',
  ReleaseArch.armv7: 'armeabi-v7a',
  ReleaseArch.amd64: 'x86_64',
};

const androidFlutterTargets = {
  ReleaseArch.arm64: 'android-arm64',
  ReleaseArch.armv7: 'android-arm',
  ReleaseArch.amd64: 'android-x64',
};

const _requiredNativeLibs = {'libflutter.so', 'libclash.so'};

const _firstAlignedRelease = ReleaseVersion(1, 0, 6);
const _firstAlignedVersionCode = 2026114901;

void verifyAndroidUpgradeVersion(
  ReleaseVersion version,
  int versionCode,
  Iterable<({ReleaseVersion version, int code})> earlierReleases,
) {
  if (version.comparePrecedence(_firstAlignedRelease) < 0) return;
  final floor = [
    (version: _firstAlignedRelease, code: _firstAlignedVersionCode),
    ...earlierReleases,
  ].where((item) => item.version.comparePrecedence(version) <= 0);
  for (final item in floor) {
    final sameRelease = item.version.comparePrecedence(version) == 0;
    if (sameRelease ? versionCode < item.code : versionCode <= item.code) {
      throw PackageError(
        'Android versionCode $versionCode must be '
        '${sameRelease ? 'at least' : 'greater than'} ${item.code} '
        '(published as ${item.version})',
      );
    }
  }
}

Future<void> verifyTaggedAndroidUpgrade(
  PackageContext context,
  String? tag,
) async {
  final version = tag == null ? null : ReleaseVersion.tryParse(tag);
  if (version == null || version.comparePrecedence(_firstAlignedRelease) < 0) {
    return;
  }
  final tags = await capture('git', [
    'tag',
    '--merged',
    'HEAD',
    '--list',
    'v*',
  ], workingDirectory: context.root);
  final previous = <({ReleaseVersion version, int code})>[];
  for (final name in tags.split('\n')) {
    final candidate = ReleaseVersion.tryParse(name);
    if (candidate == null ||
        candidate.comparePrecedence(_firstAlignedRelease) < 0 ||
        candidate.comparePrecedence(version) >= 0) {
      continue;
    }
    final document =
        loadYaml(
              await capture('git', [
                'show',
                '${name.trim()}:pubspec.yaml',
              ], workingDirectory: context.root),
            )
            as YamlMap;
    final build = ReleaseVersion.tryParse(document['version'] as String);
    if (build == null || build.comparePrecedence(candidate) != 0) continue;
    previous.add((version: candidate, code: build.build));
  }
  verifyAndroidUpgradeVersion(
    version,
    int.parse(context.buildNumber),
    previous,
  );
}

String flutterApkName(ReleaseArch arch) {
  return arch == ReleaseArch.universal
      ? 'app-release.apk'
      : 'app-${androidAbis[arch]}-release.apk';
}

/// Ensures every ABI directory declared inside [apkPath] matches [arch] and
/// bundles both Flutter and the Clash core so incompatible devices never
/// install a broken APK.
void verifyApkAbis(String apkPath, ReleaseArch arch) {
  final input = InputFileStream(apkPath);
  final Archive archive;
  try {
    archive = ZipDecoder().decodeStream(input);
  } finally {
    input.closeSync();
  }
  final libsByAbi = <String, Set<String>>{};
  for (final file in archive.files) {
    if (!file.name.startsWith('lib/')) continue;
    final parts = file.name.split('/');
    if (parts.length < 3 || parts[1].isEmpty || parts[2].isEmpty) continue;
    libsByAbi.putIfAbsent(parts[1], () => <String>{}).add(parts[2]);
  }
  if (libsByAbi.isEmpty) {
    throw PackageError('$apkPath contains no native libraries under lib/');
  }
  final expectedAbi = androidAbis[arch];
  if (expectedAbi != null) {
    final extraAbis = libsByAbi.keys.where((abi) => abi != expectedAbi).toList()
      ..sort();
    if (extraAbis.isNotEmpty) {
      throw PackageError(
        '$apkPath is built for $expectedAbi but contains extra ABI directories: '
        '${extraAbis.join(', ')}',
      );
    }
    if (!libsByAbi.containsKey(expectedAbi)) {
      throw PackageError('$apkPath is missing lib/$expectedAbi/');
    }
  }
  for (final entry in libsByAbi.entries) {
    final missing = _requiredNativeLibs.difference(entry.value).toList()
      ..sort();
    if (missing.isNotEmpty) {
      throw PackageError(
        '$apkPath declares lib/${entry.key}/ without ${missing.join(', ')}',
      );
    }
  }
}

typedef ApkVersionInfo = ({String versionName, int versionCode});

ApkVersionInfo parseAapt2BadgingVersion(String output) {
  final packageLine = output
      .split('\n')
      .map((line) => line.trim())
      .firstWhere(
        (line) => line.startsWith('package:'),
        orElse: () =>
            throw const PackageError('aapt2 output missing package line'),
      );
  final codeMatch = RegExp(r"versionCode='(\d+)'").firstMatch(packageLine);
  final nameMatch = RegExp(r"versionName='([^']+)'").firstMatch(packageLine);
  if (codeMatch == null || nameMatch == null) {
    throw PackageError('unable to parse APK version metadata: $packageLine');
  }
  return (
    versionName: nameMatch.group(1)!,
    versionCode: int.parse(codeMatch.group(1)!),
  );
}

String? _locateAapt2() {
  final executable = Platform.isWindows ? 'aapt2.exe' : 'aapt2';
  final sdkRoot =
      Platform.environment['ANDROID_HOME'] ??
      Platform.environment['ANDROID_SDK_ROOT'];
  if (sdkRoot != null && sdkRoot.isNotEmpty) {
    final buildTools = Directory(p.join(sdkRoot, 'build-tools'));
    if (buildTools.existsSync()) {
      final versions = buildTools.listSync().whereType<Directory>().toList()
        ..sort((a, b) => p.basename(b.path).compareTo(p.basename(a.path)));
      for (final dir in versions) {
        final candidate = File(p.join(dir.path, executable));
        if (candidate.existsSync()) {
          return candidate.path;
        }
      }
    }
  }
  return executable;
}

/// Ensures the final APK's `versionName` and `versionCode` match the source
/// build metadata so release builds never ship with an unexpected or regressed
/// Android versionCode.
void verifyApkVersion(
  String apkPath, {
  required String expectedVersionName,
  required int expectedVersionCode,
  String? aapt2Path,
}) {
  final binary = aapt2Path ?? _locateAapt2();
  if (binary == null) {
    throw const PackageError('aapt2 not found to verify APK version metadata');
  }
  final result = Process.runSync(binary, ['dump', 'badging', apkPath]);
  if (result.exitCode != 0) {
    throw PackageError(
      'aapt2 dump badging failed for $apkPath: ${result.stderr}',
    );
  }
  final parsed = parseAapt2BadgingVersion(result.stdout as String);
  if (parsed.versionName != expectedVersionName ||
      parsed.versionCode != expectedVersionCode) {
    throw PackageError(
      '$apkPath has versionName=${parsed.versionName}, '
      'versionCode=${parsed.versionCode}; expected '
      'versionName=$expectedVersionName, versionCode=$expectedVersionCode',
    );
  }
}

TargetPlan planApk(PackageContext context, List<ReleaseArch> arches) {
  final artifacts = [
    for (final arch in arches)
      PlannedArtifact(name: context.assetName(arch, 'apk'), arch: arch),
  ];
  return TargetPlan(
    steps: [
      Task('copy and verify ${arches.map(flutterApkName).join(', ')} from '
          '$apkOutputPath into ${context.outputDirectory}', () async {
        final expectedVersionCode = int.parse(context.buildNumber);
        for (final (index, arch) in arches.indexed) {
          final destination = context.outputPath(artifacts[index].name);
          File(
            context.path('$apkOutputPath/${flutterApkName(arch)}'),
          ).copySync(destination);
          verifyApkAbis(destination, arch);
          verifyApkVersion(
            destination,
            expectedVersionName: context.buildName,
            expectedVersionCode: expectedVersionCode,
          );
        }
      }),
    ],
    artifacts: artifacts,
  );
}
