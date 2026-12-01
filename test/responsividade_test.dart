// Critérios de aceite de responsividade (R1 a R7), verificados em todas as
// telas do app nas 6 resoluções de referência. As telas logadas usam um
// banco falso (fake_cloud_firestore) com dados fictícios; nada vai ao Firebase.
//
// Para salvar capturas: flutter test test/responsividade_test.dart --dart-define=CAPTURAS=pasta

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ifree_app/core/widgets/responsive.dart';

import 'apoio_testes.dart';

class Tela {
  final String nome;
  final String rota;
  final String? uid;

  /// Texto do botão ou elemento principal que precisa estar visível.
  final String principal;

  const Tela(this.nome, this.rota, this.uid, this.principal);
}

const telas = [
  Tela('login', '/login', null, 'Entrar'),
  Tela('cadastro', '/cadastro', null, 'Criar conta'),
  Tela('recuperar_senha', '/forgot-password', null, 'Enviar link de recuperação'),
  Tela('freelancer_inicio', '/freelancer', 'free1', 'Buscar vagas'),
  Tela('freelancer_busca', '/freelancer/search', 'free1', 'Buscar vagas'),
  Tela('freelancer_vaga', '/freelancer/vaga/v3', 'free1', 'Candidatar-me'),
  Tela('freelancer_candidaturas', '/freelancer/my-jobs', 'free1', 'Minhas candidaturas'),
  Tela('freelancer_perfil', '/freelancer/profile', 'free1', 'Salvar perfil'),
  Tela('notificacoes', '/notifications', 'free1', 'Candidatura aprovada'),
  Tela(
    'chat',
    '/chat?conversationId=v2_empresa1_free1&title=Cantina%20Exemplo',
    'free1',
    'Combinado, estarei lá às 8h30.',
  ),
  Tela('empresa_painel', '/company', 'empresa1', 'Publicar vaga'),
  Tela('empresa_publicar', '/company/create-vacancy', 'empresa1', 'Publicar vaga'),
  Tela('empresa_editar', '/company/vaga/v1/editar', 'empresa1', 'Salvar alterações'),
  Tela('empresa_candidatos', '/company/candidates/v1', 'empresa1', 'Aprovar'),
  Tela('empresa_perfil', '/company/profile', 'empresa1', 'Salvar perfil'),
];

void main() {
  setUpAll(carregarFontes);

  for (final res in resolucoes.entries) {
    final size = res.value;
    group('Resolução ${res.key}', () {
      for (final tela in telas) {
        testWidgets('${tela.nome}: sem overflow e ação principal visível', (
          tester,
        ) async {
          await definirTela(tester, size);
          await tester.pumpWidget(await appDeTeste(rota: tela.rota, uid: tela.uid));
          await tester.pumpAndSettle();

          // R1/R6: nenhuma exceção de layout (overflow, sobreposição inválida).
          expect(tester.takeException(), isNull);
          await capturar(tester, '${res.key}_${tela.nome}');

          // R7/R2: a ação principal existe e, depois de rolar até ela,
          // fica inteira dentro da largura da tela.
          final alvo = find.text(tela.principal).first;
          if (find.text(tela.principal).evaluate().isEmpty) {
            // Listas só constroem o que está perto da tela: rola até achar.
            await tester.scrollUntilVisible(
              find.text(tela.principal),
              300,
              scrollable: find
                  .byWidgetPredicate(
                    (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
                  )
                  .first,
            );
          }
          expect(alvo, findsOneWidget);
          await tester.ensureVisible(alvo);
          await tester.pumpAndSettle();
          final r = tester.getRect(alvo);
          expect(r.left, greaterThanOrEqualTo(0));
          expect(r.right, lessThanOrEqualTo(size.width));

          // R3: menu lateral no computador e menu inferior no celular/tablet.
          final logada = tela.uid != null;
          final paginaDeAba = logada && !_paginaInterna(tela.rota);
          if (logada && size.width >= Breakpoints.desktop) {
            expect(find.text('Notificações'), findsWidgets);
            expect(find.byType(NavigationBar), findsNothing);
          } else if (paginaDeAba) {
            expect(find.byType(NavigationBar), findsOneWidget);
          }

        });
      }
    });
  }

  testWidgets('R5: redimensionar a janela com o app aberto não gera erro', (
    tester,
  ) async {
    await definirTela(tester, resolucoes.values.first);
    await tester.pumpWidget(await appDeTeste(rota: '/freelancer', uid: 'free1'));
    await tester.pumpAndSettle();
    for (final size in [...resolucoes.values, ...resolucoes.values.toList().reversed]) {
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('R8: texto ampliado em 130% não quebra o login nem o início', (
    tester,
  ) async {
    await definirTela(tester, const Size(360, 800));
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final rota in ['/login', '/freelancer']) {
      await tester.pumpWidget(
        await appDeTeste(rota: rota, uid: rota == '/login' ? null : 'free1'),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  test('R4: número de colunas de cartões por largura', () {
    expect(Breakpoints.columnsFor(360), 1);
    expect(Breakpoints.columnsFor(768), 2);
    expect(Breakpoints.columnsFor(1366), 3);
  });
}

bool _paginaInterna(String rota) =>
    rota.contains('/vaga/') ||
    rota.contains('/candidates/') ||
    rota.startsWith('/chat') ||
    rota.startsWith('/notifications');
