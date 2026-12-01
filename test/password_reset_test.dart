// Testes da recuperação de senha com envio FALSO (nenhum e-mail real é enviado).

import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:ifree_app/features/auth/data/password_reset_service.dart';
import 'package:ifree_app/features/auth/presentation/forgot_password_screen.dart';

void main() {
  group('PasswordResetService', () {
    test('e-mail vazio não chama o envio', () async {
      var chamadas = 0;
      final service = PasswordResetService(sender: (email) async => chamadas++);

      expect(await service.request(''), PasswordResetStatus.invalidEmail);
      expect(chamadas, 0);
    });

    test('e-mail inválido não chama o envio', () async {
      var chamadas = 0;
      final service = PasswordResetService(sender: (email) async => chamadas++);

      expect(
        await service.request('isso-nao-e-email'),
        PasswordResetStatus.invalidEmail,
      );
      expect(chamadas, 0);
    });

    test('e-mail válido envia (sem espaços) e retorna sucesso', () async {
      String? enviado;
      final service = PasswordResetService(
        sender: (email) async => enviado = email,
      );

      expect(
        await service.request('  maria@exemplo.com '),
        PasswordResetStatus.success,
      );
      expect(enviado, 'maria@exemplo.com');
    });

    test(
      'user-not-found devolve sucesso (não revela se o e-mail existe)',
      () async {
        final service = PasswordResetService(
          sender: (email) async =>
              throw FirebaseAuthException(code: 'user-not-found'),
        );

        expect(
          await service.request('ninguem@exemplo.com'),
          PasswordResetStatus.success,
        );
      },
    );

    test('falha de rede é identificada', () async {
      final service = PasswordResetService(
        sender: (email) async =>
            throw FirebaseAuthException(code: 'network-request-failed'),
      );

      expect(
        await service.request('maria@exemplo.com'),
        PasswordResetStatus.networkError,
      );
    });

    test('outros erros do Firebase viram falha genérica', () async {
      final service = PasswordResetService(
        sender: (email) async =>
            throw FirebaseAuthException(code: 'too-many-requests'),
      );

      expect(
        await service.request('maria@exemplo.com'),
        PasswordResetStatus.failure,
      );
    });
  });

  group('ForgotPasswordScreen', () {
    Widget app(PasswordResetService service) {
      final router = GoRouter(
        initialLocation: '/forgot-password',
        routes: [
          GoRoute(
            path: '/forgot-password',
            builder: (_, __) => ForgotPasswordScreen(service: service),
          ),
          GoRoute(
            path: '/login',
            builder: (_, __) => const Scaffold(body: Text('TELA LOGIN')),
          ),
        ],
      );
      return MaterialApp.router(routerConfig: router);
    }

    testWidgets('campo vazio mostra erro e não envia', (tester) async {
      var chamadas = 0;
      await tester.pumpWidget(
        app(PasswordResetService(sender: (e) async => chamadas++)),
      );

      await tester.tap(find.text('Enviar link de recuperação'));
      await tester.pump();

      expect(find.text('Informe o e-mail.'), findsOneWidget);
      expect(chamadas, 0);
    });

    testWidgets('e-mail inválido mostra erro e não envia', (tester) async {
      var chamadas = 0;
      await tester.pumpWidget(
        app(PasswordResetService(sender: (e) async => chamadas++)),
      );

      await tester.enterText(find.byType(TextFormField), 'abc');
      await tester.tap(find.text('Enviar link de recuperação'));
      await tester.pump();

      expect(find.text('Informe um e-mail válido.'), findsOneWidget);
      expect(chamadas, 0);
    });

    testWidgets('mostra carregamento e depois mensagem neutra', (tester) async {
      final completer = Completer<void>();
      await tester.pumpWidget(
        app(PasswordResetService(sender: (e) => completer.future)),
      );

      await tester.enterText(find.byType(TextFormField), 'maria@exemplo.com');
      await tester.tap(find.text('Enviar link de recuperação'));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      completer.complete();
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Se o e-mail informado estiver cadastrado'),
        findsOneWidget,
      );
      expect(find.text('Voltar ao login'), findsOneWidget);
    });

    testWidgets('e-mail inexistente mostra a mesma mensagem de sucesso', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          PasswordResetService(
            sender: (e) async =>
                throw FirebaseAuthException(code: 'user-not-found'),
          ),
        ),
      );

      await tester.enterText(find.byType(TextFormField), 'ninguem@exemplo.com');
      await tester.tap(find.text('Enviar link de recuperação'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Se o e-mail informado estiver cadastrado'),
        findsOneWidget,
      );
    });

    testWidgets('falha de rede mostra mensagem de conexão', (tester) async {
      await tester.pumpWidget(
        app(
          PasswordResetService(
            sender: (e) async =>
                throw FirebaseAuthException(code: 'network-request-failed'),
          ),
        ),
      );

      await tester.enterText(find.byType(TextFormField), 'maria@exemplo.com');
      await tester.tap(find.text('Enviar link de recuperação'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Verifique sua internet'), findsOneWidget);
    });

    testWidgets('botão volta ao login', (tester) async {
      await tester.pumpWidget(app(PasswordResetService(sender: (e) async {})));

      await tester.tap(find.widgetWithText(TextButton, 'Voltar ao login'));
      await tester.pumpAndSettle();

      expect(find.text('TELA LOGIN'), findsOneWidget);
    });
  });
}
