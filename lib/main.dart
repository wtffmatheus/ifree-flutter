import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/providers/theme_provider.dart';
import 'core/router/app_router.dart';
import 'core/services/user_role_service.dart';
import 'core/theme/app_theme.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Carrega o perfil de quem já estava logado, para o router proteger as rotas.
  final user = FirebaseAuth.instance.currentUser;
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
      theme: AppTheme.freelancerLight,
      darkTheme: AppTheme.freelancerDark,
      themeMode: themeMode,
      routerConfig: appRouter,
    );
  }
}
