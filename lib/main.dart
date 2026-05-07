import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'bootstrap.dart';
import 'providers/auth_provider.dart';
import 'providers/notes_provider.dart';
import 'screens/logo_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final boot = await bootstrapApp();
  runApp(NotelyAIApp(authProvider: boot.auth, notesProvider: boot.notes));
}

class NotelyAIApp extends StatelessWidget {
  const NotelyAIApp({
    super.key,
    required this.authProvider,
    required this.notesProvider,
  });

  final AuthProvider authProvider;
  final NotesProvider notesProvider;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: authProvider),
        ChangeNotifierProvider.value(value: notesProvider),
      ],
      child: MaterialApp(
        title: 'Notely AI',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorSchemeSeed: Colors.orange,
          useMaterial3: true,
          fontFamily: 'Roboto',
        ),
        home: const LogoScreen(),
      ),
    );
  }
}
