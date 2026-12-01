# Segurança do iFree

Revisão feita em 01/12/2026, proporcional a um projeto acadêmico. Nada foi alterado no Firebase de produção:
nenhuma regra publicada, nenhum deploy e nenhum acesso ao console. As regras foram testadas só no Firebase
Emulator (ambiente local, projeto `demo-ifree`).

## Arquivos sensíveis

Busca na pasta do projeto por chave privada, conta de serviço, keystore, `.env`, token do GitHub e chave AWS:
nada encontrado. Os arquivos `lib/firebase_options.dart`, `android/app/google-services.json` e o
`google-signin-client_id` de `web/index.html` são configuração pública do app cliente. Eles identificam o
projeto, mas não dão acesso aos dados; quem protege os dados são o login e as regras do Firestore.

Pendente no console (o grupo precisa conferir): restringir a chave de API por domínio e aplicativo e manter em
"Domínios autorizados" do Authentication só os endereços usados.

## Regras do Firestore (`firestore.rules`)

As regras não foram alteradas nesta etapa. Elas foram testadas no emulador com usuários de teste, em 36 casos
de permitir e negar. Os 36 tiveram o resultado esperado. Os principais:

| Situação | Resultado |
|---|---|
| Visitante sem login lê vagas | Negado |
| Cadastro escolhendo o perfil admin, ou trocando o próprio perfil depois | Negado |
| Freelancer publica vaga, ou empresa publica em nome de outra | Negado |
| Freelancer altera ou apaga vaga; empresa apaga a própria vaga | Negado |
| Freelancer se candidata em nome de outro, ou se aprova sozinho | Negado |
| Outra empresa lê candidatura de vaga que não é dela | Negado |
| Freelancer grava a própria nota média | Negado |
| Freelancer lê perfil de outro freelancer ou da empresa | Negado |
| Empresa altera o nome de um freelancer | Negado |
| Pessoa de fora lê uma conversa; mensagem com remetente falso | Negado |
| Ler avisos de outra pessoa; aviso com campo extra | Negado |
| Empresa dona aprova candidatura; freelancer cancela a própria | Permitido |

Lista completa: `testes/evidencias/regras_firestore.json`.

## Limitações conhecidas

- Qualquer usuário logado pode criar um aviso para outro usuário, desde que no formato do app. Impedir spam
  exigiria Cloud Functions, que estão fora do escopo.
- Qualquer empresa pode gravar avaliação em um freelancer, mesmo sem ter trabalhado com ele. A interface só
  oferece a avaliação na vaga concluída, mas a regra não confere isso.
- A candidatura guarda o telefone e o e-mail do freelancer. A tela da empresa só mostra esses dados depois
  da aprovação, mas a empresa dona da vaga consegue lê-los no banco antes disso.
- O painel administrativo é só de consulta e o perfil admin é definido apenas pelo console.

## Recuperação de senha

O pedido usa `FirebaseAuth.sendPasswordResetEmail`. O app não guarda senha nem código, e a mensagem de sucesso
é igual para e-mails cadastrados e não cadastrados.
