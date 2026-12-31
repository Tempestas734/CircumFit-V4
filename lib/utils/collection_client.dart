import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CollectionClientException implements Exception {
  final String message;

  const CollectionClientException(this.message);

  @override
  String toString() => message;
}

class CollectionReceipt {
  final String sampleId;

  const CollectionReceipt(this.sampleId);
}

class CollectionClient {
  static const String serverAddressKey = 'circumfit_collection_server_v1';
  static const Duration requestTimeout = Duration(seconds: 5);

  final http.Client _httpClient;
  final Future<String> Function() _appVersion;
  final bool _ownsHttpClient;

  CollectionClient({
    http.Client? httpClient,
    Future<String> Function()? appVersion,
  })  : _httpClient = httpClient ?? http.Client(),
        _appVersion = appVersion ?? _loadAppVersion,
        _ownsHttpClient = httpClient == null;

  static Future<String> _loadAppVersion() async {
    final packageInfo = await PackageInfo.fromPlatform();
    return '${packageInfo.version}+${packageInfo.buildNumber}';
  }

  static String createClientUuid() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex =
        bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Future<String?> getServerAddress() async {
    final preferences = await SharedPreferences.getInstance();
    final address = preferences.getString(serverAddressKey)?.trim();
    return address == null || address.isEmpty ? null : address;
  }

  Future<void> saveServerAddress(String address) async {
    final preferences = await SharedPreferences.getInstance();
    final value = address.trim();
    if (value.isEmpty) {
      final removed = await preferences.remove(serverAddressKey);
      if (!removed) {
        throw const CollectionClientException(
          "L'adresse du serveur n'a pas pu être supprimée.",
        );
      }
      return;
    }

    final normalized = _baseUri(value).toString();
    final saved = await preferences.setString(serverAddressKey, normalized);
    if (!saved) {
      throw const CollectionClientException(
        "L'adresse du serveur n'a pas pu être enregistrée.",
      );
    }
  }

  Future<void> testConnection(String address) async {
    final response = await _httpClient
        .get(_endpoint(address, '/health'))
        .timeout(requestTimeout);
    if (response.statusCode != 200) {
      throw CollectionClientException(
        'Le serveur a répondu avec le code ${response.statusCode}.',
      );
    }

    final decoded = _decodeResponse(response.body);
    if (decoded['status'] != 'ok') {
      throw const CollectionClientException(
        "Le serveur n'a pas confirmé qu'il est disponible.",
      );
    }
  }

  Future<CollectionReceipt> sendSession({
    required String serverAddress,
    required String clientUuid,
    required double frontWidthAppCm,
    required double sideDepthAppCm,
    required double waistAppCm,
    required double briApp,
    required double heightCm,
    required double distanceBetweenMarksCm,
    required bool frontManualGuidance,
    required bool sideManualGuidance,
  }) async {
    final appVersion = await _appVersion();
    final response = await _httpClient
        .post(
          _endpoint(serverAddress, '/sessions'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({
            'client_uuid': clientUuid,
            'front_width_app_cm': frontWidthAppCm,
            'side_depth_app_cm': sideDepthAppCm,
            'waist_app_cm': waistAppCm,
            'bri_app': briApp,
            'height_cm': heightCm,
            'distance_between_marks_cm': distanceBetweenMarksCm,
            'front_manual_guidance': frontManualGuidance,
            'side_manual_guidance': sideManualGuidance,
            'app_version': appVersion,
          }),
        )
        .timeout(requestTimeout);

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw CollectionClientException(
        "Le serveur a refusé l'envoi (code ${response.statusCode}).",
      );
    }

    final decoded = _decodeResponse(response.body);
    final sampleId = decoded['sample_id'];
    if (sampleId is! String || sampleId.isEmpty) {
      throw const CollectionClientException(
        "Le serveur n'a pas renvoyé le numéro de séance.",
      );
    }
    return CollectionReceipt(sampleId);
  }

  static Uri _endpoint(String address, String path) =>
      _baseUri(address).resolve(path);

  static Uri _baseUri(String address) {
    final uri = Uri.tryParse(address.trim());
    if (uri == null ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        (uri.scheme != 'http' && uri.scheme != 'https')) {
      throw const CollectionClientException(
        "Adresse invalide. Utilisez une adresse http:// ou https://.",
      );
    }
    return uri.replace(path: '', query: null, fragment: null);
  }

  static Map<String, dynamic> _decodeResponse(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) return decoded;
    } on FormatException {
      throw const CollectionClientException(
        'Le serveur a renvoyé une réponse invalide.',
      );
    }
    throw const CollectionClientException(
      'Le serveur a renvoyé une réponse invalide.',
    );
  }

  void close() {
    if (_ownsHttpClient) _httpClient.close();
  }
}
