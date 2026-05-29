import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:mime/mime.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as path;

class DigitalOceanUploader {
  final String accessKey;
  final String secretKey;
  final String bucket;
  final String region;
  final http.Client _client;

  DigitalOceanUploader({
    required this.accessKey,
    required this.secretKey,
    required this.bucket,
    required this.region,
    http.Client? client,
  }) : _client = client ?? http.Client();

  Future<String?> uploadFile(File file, String objectKey) async {
    final host = '$bucket.$region.digitaloceanspaces.com';
    final endpoint = 'https://$host/$objectKey';

    final now = DateTime.now().toUtc();
    final iso8601 =
        '${now.year.toString().padLeft(4, '0')}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}T'
        '${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}Z';

    final date = iso8601.substring(0, 8);
    final service = 's3';
    final scope = '$date/$region/$service/aws4_request';

    final payload = await file.readAsBytes();
    final payloadHash = sha256.convert(payload).toString();
    final contentType = lookupMimeType(file.path) ?? 'application/octet-stream';

    // All header keys must be lowercase and sorted for signing
    final headers = <String, String>{
      'host': host,
      'x-amz-date': iso8601,
      'x-amz-content-sha256': payloadHash,
      'x-amz-acl': 'public-read',
      'content-type': contentType,
    };

    final sortedHeaderKeys = headers.keys.toList()..sort();
    final canonicalHeaders =
        '${sortedHeaderKeys.map((k) => '$k:${headers[k]}').join('\n')}\n';
    final signedHeadersStr = sortedHeaderKeys.join(';');

    // Canonical URI must be URL-encoded, but not double-encoded
    final canonicalUri = Uri.encodeFull('/$objectKey');

    final canonicalRequest = [
      'PUT',
      canonicalUri,
      '',
      canonicalHeaders,
      signedHeadersStr,
      payloadHash,
    ].join('\n');

    final stringToSign = [
      'AWS4-HMAC-SHA256',
      iso8601,
      scope,
      sha256.convert(utf8.encode(canonicalRequest)).toString(),
    ].join('\n');

    List<int> hmacSha256(List<int> key, String message) =>
        Hmac(sha256, key).convert(utf8.encode(message)).bytes;

    // Correct signing key derivation (do NOT nest like before)
    final kDate = hmacSha256(utf8.encode('AWS4$secretKey'), date);
    final kRegion = hmacSha256(kDate, region);
    final kService = hmacSha256(kRegion, service);
    final signingKey = hmacSha256(kService, 'aws4_request');

    final signature = Hmac(
      sha256,
      signingKey,
    ).convert(utf8.encode(stringToSign)).toString();

    final authorization = [
      'AWS4-HMAC-SHA256 Credential=$accessKey/$scope',
      'SignedHeaders=$signedHeadersStr',
      'Signature=$signature',
    ].join(', ');

    final finalHeaders = Map<String, String>.from(headers)
      ..['Authorization'] = authorization;

    final response = await _client.put(
      Uri.parse(endpoint),
      headers: finalHeaders,
      body: payload,
    );

    if (response.statusCode == 200) {
      return endpoint;
    } else {
      if (kDebugMode) {
        print('upload failed: ${response.statusCode} - ${response.body}');
      }
      return null;
    }
  }

  /// Uploads with a unique filename (timestamped) in the given prefix/folder.
  Future<String?> uploadWithUniqueKey(
    File file, {
    String prefix = 'uploads/',
  }) async {
    final fileName = path.basename(file.path);
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final objectKey = '$prefix${timestamp}_$fileName';
    return await uploadFile(file, objectKey);
  }
}
