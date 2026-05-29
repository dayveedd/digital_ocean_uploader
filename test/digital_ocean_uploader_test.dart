import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:digital_ocean_uploader/digital_ocean_uploader.dart';

void main() {
  group('DigitalOceanUploader Tests', () {
    late File dummyFile;
    late String dummyFilePath;

    setUp(() async {
      // Run before each test: Create a temporary file with dummy bytes
      final directory = Directory.systemTemp;
      dummyFilePath = '${directory.path}/test_image.jpg';
      dummyFile = File(dummyFilePath);
      await dummyFile.writeAsBytes([0, 1, 2, 3, 4]);
    });

    tearDown(() async {
      // Run after each test: Clean up the temporary file
      if (await dummyFile.exists()) {
        await dummyFile.delete();
      }
    });

    test('uploadFile returns endpoint URL on successful (200) upload', () async {
      // 1. Create a MockClient that intercepts the request and forces a 200 OK response
      final mockClient = MockClient((request) async {
        // Optional: Assert that our package is generating the correct headers
        expect(request.method, 'PUT');
        expect(request.headers.containsKey('authorization'), isTrue);
        expect(request.headers['x-amz-acl'], 'public-read');

        return http.Response('', 200);
      });

      // 2. Initialize the uploader with dummy keys and inject the mock client
      final uploader = DigitalOceanUploader(
        accessKey: 'dummy_access_key',
        secretKey: 'dummy_secret_key',
        bucket: 'test-bucket',
        region: 'nyc3',
        client: mockClient,
      );

      // 3. Perform the upload
      final result = await uploader.uploadFile(dummyFile, 'test_image.jpg');

      // 4. Verify it returns the correctly formatted URL
      expect(
        result,
        'https://test-bucket.nyc3.digitaloceanspaces.com/test_image.jpg',
      );
    });

    test(
      'uploadFile returns null on failed upload (e.g., 403 Forbidden)',
      () async {
        // 1. Create a MockClient that forces a 403 Forbidden failure
        final mockClient = MockClient((request) async {
          return http.Response('Forbidden', 403);
        });

        final uploader = DigitalOceanUploader(
          accessKey: 'dummy_access',
          secretKey: 'dummy_secret',
          bucket: 'test-bucket',
          region: 'nyc3',
          client: mockClient,
        );

        final result = await uploader.uploadFile(dummyFile, 'test_image.jpg');

        // Verify that a failure gracefully returns null as designed
        expect(result, isNull);
      },
    );

    test('uploadWithUniqueKey generates a timestamped URL', () async {
      final mockClient = MockClient((request) async {
        return http.Response('', 200);
      });

      final uploader = DigitalOceanUploader(
        accessKey: 'dummy',
        secretKey: 'dummy',
        bucket: 'test-bucket',
        region: 'nyc3',
        client: mockClient,
      );

      final result = await uploader.uploadWithUniqueKey(
        dummyFile,
        prefix: 'uploads/',
      );

      // Verify it returns a URL, includes the prefix, and includes the filename
      expect(result, isNotNull);
      expect(result!.contains('uploads/'), isTrue);
      expect(result.contains('test_image.jpg'), isTrue);
    });
  });
}
