import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/services/api_client.dart';

import 'experience_test_data.dart';

void main() {
  test('GET reads public fields and POST sends only writable fields', () async {
    final requests = <String>[];
    final api = ApiClient(
      baseUrl: 'http://portfolio.test:8000',
      client: MockClient((request) async {
        requests.add(request.method);
        expect(request.url.authority, 'portfolio.test:8000');
        expect(request.url.path, '/api/v1/experiences/');
        expect(request.headers['Accept'], 'application/json');

        if (request.method == 'GET') {
          expect(request.headers['Authorization'], isNull);
          return http.Response.bytes(
            utf8.encode(jsonEncode([experienceResponse])),
            200,
          );
        }

        expect(request.method, 'POST');
        expect(request.headers['Authorization'], 'Token test-token');
        expect(
          request.headers['Content-Type'],
          'application/json; charset=UTF-8',
        );
        expect(jsonDecode(utf8.decode(request.bodyBytes)), experiencePayload);
        return http.Response.bytes(
          utf8.encode(jsonEncode({...experienceResponse, 'order': 4})),
          201,
        );
      }),
    );
    addTearDown(api.close);

    final entry = (await api.getExperiences()).single;
    expect(entry.id, experienceResponse['id']);
    expect(entry.order, 3);
    expect(entry.period, experiencePayload['period']);
    expect(entry.description, experiencePayload['description']);
    expect(entry.starCount, 2);
    expect(entry.isStarred, isFalse);

    final created = await api.createExperience(entry, token: 'test-token');
    expect(created.id, experienceResponse['id']);
    expect(created.order, 4);
    expect(requests, ['GET', 'POST']);
  });

  test('decodes defaults when optional fields are omitted or null', () {
    final json = {...experiencePayload}..remove('category');
    final entry = Experience.fromJson({
      ...json,
      'is_starred': null,
      'id': null,
    });

    expect(entry.id, isNull);
    expect(entry.order, 0);
    expect(entry.category, 'Other');
    expect(entry.starCount, 0);
    expect(entry.isStarred, isFalse);
  });

  test('failed requests preserve the HTTP status and server message', () async {
    const body = '{"detail":"Request failed."}';
    final api = ApiClient(
      client: MockClient((request) async {
        final status = switch ((
          request.method,
          request.headers['Authorization'],
        )) {
          ('GET', null) => 503,
          ('POST', 'Token revoked-token') => 401,
          ('POST', 'Token visitor-token') => 403,
          _ => throw StateError(
            'Unexpected request ${request.method} ${request.url}',
          ),
        };
        return http.Response(body, status);
      }),
    );
    addTearDown(api.close);

    Matcher errorWithStatus(int statusCode) => throwsA(
      isA<ApiException>()
          .having((error) => error.statusCode, 'statusCode', statusCode)
          .having((error) => error.message, 'message', body),
    );

    final entry = Experience.fromJson(experienceResponse);
    await expectLater(api.getExperiences(), errorWithStatus(503));
    await expectLater(
      api.createExperience(entry, token: 'revoked-token'),
      errorWithStatus(401),
    );
    await expectLater(
      api.createExperience(entry, token: 'visitor-token'),
      errorWithStatus(403),
    );
  });
}
