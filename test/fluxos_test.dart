// Testes dos fluxos principais pela interface, com banco e login falsos
// (dados fictícios). Conferem o que foi gravado no banco depois de cada ação.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'apoio_testes.dart';

void main() {
  setUpAll(carregarFontes);

  Future<void> abrir(WidgetTester tester, String rota, String? uid, db) async {
    await definirTela(tester, const Size(1366, 900));
    await tester.pumpWidget(await appDeTeste(rota: rota, uid: uid, db: db));
    await tester.pumpAndSettle();
  }

  testWidgets('freelancer se candidata e a empresa é avisada', (tester) async {
    final db = await criarBancoFalso();
    await abrir(tester, '/freelancer/vaga/v3', 'free1', db);

    await tester.tap(find.text('Candidatar-me'));
    await tester.pumpAndSettle();
    expect(find.text('Enviar candidatura?'), findsOneWidget);
    await tester.tap(find.text('Enviar candidatura'));
    await tester.pumpAndSettle();

    final cand = await db
        .collection('vagas')
        .doc('v3')
        .collection('candidaturas')
        .doc('free1')
        .get();
    expect(cand.data()?['status'], 'em_analise');
    final indice = await db
        .collection('users')
        .doc('free1')
        .collection('candidaturas_index')
        .doc('v3')
        .get();
    expect(indice.exists, isTrue);
    final avisos = await db
        .collection('users')
        .doc('empresa1')
        .collection('notifications')
        .where('type', isEqualTo: 'candidatura')
        .get();
    expect(avisos.docs.length, 2); // 1 dos dados de exemplo + 1 nova
    expect(find.text('Em análise'), findsWidgets);
  });

  testWidgets('candidatura duplicada não é permitida', (tester) async {
    final db = await criarBancoFalso();
    await abrir(tester, '/freelancer/vaga/v1', 'free1', db);
    // v1 já tem candidatura: o botão não aparece, aparece a situação.
    expect(find.text('Candidatar-me'), findsNothing);
    expect(find.text('Cancelar candidatura'), findsOneWidget);
  });

  testWidgets('empresa aprova candidato e o freelancer é avisado', (
    tester,
  ) async {
    final db = await criarBancoFalso();
    await abrir(tester, '/company/candidates/v1', 'empresa1', db);

    await tester.tap(find.text('Aprovar'));
    await tester.pumpAndSettle();

    final cand = await db
        .collection('vagas')
        .doc('v1')
        .collection('candidaturas')
        .doc('free1')
        .get();
    expect(cand.data()?['status'], 'aprovado');
    final indice = await db
        .collection('users')
        .doc('free1')
        .collection('candidaturas_index')
        .doc('v1')
        .get();
    expect(indice.data()?['status'], 'aprovado');
    final avisos = await db
        .collection('users')
        .doc('free1')
        .collection('notifications')
        .where('type', isEqualTo: 'aprovado')
        .get();
    expect(avisos.docs.length, 2);
    // Depois da aprovação, o contato do freelancer aparece para a empresa.
    expect(find.text('(15) 99999-0000'), findsOneWidget);
  });

  testWidgets('publicar vaga vazia mostra os erros e não grava nada', (
    tester,
  ) async {
    final db = await criarBancoFalso();
    await abrir(tester, '/company/create-vacancy', 'empresa1', db);
    final antes = (await db.collection('vagas').get()).docs.length;

    final botao = find.widgetWithText(FilledButton, 'Publicar vaga');
    await tester.ensureVisible(botao);
    await tester.tap(botao);
    await tester.pumpAndSettle();

    expect(
      find.text('Escreva um título com pelo menos 4 letras.'),
      findsOneWidget,
    );
    expect(find.text('Escolha a data da diária.'), findsOneWidget);
    expect(find.text('Informe o valor.'), findsOneWidget);
    expect((await db.collection('vagas').get()).docs.length, antes);
  });

  testWidgets('editar vaga grava as alterações e volta ao painel', (
    tester,
  ) async {
    final db = await criarBancoFalso();
    await abrir(tester, '/company/vaga/v1/editar', 'empresa1', db);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Título da vaga'),
      'Garçom para jantar de gala',
    );
    final salvar = find.text('Salvar alterações');
    await tester.ensureVisible(salvar);
    await tester.tap(salvar);
    await tester.pumpAndSettle();

    final vaga = await db.collection('vagas').doc('v1').get();
    expect(vaga.data()?['titulo'], 'Garçom para jantar de gala');
    expect(vaga.data()?['horario'], '18:00 às 23:30');
    expect(find.text('Suas vagas'), findsOneWidget);
  });

  testWidgets('atalho de categoria filtra a busca', (tester) async {
    final db = await criarBancoFalso();
    await abrir(tester, '/freelancer/search?tipo=Barista', 'free1', db);
    expect(find.text('Barista para feira gastronômica'), findsOneWidget);
    expect(find.text('Garçom para jantar de sábado'), findsNothing);
    expect(find.text('1 resultado'), findsOneWidget);
  });

  testWidgets('busca por texto sem resultado oferece limpar filtros', (
    tester,
  ) async {
    final db = await criarBancoFalso();
    await abrir(tester, '/freelancer/search', 'free1', db);
    await tester.enterText(find.byType(TextField).first, 'sushiman');
    await tester.pumpAndSettle();
    expect(find.text('Nenhuma vaga com esses filtros'), findsOneWidget);
    await tester.tap(find.text('Limpar filtros'));
    await tester.pumpAndSettle();
    expect(find.text('3 resultados'), findsOneWidget);
  });

  testWidgets('login vazio mostra os erros de validação', (tester) async {
    await abrir(tester, '/login', null, null);
    await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
    await tester.pumpAndSettle();
    expect(find.text('Informe o e-mail.'), findsOneWidget);
    expect(find.text('Informe a senha.'), findsOneWidget);
  });

  testWidgets('cadastro confere senha e confirmação', (tester) async {
    await abrir(tester, '/cadastro', null, null);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nome completo'),
      'Ana',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'E-mail'),
      'ana@exemplo.com',
    );
    await tester.enterText(find.widgetWithText(TextFormField, 'Senha'), '123');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Confirmar senha'),
      '456',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Criar conta'));
    await tester.pumpAndSettle();
    expect(
      find.text('A senha precisa ter pelo menos 6 caracteres.'),
      findsOneWidget,
    );
    expect(find.text('As senhas não são iguais.'), findsOneWidget);
  });

  testWidgets('cadastro como empresa troca o rótulo do nome', (tester) async {
    await abrir(tester, '/cadastro', null, null);
    expect(find.text('Nome completo'), findsOneWidget);
    await tester.tap(find.text('Empresa'));
    await tester.pumpAndSettle();
    expect(find.text('Nome do estabelecimento'), findsOneWidget);
  });

  testWidgets('sair da conta pede confirmação e volta ao login', (
    tester,
  ) async {
    final db = await criarBancoFalso();
    await abrir(tester, '/freelancer/profile', 'free1', db);
    final sair = find.text('Sair da conta');
    await tester.ensureVisible(sair);
    await tester.tap(sair);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Sair'));
    await tester.pumpAndSettle();
    expect(find.text('Entrar no iFree'), findsOneWidget);
  });

  testWidgets('salvar perfil não envia campos de avaliação', (tester) async {
    final db = await criarBancoFalso();
    await abrir(tester, '/freelancer/profile', 'free1', db);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Cidade'),
      'Votorantim',
    );
    final salvar = find.text('Salvar perfil');
    await tester.ensureVisible(salvar);
    await tester.tap(salvar);
    await tester.pumpAndSettle();
    final user = await db.collection('users').doc('free1').get();
    expect(user.data()?['city'], 'Votorantim');
    // A média continua a que a empresa gravou (4,5), sem ser reescrita.
    expect(user.data()?['avaliacaoMedia'], 4.5);
    expect(find.text('Perfil salvo.'), findsOneWidget);
  });

  testWidgets('notificação leva para a vaga e fica marcada como lida', (
    tester,
  ) async {
    final db = await criarBancoFalso();
    await abrir(tester, '/notifications', 'free1', db);
    await tester.tap(find.text('Candidatura aprovada'));
    await tester.pumpAndSettle();
    expect(find.text('Detalhes da vaga'), findsOneWidget);
    expect(find.text('Conversar com a empresa'), findsOneWidget);
    final naoLidas = await db
        .collection('users')
        .doc('free1')
        .collection('notifications')
        .where('read', isEqualTo: false)
        .get();
    expect(naoLidas.docs, isEmpty);
  });

  testWidgets('endereço inexistente mostra página não encontrada', (
    tester,
  ) async {
    await abrir(tester, '/pagina-que-nao-existe', 'free1', null);
    expect(find.text('Página não encontrada'), findsOneWidget);
  });
}
