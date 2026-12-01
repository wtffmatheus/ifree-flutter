// Apoio para os testes de tela: banco falso com dados fictícios, login falso,
// fontes reais e captura de tela opcional. Nada aqui acessa o Firebase real.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ifree_app/core/providers/app_providers.dart';
import 'package:ifree_app/core/router/app_router.dart';
import 'package:ifree_app/core/services/user_role_service.dart';
import 'package:ifree_app/core/theme/app_theme.dart';

const resolucoes = <String, Size>{
  '360x800': Size(360, 800),
  '390x844': Size(390, 844),
  '768x1024': Size(768, 1024),
  '1024x768': Size(1024, 768),
  '1366x768': Size(1366, 768),
  '1920x1080': Size(1920, 1080),
};

/// Pasta das capturas: flutter test --dart-define=CAPTURAS=pasta
const pastaCapturas = String.fromEnvironment('CAPTURAS');

final chaveCaptura = GlobalKey();

bool _fontesCarregadas = false;

/// Carrega Poppins e os ícones do Material para o teste desenhar o texto real.
Future<void> carregarFontes() async {
  if (_fontesCarregadas) return;
  final poppins = FontLoader('Poppins');
  for (final peso in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    poppins.addFont(rootBundle.load('assets/fonts/Poppins-$peso.ttf'));
  }
  await poppins.load();
  final icones = FontLoader('MaterialIcons');
  icones.addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await icones.load();
  _fontesCarregadas = true;
}

Future<void> definirTela(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Banco falso com dados FICTÍCIOS (empresa e freelancer de exemplo).
Future<FakeFirebaseFirestore> criarBancoFalso() async {
  final db = FakeFirebaseFirestore();
  final agora = DateTime(2026, 12, 1, 10);
  Timestamp ts(int horasAtras) =>
      Timestamp.fromDate(agora.subtract(Duration(hours: horasAtras)));

  await db.collection('users').doc('empresa1').set({
    'uid': 'empresa1',
    'role': 'company',
    'name': 'Cantina Exemplo',
    'companyName': 'Cantina Exemplo',
    'email': 'contato@cantina.exemplo',
    'phone': '(15) 3333-0000',
    'address': 'Rua Exemplo, 100, Centro, Sorocaba',
    'establishmentType': 'Restaurante',
    'profileComplete': true,
  });
  await db.collection('users').doc('free1').set({
    'uid': 'free1',
    'role': 'freelancer',
    'name': 'Maria Exemplo',
    'email': 'maria@exemplo.com',
    'phone': '(15) 99999-0000',
    'city': 'Sorocaba',
    'bio': 'Dois anos de experiência como garçonete em eventos e restaurantes.',
    'skills': ['Garçom', 'Atendente', 'Barista'],
    'available': true,
    'profileComplete': true,
    'avaliacaoMedia': 4.5,
    'totalJobs': 2,
    'reviews': [
      {
        'vagaId': 'v4',
        'name': 'Cantina Exemplo',
        'rating': 5,
        'comment': 'Pontual e muito atenciosa com os clientes.',
        'job': 'Garçom para almoço de domingo',
      },
      {
        'vagaId': 'v9',
        'name': 'Buffet Teste',
        'rating': 4,
        'comment': 'Bom trabalho na festa.',
        'job': 'Auxiliar de buffet',
      },
    ],
  });

  final vagas = {
    'v1': {
      'titulo': 'Garçom para jantar de sábado',
      'tipo': 'Garçom',
      'data': '13/12/2026',
      'horario': '18:00 às 23:30',
      'valor': '150,00',
      'quantidade': 2,
      'status': 'ativa',
      'createdAt': ts(1),
    },
    'v2': {
      'titulo': 'Barista para feira gastronômica',
      'tipo': 'Barista',
      'data': '20/12/2026',
      'horario': '09:00 às 17:00',
      'valor': '180,00',
      'quantidade': 1,
      'status': 'ativa',
      'createdAt': ts(5),
    },
    'v3': {
      'titulo':
          'Pizzaiolo com experiência em forno a lenha para rodízio de fim de ano com grande movimento',
      'tipo': 'Pizzaiolo',
      'data': '31/12/2026',
      'horario': '17:00 às 01:00',
      'valor': '1.250,00',
      'quantidade': 12,
      'status': 'ativa',
      'createdAt': ts(9),
    },
    'v4': {
      'titulo': 'Garçom para almoço de domingo',
      'tipo': 'Garçom',
      'data': '23/11/2026',
      'horario': '11:00 às 16:00',
      'valor': '130,00',
      'quantidade': 1,
      'status': 'finalizada',
      'createdAt': ts(300),
    },
  };
  for (final e in vagas.entries) {
    await db.collection('vagas').doc(e.key).set({
      ...e.value,
      'empresa': 'Cantina Exemplo',
      'empresaId': 'empresa1',
      'local': 'Rua Exemplo, 100, Centro, Sorocaba',
      'descricao':
          'Atendimento às mesas, anotação de pedidos e organização do salão. Traje: calça preta e camisa branca.',
      'lat': null,
      'lng': null,
      'updatedAt': e.value['createdAt'],
    });
  }

  Future<void> candidatura(String vagaId, String status, int horas) async {
    final vaga = vagas[vagaId]!;
    await db
        .collection('vagas')
        .doc(vagaId)
        .collection('candidaturas')
        .doc('free1')
        .set({
          'freelancerId': 'free1',
          'vagaId': vagaId,
          'empresaId': 'empresa1',
          'status': status,
          'freelancerName': 'Maria Exemplo',
          'freelancerEmail': 'maria@exemplo.com',
          'freelancerPhone': '(15) 99999-0000',
          'freelancerCity': 'Sorocaba',
          'createdAt': ts(horas),
        });
    await db
        .collection('users')
        .doc('free1')
        .collection('candidaturas_index')
        .doc(vagaId)
        .set({
          'vagaId': vagaId,
          'empresaId': 'empresa1',
          'titulo': vaga['titulo'],
          'empresa': 'Cantina Exemplo',
          'tipo': vaga['tipo'],
          'local': 'Rua Exemplo, 100, Centro, Sorocaba',
          'valor': vaga['valor'],
          'data': vaga['data'],
          'horario': vaga['horario'],
          'status': status,
          'createdAt': ts(horas),
        });
  }

  await candidatura('v1', 'em_analise', 1);
  await candidatura('v2', 'aprovado', 4);
  await candidatura('v4', 'concluido', 200);

  Future<void> aviso(String uid, String titulo, String msg, String tipo,
      String vagaId, bool lida, int horas) {
    return db.collection('users').doc(uid).collection('notifications').add({
      'title': titulo,
      'message': msg,
      'type': tipo,
      'vagaId': vagaId,
      'conversationId': null,
      'read': lida,
      'createdAt': ts(horas),
    });
  }

  await aviso('free1', 'Candidatura aprovada',
      'Você foi aprovado para "Barista para feira gastronômica".', 'aprovado', 'v2', false, 2);
  await aviso('free1', 'Job finalizado',
      'A empresa finalizou "Garçom para almoço de domingo".', 'concluido', 'v4', true, 190);
  await aviso('empresa1', 'Nova candidatura',
      'Maria Exemplo se candidatou para "Garçom para jantar de sábado".', 'candidatura', 'v1', false, 1);

  final conversa = db.collection('chats').doc('v2_empresa1_free1');
  await conversa.set({
    'vagaId': 'v2',
    'empresaId': 'empresa1',
    'freelancerId': 'free1',
    'empresaName': 'Cantina Exemplo',
    'freelancerName': 'Maria Exemplo',
    'vagaTitulo': 'Barista para feira gastronômica',
    'participants': ['empresa1', 'free1'],
  });
  await conversa.collection('messages').add({
    'senderId': 'empresa1',
    'text': 'Oi, Maria! Pode chegar às 8h30 para montar o estande?',
    'createdAt': ts(3),
  });
  await conversa.collection('messages').add({
    'senderId': 'free1',
    'text': 'Combinado, estarei lá às 8h30.',
    'createdAt': ts(2),
  });

  return db;
}

MockFirebaseAuth authFalso(String? uid) {
  if (uid == null) return MockFirebaseAuth();
  final empresa = uid == 'empresa1';
  return MockFirebaseAuth(
    signedIn: true,
    mockUser: MockUser(
      uid: uid,
      email: empresa ? 'contato@cantina.exemplo' : 'maria@exemplo.com',
      displayName: empresa ? 'Cantina Exemplo' : 'Maria Exemplo',
    ),
  );
}

/// App completo (rotas reais) usando o banco e o login falsos.
Future<Widget> appDeTeste({
  required String rota,
  String? uid,
  FakeFirebaseFirestore? db,
  List<Override> overrides = const [],
}) async {
  SharedPreferences.setMockInitialValues({});
  final banco = db ?? await criarBancoFalso();
  final auth = authFalso(uid);
  UserRoleService.cachedRole = uid == null
      ? null
      : (uid == 'empresa1' ? 'company' : 'freelancer');
  final router = buildRouter(
    isLoggedIn: () => auth.currentUser != null,
    initialLocation: rota,
  );
  return ProviderScope(
    overrides: [
      firebaseAuthProvider.overrideWithValue(auth),
      firestoreProvider.overrideWithValue(banco),
      ...overrides,
    ],
    child: RepaintBoundary(
      key: chaveCaptura,
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        routerConfig: router,
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
      ),
    ),
  );
}

/// Salva um PNG da tela atual, se a pasta de capturas foi informada.
Future<void> capturar(WidgetTester tester, String nome) async {
  if (pastaCapturas.isEmpty) return;
  await tester.runAsync(() async {
    for (final el in find.byType(Image).evaluate()) {
      await precacheImage((el.widget as Image).image, el);
    }
  });
  await tester.pumpAndSettle();
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(chaveCaptura),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('$pastaCapturas/$nome.png');
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}
