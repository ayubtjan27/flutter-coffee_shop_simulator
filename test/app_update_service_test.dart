import 'dart:convert';

import 'package:coffee_shop_simulator/services/app_update_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('latest Android release returns only the named HTTPS APK asset', () async {
    final commit = 'a' * 40;
    final service = AppUpdateService(
      client: MockClient((request) async {
        expect(request.url.host, 'api.github.com');
        return http.Response(
          jsonEncode({
            'tag_name': 'android-$commit',
            'name': 'Coffee Shop Simulator update',
            'body': 'Layout and gameplay improvements.',
            'assets': [
              {
                'name': 'not-the-app.zip',
                'browser_download_url': 'https://github.com/example/file.zip',
                'size': 10,
              },
              {
                'name': 'CoffeeShopSimulator.apk',
                'browser_download_url':
                    'https://github.com/ayubtjan27/flutter-coffee_shop_simulator/releases/download/android-$commit/CoffeeShopSimulator.apk',
                'size': 1024,
              },
            ],
          }),
          200,
        );
      }),
    );
    addTearDown(service.close);

    final update = await service.checkForUpdate();

    expect(update, isNotNull);
    expect(update!.commit, commit);
    expect(update.downloadUri.path, endsWith('/CoffeeShopSimulator.apk'));
    expect(update.apkSize, 1024);
  });

  test('no published GitHub release is treated as no update', () async {
    final service = AppUpdateService(
      client: MockClient((_) async => http.Response('{}', 404)),
    );
    addTearDown(service.close);

    expect(await service.checkForUpdate(), isNull);
  });

  test('release matching the installed commit is not offered again', () async {
    final commit = 'c' * 40;
    final service = AppUpdateService(
      currentCommit: commit,
      client: MockClient((_) async {
        return http.Response(
          jsonEncode({'tag_name': 'android-$commit', 'assets': []}),
          200,
        );
      }),
    );
    addTearDown(service.close);

    expect(await service.checkForUpdate(), isNull);
  });

  test('release with an unsafe APK download URL is rejected', () async {
    final commit = 'b' * 40;
    final service = AppUpdateService(
      client: MockClient((_) async {
        return http.Response(
          jsonEncode({
            'tag_name': 'android-$commit',
            'assets': [
              {
                'name': 'CoffeeShopSimulator.apk',
                'browser_download_url':
                    'https://example.invalid/CoffeeShopSimulator.apk',
                'size': 1024,
              },
            ],
          }),
          200,
        );
      }),
    );
    addTearDown(service.close);

    expect(service.checkForUpdate(), throwsFormatException);
  });
}
