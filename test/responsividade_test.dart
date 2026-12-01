// Testes de responsividade: renderizam telas nas resoluções de referência
// e verificam que não ocorre exceção de layout (overflow).
// Não usam Firebase real. Dashboards e busca de vagas dependem do Firestore
// e por isso NÃO são renderizados aqui (ver documentacao/criterios_de_aceite.md).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ifree_app/core/theme/app_theme.dart';
import 'package:ifree_app/core/widgets/responsive.dart';
import 'package:ifree_app/features/auth/presentation/auth_page.dart';
import 'package:ifree_app/features/auth/presentation/forgot_password_screen.dart';

const resolucoes = <String, Size>{
  '360x800': Size(360, 800),
  '390x844': Size(390, 844),
  '768x1024': Size(768, 1024),
  '1024x768': Size(1024, 768),
  '1366x768': Size(1366, 768),
  '1920x1080': Size(1920, 1080),
};

Widget _app(Widget home) => ProviderScope(
  child: MaterialApp(theme: AppTheme.freelancerLight, home: home),
);

Future<void> _definirTela(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Cartão simples para simular cartões de oportunidade.
Widget _cartao(int i) => Card(
  child: ListTile(
    title: Text(
      'Vaga de garçom número $i com um título bem comprido para testar',
    ),
    subtitle: const Text('Restaurante Exemplo · R\$ 120,00 · São Paulo - SP'),
    trailing: FilledButton(onPressed: () {}, child: const Text('Candidatar')),
  ),
);

void main() {
  for (final entry in resolucoes.entries) {
    final nome = entry.key;
    final size = entry.value;

    group('Resolução $nome', () {
      testWidgets('login sem overflow', (tester) async {
        await _definirTela(tester, size);
        await tester.pumpWidget(_app(const AuthPage()));
        await tester.pumpAndSettle(const Duration(seconds: 3));
        expect(tester.takeException(), isNull);
        expect(find.text('Esqueci minha senha'), findsOneWidget);
      });

      testWidgets('login com teclado aberto sem overflow', (tester) async {
        await _definirTela(tester, size);
        tester.view.viewInsets = FakeViewPadding(bottom: size.height * 0.4);
        addTearDown(tester.view.resetViewInsets);
        await tester.pumpWidget(_app(const AuthPage()));
        await tester.pumpAndSettle(const Duration(seconds: 3));
        expect(tester.takeException(), isNull);
      });

      testWidgets('cadastro sem overflow', (tester) async {
        await _definirTela(tester, size);
        await tester.pumpWidget(_app(const AuthPage()));
        await tester.pumpAndSettle(const Duration(seconds: 3));
        final aba = find.text('Cadastrar');
        if (aba.evaluate().isNotEmpty) {
          await tester.tap(aba.first);
          await tester.pumpAndSettle(const Duration(seconds: 3));
        }
        expect(tester.takeException(), isNull);
      });

      testWidgets('recuperação de senha sem overflow', (tester) async {
        await _definirTela(tester, size);
        await tester.pumpWidget(_app(const ForgotPasswordScreen()));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(TextFormField), findsOneWidget);
      });

      testWidgets('navegação adaptada e cartões em grade', (tester) async {
        await _definirTela(tester, size);
        await tester.pumpWidget(
          _app(
            AdaptiveShell(
              selectedIndex: 0,
              onSelected: (_) {},
              destinations: const [
                AdaptiveDestination(Icons.home_outlined, Icons.home, 'Início'),
                AdaptiveDestination(Icons.search, Icons.search, 'Buscar'),
                AdaptiveDestination(
                  Icons.work_outline,
                  Icons.work,
                  'Meus Jobs',
                ),
                AdaptiveDestination(
                  Icons.person_outline,
                  Icons.person,
                  'Perfil',
                ),
              ],
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  ResponsiveCardGrid(
                    children: [for (var i = 0; i < 6; i++) _cartao(i)],
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final largo = size.width >= Breakpoints.desktop;
        expect(
          find.byType(NavigationRail),
          largo ? findsOneWidget : findsNothing,
        );
        expect(
          find.byType(NavigationBar),
          largo ? findsNothing : findsOneWidget,
        );
      });
    });
  }

  testWidgets('redimensionar a janela não gera erro', (tester) async {
    for (final size in resolucoes.values) {
      await _definirTela(tester, size);
      await tester.pumpWidget(_app(const ForgotPasswordScreen()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  test('número de colunas por largura', () {
    expect(Breakpoints.columnsFor(360), 1);
    expect(Breakpoints.columnsFor(600), 2);
    expect(Breakpoints.columnsFor(900), 3);
  });
}
