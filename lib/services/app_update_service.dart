import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

class AvailableAppUpdate {
  final String tag;
  final String commit;
  final String title;
  final String releaseNotes;
  final Uri downloadUri;
  final int apkSize;

  const AvailableAppUpdate({
    required this.tag,
    required this.commit,
    required this.title,
    required this.releaseNotes,
    required this.downloadUri,
    required this.apkSize,
  });
}

class AppUpdateService {
  static const repository = 'ayubtjan27/flutter-coffee_shop_simulator';
  static const apkFileName = 'CoffeeShopSimulator.apk';
  static const _channel = MethodChannel('coffee_shop_simulator/updater');
  static const _currentCommit = String.fromEnvironment(
    'APP_BUILD_COMMIT',
    defaultValue: 'development',
  );

  final http.Client _client;
  final MethodChannel _platform;
  final String currentCommit;

  AppUpdateService({
    http.Client? client,
    MethodChannel? platform,
    this.currentCommit = _currentCommit,
  }) : _client = client ?? http.Client(),
       _platform = platform ?? _channel;

  Future<AvailableAppUpdate?> checkForUpdate() async {
    final response = await _client
        .get(
          Uri.https('api.github.com', '/repos/$repository/releases/latest'),
          headers: const {
            'Accept': 'application/vnd.github+json',
            'X-GitHub-Api-Version': '2022-11-28',
            'User-Agent': 'CoffeeShopSimulator-Android',
          },
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode == HttpStatus.notFound) return null;
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException(
        'GitHub Releases mengembalikan HTTP ${response.statusCode}.',
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Metadata release GitHub tidak valid.');
    }

    final tag = decoded['tag_name'];
    if (tag is! String || !tag.startsWith('android-')) {
      throw const FormatException('Tag release Android tidak dikenal.');
    }
    final commit = tag.substring('android-'.length);
    if (!RegExp(r'^[0-9a-f]{40}$').hasMatch(commit)) {
      throw const FormatException('Commit release Android tidak valid.');
    }
    if (currentCommit == commit) return null;

    final assets = decoded['assets'];
    if (assets is! List) {
      throw const FormatException('Daftar APK release tidak ditemukan.');
    }
    Map<String, dynamic>? apk;
    for (final entry in assets) {
      if (entry is Map<String, dynamic> && entry['name'] == apkFileName) {
        apk = entry;
        break;
      }
    }
    if (apk == null) {
      throw const FormatException(
        'Release terbaru belum memiliki CoffeeShopSimulator.apk.',
      );
    }

    final downloadUrl = apk['browser_download_url'];
    final size = apk['size'];
    if (downloadUrl is! String || size is! int || size <= 0) {
      throw const FormatException('Informasi file APK release tidak valid.');
    }
    final uri = Uri.tryParse(downloadUrl);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host != 'github.com' ||
        !uri.path.contains('/releases/download/')) {
      throw const FormatException('Alamat unduhan APK tidak tepercaya.');
    }

    return AvailableAppUpdate(
      tag: tag,
      commit: commit,
      title: decoded['name'] is String ? decoded['name'] as String : tag,
      releaseNotes: decoded['body'] is String ? decoded['body'] as String : '',
      downloadUri: uri,
      apkSize: size,
    );
  }

  Future<File> downloadUpdate(
    AvailableAppUpdate update, {
    required void Function(int received, int total) onProgress,
  }) async {
    final cacheDirectory = await _platform.invokeMethod<String>(
      'getCacheDirectory',
    );
    if (cacheDirectory == null || cacheDirectory.isEmpty) {
      throw const FileSystemException(
        'Direktori cache aplikasi tidak tersedia.',
      );
    }

    final updateDirectory = Directory(
      '${Directory(cacheDirectory).path}${Platform.pathSeparator}updates',
    );
    await updateDirectory.create(recursive: true);
    final file = File(
      '${updateDirectory.path}${Platform.pathSeparator}$apkFileName',
    );
    final partialFile = File('${file.path}.part');
    final request = http.Request('GET', update.downloadUri);
    request.headers['User-Agent'] = 'CoffeeShopSimulator-Android';
    final response = await _client
        .send(request)
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException(
        'Unduhan APK gagal dengan HTTP ${response.statusCode}.',
        uri: update.downloadUri,
      );
    }

    final sink = partialFile.openWrite();
    var received = 0;
    try {
      await for (final chunk in response.stream.timeout(
        const Duration(seconds: 45),
      )) {
        sink.add(chunk);
        received += chunk.length;
        onProgress(received, update.apkSize);
      }
      await sink.flush();
      await sink.close();
    } catch (_) {
      await sink.close();
      if (await partialFile.exists()) await partialFile.delete();
      rethrow;
    }

    if (received != update.apkSize) {
      await partialFile.delete();
      throw FileSystemException(
        'Ukuran APK tidak sesuai ($received dari ${update.apkSize} byte).',
      );
    }
    final header = await partialFile
        .openRead(0, 4)
        .fold<List<int>>(<int>[], (bytes, chunk) => bytes..addAll(chunk));
    if (header.length < 2 || header[0] != 0x50 || header[1] != 0x4B) {
      await partialFile.delete();
      throw const FormatException(
        'File yang diunduh bukan APK/ZIP yang valid.',
      );
    }
    if (await file.exists()) await file.delete();
    await partialFile.rename(file.path);
    return file;
  }

  Future<String> installDownloadedApk(File apk) async {
    return await _platform.invokeMethod<String>('installApk', {
          'path': apk.path,
        }) ??
        'unknown';
  }

  void close() => _client.close();
}
