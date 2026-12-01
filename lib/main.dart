import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/providers/theme_provider.dart';
import 'core/router/app_router.dart';
import 'core/services/user_role_service.dart';
import 'core/theme/app_theme.dart';
import 'firebase_options.dart';

/// Para testes locais com o Firebase Emulator (nada vai para a produção):
/// flutter run -d chrome --dart-define=USE_FIREBASE_EMULATOR=true
const bool usarEmulador = bool.fromEnvironment('USE_FIREBASE_EMULATOR');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (usarEmulador) {
    // Projeto "demo-": o emulador nunca acessa o projeto real.
    await Firebase.initializeApp(
      options: FirebaseOptions(
        apiKey: 'demo-key',
        appId: DefaultFirebaseOptions.currentPlatform.appId,
        messagingSenderId: '0',
        projectId: 'demo-ifree',
      ),
    );
    await FirebaseAuth.instance.useAuthEmulator('localhost', 9099);
    FirebaseFirestore.instance.useFirestoreEmulator('localhost', 8080);
  } else {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }

  // No navegador, o login salvo é restaurado de forma assíncrona. Esperar o
  // primeiro aviso evita mandar para o login quem atualizou a página (F5).
  // Com limite de tempo para a abertura nunca ficar presa se a rede travar.
  final user = await FirebaseAuth.instance.authStateChanges().first.timeout(
    const Duration(seconds: 5),
    onTimeout: () => FirebaseAuth.instance.currentUser,
  );
  if (user != null) {
    await UserRoleService.loadRole(user.uid);
  }

  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeControllerProvider);

    return MaterialApp.router(
      title: 'iFree',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      routerConfig: appRouter,
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}
