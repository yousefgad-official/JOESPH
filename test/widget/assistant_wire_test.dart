import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:joesph/app/providers.dart';
import 'package:joesph/core/assistant/assistant_key_store.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalMaterialLocalizations, GlobalCupertinoLocalizations;
import 'package:joesph/core/l10n/app_strings.dart';
import 'package:joesph/data/db/app_database.dart';
import 'package:joesph/data/repositories/drift_assistant_repository.dart';
import 'package:joesph/domain/models/assistant.dart';
import 'package:joesph/features/assistant/assistant_page.dart';
import 'package:material_ui/material_ui.dart';

/// The unit test on the window proves the helper. This one proves the widget
/// actually puts that window on the wire: it reads the body the app sends.
void main() {
  testWidgets('the request that leaves the app carries the question', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repository = DriftAssistantRepository(
      db,
      keyStore: InMemoryAssistantKeyStore(),
    );
    await repository.saveConfig(
      const AssistantConfig(
        baseUrl: 'https://api.example.com/v1',
        model: 'model-name',
      ),
    );
    for (var i = 0; i < 24; i++) {
      await repository.addMessage(i.isEven ? 'user' : 'assistant', 'رسالة $i');
    }

    String? sent;
    final client = MockClient((request) async {
      sent = request.body;
      return http.Response(
        jsonEncode({
          'choices': [
            {
              'message': {'content': 'تمام'},
            },
          ],
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });

    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          assistantKeyStoreProvider.overrideWithValue(
            InMemoryAssistantKeyStore(),
          ),
          httpClientProvider.overrideWithValue(client),
        ],
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: AppStrings.supportedLocales,
          localizationsDelegates: const [
            AppStrings.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const AssistantPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).last, 'ما هي مهامي اليوم؟');
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.send_rounded).first);
    // The send shows a spinner while the request is out; settle by pumping a
    // few frames rather than waiting for every animation to stop.
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(sent, isNotNull, reason: 'the app sent a request');
    final body = jsonDecode(sent!) as Map<String, dynamic>;
    final messages = (body['messages'] as List).cast<Map<String, dynamic>>();

    expect(body['model'], 'model-name');
    expect(messages.length, 11, reason: 'ten of context plus the question');
    expect(messages.last['content'], 'ما هي مهامي اليوم؟');
    expect(messages.last['role'], 'user');
  });
}
