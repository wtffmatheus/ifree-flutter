// Testes da rota inicial por perfil (BUG-10). Não usam Firebase real.

import 'package:flutter_test/flutter_test.dart';

import 'package:ifree_app/core/services/user_role_service.dart';

void main() {
  group('UserRoleService.homeFor', () {
    test('freelancer e perfil nulo vão para /freelancer', () {
      expect(UserRoleService.homeFor('freelancer'), '/freelancer');
      expect(UserRoleService.homeFor(null), '/freelancer');
    });

    test('empresa (inclusive nomes antigos) vai para /company', () {
      expect(UserRoleService.homeFor('company'), '/company');
      expect(UserRoleService.homeFor('restaurant'), '/company');
      expect(UserRoleService.homeFor('empresa'), '/company');
    });

    test('admin vai para /admin, e não para /freelancer', () {
      expect(UserRoleService.homeFor('admin'), '/admin');
    });
  });
}
