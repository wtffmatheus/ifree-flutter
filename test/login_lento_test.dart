// Login com conexão lenta: se a leitura do perfil no Firestore não responder,
// a tela não pode ficar "congelada" com o botão girando para sempre.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ifree_app/core/providers/app_providers.dart';
import 'package:ifree_app/features/auth/data/auth_repository.dart';
import 'package:ifree_app/features/auth/presentation/auth_page.dart';

import 'apoio_testes.dart';

/// Repositório em que a leitura do perfil nunca termina (rede travada).
class _RepositorioLento extends AuthRepository {
  _RepositorioLento({super.auth, super.db});

  @override
  Future<String?> getUserRole(String uid) => Completer<String?>().future;
}

void main() {
  setUpAll(carregarFontes);

  testWidgets('login não fica travado quando o perfil demora a carregar', (
    tester,
  ) async {
    await definirTela(tester, const Size(390, 844));
    final auth = authFalso(null);
    final db = await criarBancoFalso();
    await tester.pumpWidget(
      await appDeTeste(
        rota: '/login',
        db: db,
        overrides: [
          authRepositoryProvider.overrideWithValue(
            _RepositorioLento(auth: auth, db: db),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'E-mail'),
      'maria@exemplo.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Senha'),
      'senha123',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    // Passado o tempo limite, a tela avisa e libera o botão de novo.
    await tester.pump(
      AuthPage.limiteCarregarPerfil + const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.textContaining('A conexão está lenta'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Entrar'), findsOneWidget);
  });
}
