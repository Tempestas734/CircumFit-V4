import 'dart:convert';

import 'package:circumfit_v3/utils/collection_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('saves a normalized server address and checks health', () async {
    final requests = <http.Request>[];
    final client = CollectionClient(
      httpClient: MockClient((request) async {
        requests.add(request);
        return http.Response('{"status":"ok"}', 200);
      }),
    );
    addTearDown(client.close);

    await client.saveServerAddress('http://192.168.1.20:5000/');
    await client.testConnection(
      (await client.getServerAddress())!,
    );

    expect(await client.getServerAddress(), 'http://192.168.1.20:5000');
    expect(requests.single.url.path, '/health');
    expect(requests.single.method, 'GET');
  });

  test('sends calibration fields only and returns sample id', () async {
    http.Request? sentRequest;
    final client = CollectionClient(
      httpClient: MockClient((request) async {
        sentRequest = request;
        return http.Response('{"sample_id":"S001"}', 201);
      }),
      appVersion: () async => '1.2.3+4',
    );
    addTearDown(client.close);

    final receipt = await client.sendSession(
      serverAddress: 'http://192.168.1.20:5000',
      clientUuid: '123e4567-e89b-42d3-a456-426614174000',
      frontWidthAppCm: 32.5,
      sideDepthAppCm: 27.1,
      waistAppCm: 94.2,
      briApp: 3.4,
      heightCm: 172,
      distanceBetweenMarksCm: 200.5,
      frontManualGuidance: false,
      sideManualGuidance: true,
    );

    final payload = jsonDecode(sentRequest!.body) as Map<String, dynamic>;
    expect(receipt.sampleId, 'S001');
    expect(sentRequest!.url.path, '/sessions');
    expect(payload.keys.toSet(), {
      'client_uuid',
      'front_width_app_cm',
      'side_depth_app_cm',
      'waist_app_cm',
      'bri_app',
      'height_cm',
      'distance_between_marks_cm',
      'front_manual_guidance',
      'side_manual_guidance',
      'app_version',
    });
    expect(payload['distance_between_marks_cm'], 200.5);
    expect(payload['front_manual_guidance'], isFalse);
    expect(payload['side_manual_guidance'], isTrue);
    expect(payload['app_version'], '1.2.3+4');
    expect(payload.containsKey('patient_id'), isFalse);
  });

  test('generates a UUID v4 for a result', () {
    final uuid = CollectionClient.createClientUuid();
    expect(
      RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
      ).hasMatch(uuid),
      isTrue,
    );
  });
}
