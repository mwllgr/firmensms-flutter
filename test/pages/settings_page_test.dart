import 'package:firmensms/pages/settings_page.dart';
import 'package:firmensms/services/credentials_store.dart';
import 'package:firmensms/services/sender_id_store.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class _EmptyCredentials extends CredentialsStore {
  const _EmptyCredentials() : super(const FlutterSecureStorage());

  @override
  Future<String?> readUsername() async => null;
}

void main() {
  late SenderIdStore senderIds;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    senderIds = SenderIdStore(preferences: SharedPreferencesAsync());
  });

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SettingsPage(
          store: const _EmptyCredentials(),
          senderIds: senderIds,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('sets firmensms1 as default sender id and clears it again', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('(keine, Feld bleibt leer)'), findsOneWidget);

    await tester.tap(find.text('Standard-Absenderkennung'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('FirmenSMS-Standardabsender'));
    await tester.pumpAndSettle();

    expect(await senderIds.loadDefault(), 'firmensms1');
    expect(find.text('firmensms1'), findsOneWidget);

    await tester.tap(find.text('Standard-Absenderkennung'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keine'));
    await tester.pumpAndSettle();

    expect(await senderIds.loadDefault(), isNull);
  });

  testWidgets('sets a custom default sender id', (tester) async {
    await open(tester);

    await tester.tap(find.text('Standard-Absenderkennung'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eigene Absenderkennung'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Firma');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(await senderIds.loadDefault(), 'Firma');
    expect(find.text('Firma'), findsOneWidget);
  });
}
