import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_customer_cofflow/core/network/api_client.dart';
import 'package:flutter_customer_cofflow/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

Future<void> openHelp(WidgetTester tester, Object? appInfo) async {
  ApiClient.instance.interceptors.clear();
  ApiClient.instance.interceptors.add(
    InterceptorsWrapper(
      onRequest: (o, h) {
        if (appInfo == null && o.path.endsWith('app-info')) {
          h.reject(
            DioException(
              requestOptions: o,
              type: DioExceptionType.badResponse,
              response: Response(
                requestOptions: o,
                statusCode: 404,
                data: {
                  'success': false,
                  'data': null,
                  'message': 'Resource tidak ditemukan',
                },
              ),
            ),
          );
          return;
        }
        h.resolve(
          Response(
            requestOptions: o,
            statusCode: 200,
            data: {
              'success': true,
              'data': o.path.endsWith('app-info') ? appInfo : [],
            },
          ),
        );
      },
    ),
  );
  tester.view.physicalSize = const Size(720, 1560);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.runAsync(() async {
    await tester.pumpWidget(
      const MaterialApp(debugShowCheckedModeBanner: false, home: HelpScreen()),
    );
    await Future.delayed(const Duration(milliseconds: 200));
  });
  await tester.pump();
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('Help keeps the CS chat reachable when store info fails', (
    tester,
  ) async {
    await openHelp(tester, null);

    expect(find.text('Resource tidak ditemukan'), findsNothing);
    expect(find.text('Info toko dan FAQ belum bisa dimuat'), findsOneWidget);
    expect(find.text('Chat dengan CS'), findsOneWidget);
  });

  testWidgets('Help shows FAQs and only the contacts the admin filled', (
    tester,
  ) async {
    await openHelp(tester, {
      'store': {
        'store_name': 'Konco Space',
        'whatsapp': '6281234567890',
        'phone': null,
      },
      'faqs': [
        {
          'question': 'Kapan poin saya masuk?',
          'answer': 'Setelah pesanan selesai.',
        },
      ],
    });

    expect(find.text('Kapan poin saya masuk?'), findsOneWidget);
    expect(find.text('+6281234567890'), findsOneWidget);
    expect(find.text('TELEPON'), findsNothing);
  });

  testWidgets('Help hides the contact card when no contact is set', (
    tester,
  ) async {
    await openHelp(tester, {
      'store': {'store_name': 'Konco Space'},
      'faqs': [],
    });

    expect(find.textContaining('HUBUNGI'), findsNothing);
    expect(find.text('Chat dengan CS'), findsOneWidget);
  });
}
