# iFree

O iFree é um aplicativo web e Android que conecta freelancers a restaurantes, bares e eventos que precisam de
gente para trabalhar por diária. A empresa publica a vaga com data, horário e valor; o freelancer se candidata;
a empresa aprova, conversa pelo chat e, no fim, avalia o trabalho.

Projeto Integrador do 3º semestre de Análise e Desenvolvimento de Sistemas da Universidade de Sorocaba (UNISO),
tema Analista Desenvolvedor Web. ODS principal: 8, Trabalho Decente e Crescimento Econômico.

Repositório: https://github.com/wtffmatheus/ifree-flutter

Versão web: https://ifree-flutter.vercel.app

## Tecnologias

Flutter 3.41 e Dart 3.11, Firebase Authentication (e-mail e senha ou Google), Cloud Firestore, go_router e
Riverpod.

## O que o app faz

- Cadastro e login como freelancer ou empresa, e recuperação de senha pelo Firebase.
- Freelancer: busca de vagas por texto e função, detalhes da vaga, candidatura, acompanhamento da situação,
  conversa com a empresa depois de aprovado, perfil com avaliações recebidas.
- Empresa: publicação e edição de vagas, lista de candidatos, aprovação ou recusa, conversa, conclusão do
  trabalho com avaliação, perfil do estabelecimento.
- Notificações dentro do app e painel administrativo de consulta.
- Layout para celular, tablet e computador (menu inferior ou lateral).

## Como rodar

```bash
flutter pub get
flutter run -d chrome        # versão web
flutter test                 # testes automatizados
flutter build web            # gera a versão web em build/web
```

Para testar sem usar o Firebase real, com o Firebase Emulator (precisa do Java 21 e do firebase-tools):

```bash
firebase emulators:start --only auth,firestore --project demo-ifree
flutter run -d chrome --dart-define=USE_FIREBASE_EMULATOR=true
```

## Pastas

- `lib/core`: tema, cores, componentes visuais, rotas e acesso ao Firebase.
- `lib/features`: uma pasta por área (auth, freelancer, restaurant, jobs, chat, notifications, admin).
- `test`: testes automatizados (validações, rotas, recuperação de senha, responsividade e fluxos).
- `firestore.rules`: regras de segurança do banco.
- `documentacao`: relatório do Projeto Integrador, segurança e registro de alterações.
- `testes`: resultados dos testes e evidências.
