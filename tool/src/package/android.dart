import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:fl_clash/common/release_asset.dart';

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

TargetPlan planApk(PackageContext context, List<ReleaseArch> arches) {
  final artifacts = [
    for (final arch in arches)
      PlannedArtifact(name: context.assetName(arch, 'apk'), arch: arch),
  ];
  return TargetPlan(
    steps: [
      Task('copy and verify ${arches.map(flutterApkName).join(', ')} from '
          '$apkOutputPath into ${context.outputDirectory}', () async {
        for (final (index, arch) in arches.indexed) {
          final destination = context.outputPath(artifacts[index].name);
          File(
            context.path('$apkOutputPath/${flutterApkName(arch)}'),
          ).copySync(destination);
          verifyApkAbis(destination, arch);
        }
      }),
    ],
    artifacts: artifacts,
  );
}
