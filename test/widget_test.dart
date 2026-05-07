import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:notely_ai/bootstrap.dart';
import 'package:notely_ai/main.dart';

import 'memory_token_storage.dart';

void main() {
  testWidgets('Splash shows title then navigates to login', (WidgetTester tester) async {
    WidgetsFlutterBinding.ensureInitialized();
    final boot = await bootstrapApp(tokenStorage: MemoryTokenStorage());
    await tester.pumpWidget(NotelyAIApp(authProvider: boot.auth, notesProvider: boot.notes));

    expect(find.text('Notely AI'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pump();

    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text('Log in'),
      ),
      findsOneWidget,
    );
  });
}
