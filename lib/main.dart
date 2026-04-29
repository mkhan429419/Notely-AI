import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'bootstrap.dart';
import 'providers/auth_provider.dart';
import 'screens/logo_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final auth = await bootstrapAuth();
  runApp(NotelyAIApp(authProvider: auth));
}

class NotelyAIApp extends StatelessWidget {
  const NotelyAIApp({super.key, required this.authProvider});

  final AuthProvider authProvider;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: authProvider,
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
