# Registro de alterações

## 01/12/2026: login sem travamento

- A tela de login às vezes ficava congelada com o botão "Entrar" girando. Depois que a senha era aceita, o app
  lia o perfil (`users/{uid}`) no Firestore sem limite de tempo; na web, essa leitura às vezes demora ou não
  responde. Agora o login espera no máximo 10 segundos e, se passar disso, mostra "A conexão está lenta e o
  login não terminou. Tente novamente." e libera o botão (`auth_page.dart`, `firebase_error_helper.dart`).
- A abertura do app também ganhou limite de tempo (5 s para restaurar a sessão e 8 s para ler o perfil), para a
  tela de abertura não ficar presa (`main.dart`, `user_role_service.dart`).
- Teste novo: `test/login_lento_test.dart`.

## 01/12/2026: reformulação visual e funcional (iFree 2.0)

Identidade visual
- Logo oficial em `public/logo-ifree.png`. Dela saíram a logo transparente, a versão negativa (para fundo
  escuro), o símbolo isolado, o favicon, os ícones web (comuns e maskable), os ícones Android e iOS e a imagem
  da tela de abertura. A logo antiga de baixa resolução (`public/logo.png`) foi removida.
- Paleta em `lib/core/theme/app_colors.dart`: vermelho #D60A13, preto carvão #1F1F1F e fundos neutros.
  Tema único em `app_theme.dart` (claro e escuro), fonte Poppins.
- Componentes reutilizáveis em `lib/core/widgets/app_widgets.dart` (cartões, cartão de vaga, etiquetas de
  situação com ícone e texto, estados vazio e de erro, avatar, mensagens).

Telas
- Todas as telas foram refeitas: login e cadastro, recuperação de senha, início, busca, detalhes da vaga
  (nova, com endereço próprio), candidaturas e perfil do freelancer, painel, publicação e edição de vaga
  (nova), candidatos e perfil da empresa, notificações, chat e administração.
- Navegação: menu lateral a partir de 900 px e menu inferior abaixo disso (`responsive.dart`).
- Tela de abertura na web (`web/index.html`) e no Android.

Correções
- Perfil do freelancer: o salvamento enviava campos de avaliação proibidos pelas regras e falhava.
- Publicar vaga terminava com erro de navegação (`pop` sem tela anterior).
- O freelancer não tinha como abrir a conversa com a empresa.
- Os atalhos de categoria do início não filtravam a busca.
- As notificações não levavam a nenhuma tela.
- Login com Google na web passou a usar o popup do Firebase.
- Ao abrir o app, ele espera o login salvo ser restaurado antes de escolher a tela.
- Consultas ao Firestore deixaram de ser recriadas a cada redesenho da tela.
- Data e horário da vaga com calendário e relógio (antes eram texto livre).

Código e dependências
- Removidos 9 arquivos `.dart` vazios, código sem uso (dados de exemplo, providers duplicados) e os
  pacotes sem uso: `flutter_animate`, `shimmer`, `cached_network_image`, `flutter_rating_bar`, `geocoding`,
  `url_launcher`, `riverpod`, `state_notifier` e `intl` (este último continua instalado como dependência do Flutter).
- Acesso ao Firebase centralizado em `lib/core/providers/app_providers.dart`, o que permite testar as telas
  com banco simulado.
- `firebase.json` ganhou a configuração do Firebase Emulator. Para testar localmente:
  `flutter run -d chrome --dart-define=USE_FIREBASE_EMULATOR=true`.
- Removidos `tools/` (scripts antigos de correção de texto) e `firestore.rules.bak` (mesma versão já guardada no Git).
- Publicação na Vercel (https://ifree-flutter.vercel.app): o build baixava o Flutter "stable" mais novo, que não
  exporta mais `CupertinoPageTransitionsBuilder` pelo `material`, e falhava. A transição do iOS voltou ao padrão
  do Flutter e o `vercel.json` passou a usar o Flutter 3.41.6, a mesma versão dos testes.

Testes
- `test/responsividade_test.dart`: 15 telas × 6 resoluções; `test/fluxos_test.dart`: fluxos principais.
- Resultados em `testes/resultados_dos_testes.md`.

## 30/11/2026: primeira rodada do Envio 2

- Recuperação de senha com `PasswordResetService` e testes com envio simulado.
- Rotas protegidas por perfil (`redirectForAccess`) e perfil carregado ao abrir o app.
- Regras do Firestore revisadas (perfil admin bloqueado no cadastro, avaliações só pela empresa).
- Primeira versão do layout responsivo e testes de responsividade das telas de autenticação.
