import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/main.dart';

import 'auth_test_support.dart';
import 'experience_test_data.dart';

MyApp _appWithPublicExperiences(Future<http.Response> Function() respond) {
  return appWithAuthApi((request) {
    expect(request.method, 'GET');
    expect(request.url.path, '/api/v1/experiences/');
    expect(request.headers['Authorization'], isNull);
    return respond();
  });
}

http.Response _experienceListResponse(List<Map<String, Object>> entries) =>
    http.Response.bytes(utf8.encode(jsonEncode(entries)), 200);

void main() {
  testWidgets('Home loads the public list, opens details, and refreshes', (
    tester,
  ) async {
    final initial = Completer<http.Response>();
    var requests = 0;
    await tester.pumpWidget(
      _appWithPublicExperiences(() async {
        requests++;
        if (requests == 1) return initial.future;
        return _experienceListResponse([
          {...experienceResponse, 'title': 'Pengalaman Terbaru'},
        ]);
      }),
    );
    expect(requests, 0);

    await tester.tap(find.text('Lihat Pengalaman'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(requests, 1);

    initial.complete(_experienceListResponse([experienceResponse]));
    await tester.pumpAndSettle();
    expect(find.text('Daftar Pengalaman'), findsOneWidget);
    await tester.tap(find.widgetWithText(ListTile, 'Mentor Flutter'));
    await tester.pumpAndSettle();

    for (final text in [
      'Detail Pengalaman',
      'Mentor Flutter',
      'Komunitas Teknologi',
      'Other • 2026–2027',
      'Membimbing peserta 🚀.',
      'Flutter',
      'Mentoring',
      'Urutan · 3',
      'Jumlah bintang · 2',
      'Ditandai bintang pada respons API · Tidak',
    ]) {
      expect(find.text(text), findsOneWidget);
    }
    expect(
      tester.widget<SelectableText>(find.byType(SelectableText)).data,
      'ID · ${experienceResponse['id']}',
    );
    expect(find.byType(Chip), findsNWidgets(2));

    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(find.text('Daftar Pengalaman'), findsOneWidget);
    expect(requests, 1);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, 430));
    await tester.pumpAndSettle();
    expect(find.text('Pengalaman Terbaru'), findsOneWidget);
    expect(requests, 2);
  });

  testWidgets(
    'drawer opens the empty list and Retry recovers from a failed refresh',
    (tester) async {
      var requests = 0;
      await tester.pumpWidget(
        _appWithPublicExperiences(() async {
          requests++;
          return switch (requests) {
            1 => _experienceListResponse([]),
            2 => http.Response('Raw server error', 503),
            _ => _experienceListResponse([experienceResponse]),
          };
        }),
      );

      await tester.tap(find.byType(DrawerButton));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, 'Lihat Pengalaman'));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada pengalaman.'), findsOneWidget);

      await tester.tap(find.byType(DrawerButton));
      await tester.pumpAndSettle();
      final activeEntry = find.widgetWithText(ListTile, 'Lihat Pengalaman');
      expect(tester.widget<ListTile>(activeEntry).selected, isTrue);
      await tester.tap(activeEntry);
      await tester.pumpAndSettle();
      expect(requests, 1);

      await tester.drag(find.byType(CustomScrollView), const Offset(0, 430));
      await tester.pumpAndSettle();
      expect(find.text('Daftar pengalaman gagal dimuat.'), findsOneWidget);
      expect(find.text('Raw server error'), findsNothing);
      expect(requests, 2);

      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();
      expect(find.text('Mentor Flutter'), findsOneWidget);
      expect(requests, 3);
    },
  );
}
