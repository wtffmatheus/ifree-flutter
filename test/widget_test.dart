// Testes de validação de campos e de regras de acesso das rotas.
// Não usam Firebase real.

import 'package:flutter_test/flutter_test.dart';

import 'package:ifree_app/core/router/app_router.dart';
import 'package:ifree_app/core/utils/app_validators.dart';

void main() {
  group('AppValidators.email', () {
    test('vazio retorna mensagem de erro', () {
      expect(AppValidators.email(''), 'Informe o e-mail.');
      expect(AppValidators.email('   '), 'Informe o e-mail.');
      expect(AppValidators.email(null), 'Informe o e-mail.');
    });

    test('formato inválido retorna mensagem de erro', () {
      expect(AppValidators.email('semarroba'), 'Informe um e-mail válido.');
      expect(AppValidators.email('a@b'), 'Informe um e-mail válido.');
      expect(AppValidators.email('a b@c.com'), 'Informe um e-mail válido.');
    });

    test('e-mail válido retorna null', () {
      expect(AppValidators.email('maria@exemplo.com'), isNull);
      expect(AppValidators.email('  maria@exemplo.com  '), isNull);
    });
  });

  group('AppValidators (outros campos)', () {
    test('telefone', () {
      expect(AppValidators.phone('(11) 91234-5678'), isNull);
      expect(AppValidators.phone('123'), isNotNull);
      expect(AppValidators.phone(''), isNotNull);
    });

    test('valor em dinheiro', () {
      expect(AppValidators.money('50,00'), isNull);
      expect(AppValidators.money('0'), isNotNull);
      expect(AppValidators.money('abc'), isNotNull);
    });

    test('campo obrigatório', () {
      expect(AppValidators.requiredText(''), 'Campo obrigatório.');
      expect(AppValidators.requiredText('ok'), isNull);
    });
  });

  group('redirectForAccess (permissões por tipo de usuário)', () {
    test('sem login só acessa login, auth e recuperar senha', () {
      expect(
        redirectForAccess(loggedIn: false, role: null, location: '/freelancer'),
        '/login',
      );
      expect(
        redirectForAccess(loggedIn: false, role: null, location: '/company'),
        '/login',
      );
      expect(
        redirectForAccess(loggedIn: false, role: null, location: '/login'),
        isNull,
      );
      expect(
        redirectForAccess(
          loggedIn: false,
          role: null,
          location: '/forgot-password',
        ),
        isNull,
      );
    });

    test('freelancer não entra na área da empresa', () {
      expect(
        redirectForAccess(
          loggedIn: true,
          role: 'freelancer',
          location: '/company/create-vacancy',
        ),
        '/freelancer',
      );
      expect(
        redirectForAccess(
          loggedIn: true,
          role: 'freelancer',
          location: '/freelancer/search',
        ),
        isNull,
      );
    });

    test('empresa não entra na área do freelancer', () {
      expect(
        redirectForAccess(
          loggedIn: true,
          role: 'company',
          location: '/freelancer/my-jobs',
        ),
        '/company',
      );
      expect(
        redirectForAccess(
          loggedIn: true,
          role: 'company',
          location: '/company/profile',
        ),
        isNull,
      );
    });

    test('/admin só abre para o perfil admin', () {
      expect(
        redirectForAccess(loggedIn: false, role: null, location: '/admin'),
        '/login',
      );
      expect(
        redirectForAccess(
          loggedIn: true,
          role: 'freelancer',
          location: '/admin',
        ),
        '/freelancer',
      );
      expect(
        redirectForAccess(loggedIn: true, role: 'company', location: '/admin'),
        '/company',
      );
      expect(
        redirectForAccess(loggedIn: true, role: null, location: '/admin'),
        '/freelancer',
      );
      expect(
        redirectForAccess(loggedIn: true, role: 'admin', location: '/admin'),
        isNull,
      );
    });

    test('logado na raiz ou no login vai para a home do seu perfil', () {
      expect(
        redirectForAccess(loggedIn: true, role: 'company', location: '/'),
        '/company',
      );
      expect(
        redirectForAccess(
          loggedIn: true,
          role: 'freelancer',
          location: '/login',
        ),
        '/freelancer',
      );
    });
  });
}
