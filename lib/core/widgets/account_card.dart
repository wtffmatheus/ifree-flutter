import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/app_providers.dart';
import '../providers/theme_provider.dart';
import 'app_widgets.dart';

/// Cartão "Conta" dos perfis: e-mail, tema escuro e sair.
class AccountCard extends ConsumerWidget {
  const AccountCard({super.key});

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final ok = await confirmAction(
      context,
      title: 'Sair da conta?',
      message: 'Você vai precisar entrar de novo para usar o iFree.',
      confirmLabel: 'Sair',
    );
    if (!ok) return;
    await ref.read(authRepositoryProvider).signOut();
    if (context.mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final email = ref.watch(firebaseAuthProvider).currentUser?.email ?? '';
    final themeMode = ref.watch(themeControllerProvider);

    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
            child: Text('Conta', style: theme.textTheme.titleMedium),
          ),
          if (email.isNotEmpty)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 20),
              leading: const Icon(Icons.mail_outline_rounded),
              title: const Text('E-mail de acesso'),
              subtitle: Text(email),
            ),
          SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20),
            secondary: const Icon(Icons.dark_mode_outlined),
            title: const Text('Tema escuro'),
            value: themeMode == ThemeMode.dark,
            onChanged: (v) =>
                ref.read(themeControllerProvider.notifier).toggleDarkMode(v),
          ),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20),
            leading: Icon(Icons.logout_rounded, color: theme.colorScheme.error),
            title: Text(
              'Sair da conta',
              style: TextStyle(
                color: theme.colorScheme.error,
                fontWeight: FontWeight.w600,
              ),
            ),
            onTap: () => _logout(context, ref),
          ),
        ],
      ),
    );
  }
}
