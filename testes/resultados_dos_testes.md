# Resultados dos testes

Executados em 01/12/2026 na branch `desenvolvimento/pi-envio-2`. Nenhum teste usou o Firebase de produção nem
enviou e-mail para pessoas reais. Foram três tipos de teste:

- Simulado: testes do Flutter (`flutter test`) com banco e login falsos e dados fictícios.
- Emulador: Firebase Emulator, ambiente local oficial do Firebase (projeto `demo-ifree`).
- Navegador: versão web aberta no Chromium e controlada pelo Playwright, ligada ao emulador.

## Comandos

| Comando | Resultado |
|---|---|
| `flutter analyze` | Nenhum problema encontrado |
| `flutter test` | 134 testes aprovados, 0 falhas |
| `flutter build web --release` | Concluído (`build/web`) |

Saída completa: `evidencias/saida_comandos.txt`.

## Funcionalidades

| Funcionalidade | Resultado esperado | Resultado obtido | Tipo | Situação |
|---|---|---|---|---|
| Cadastro de empresa | Conta criada e painel da empresa aberto | Conforme esperado | Navegador | Aprovado |
| Cadastro de freelancer | Conta criada e início do freelancer aberto | Conforme esperado | Navegador | Aprovado |
| Validação do cadastro | Senha curta e confirmação diferente recusadas | Mensagens exibidas | Simulado | Aprovado |
| Login com dados errados | "E-mail ou senha incorretos." | Conforme esperado | Navegador | Aprovado |
| Login com campos vazios | Mensagens nos campos | Conforme esperado | Simulado | Aprovado |
| Login com conexão lenta | Depois de 10 s, aviso de conexão lenta e botão liberado | Conforme esperado | Simulado | Aprovado |
| Publicar vaga | Vaga aparece no painel | Conforme esperado | Navegador | Aprovado |
| Publicar vaga vazia | Erros nos campos e nada gravado | Conforme esperado | Simulado | Aprovado |
| Editar vaga | Alteração gravada e volta ao painel | Conforme esperado | Simulado | Aprovado |
| Buscar vaga por função e por texto | Só as vagas que combinam; opção de limpar filtros | Conforme esperado | Simulado | Aprovado |
| Candidatar-se | Situação "Em análise" e aviso para a empresa | Conforme esperado | Navegador e simulado | Aprovado |
| Candidatura repetida | Botão de candidatura não aparece de novo | Conforme esperado | Simulado | Aprovado |
| Aprovar candidato | Situação "Aprovado", aviso ao freelancer, contato liberado | Conforme esperado | Navegador e simulado | Aprovado |
| Chat | Mensagens dos dois lados e aviso de nova conversa | Conforme esperado | Navegador | Aprovado |
| Notificações | Aviso abre a vaga ou a conversa e fica lido | Conforme esperado | Navegador e simulado | Aprovado |
| Salvar perfil do freelancer | Dados gravados sem enviar campos de avaliação | Conforme esperado | Simulado | Aprovado |
| Sair da conta | Pede confirmação e volta ao login | Conforme esperado | Navegador e simulado | Aprovado |
| Rota protegida sem login | Vai para o login | Conforme esperado | Navegador | Aprovado |
| Freelancer abre /company pelo endereço | Volta para a área do freelancer | Conforme esperado | Navegador | Aprovado |
| Endereço inexistente | Página "não encontrada" com volta ao início | Conforme esperado | Simulado | Aprovado |
| Botões voltar e avançar do navegador | Voltam para a busca e retornam à vaga | Conforme esperado | Navegador | Aprovado |
| Atualizar a página (F5) logado | Continua logado na mesma página | Foi para o login | Navegador | Não verificável no emulador (ver abaixo) |

## Recuperação de senha

| Critério | Tipo | Situação |
|---|---|---|
| S1 Link "Esqueci minha senha" no login | Simulado e navegador | Aprovado |
| S2 Campo vazio recusado sem enviar | Simulado | Aprovado |
| S3 Formato inválido recusado sem enviar | Simulado | Aprovado |
| S4 Pedido pelo serviço oficial do Firebase | Navegador com emulador (link gerado) | Aprovado |
| S5 Carregamento durante o envio | Simulado | Aprovado |
| S6 Mensagem clara após o pedido | Simulado e navegador | Aprovado |
| S7 Falha de conexão tratada | Simulado e navegador sem internet | Aprovado |
| S8 Não revela se o e-mail existe | Simulado e navegador | Aprovado |
| S9 Volta ao login | Simulado | Aprovado |
| S10 Redefinir a senha pelo provedor | Navegador com emulador: nova senha aceita, antiga recusada | Aprovado no emulador; e-mail real pendente |

## Responsividade

15 telas em 360 × 800, 390 × 844, 768 × 1024, 1024 × 768, 1366 × 768 e 1920 × 1080 (90 combinações):
sem overflow, ação principal inteira na tela, menu inferior abaixo de 900 px e lateral a partir de 900 px.
Também passaram o redimensionamento com o app aberto e o texto ampliado em 130%. No navegador, 36 telas foram
abertas nas 6 resoluções sem rolagem horizontal. Capturas: `evidencias/capturas_testes` e
`evidencias/capturas_navegador`.

## Regras do Firestore

36 casos no emulador (permitir e negar), todos com o resultado esperado. Lista: `evidencias/regras_firestore.json`.
Resumo e limitações em `documentacao/relatorio_seguranca.md`.

## Pendências

- F5 logado: no modo emulador, o Firebase para web confere a sessão salva antes de se conectar ao emulador, e a
  sessão é descartada. O app espera a sessão ser restaurada antes de escolher a tela, mas isso só pode ser
  confirmado no Firebase real, com uma conta de teste do grupo.
- Login com Google e recebimento do e-mail de recuperação não foram testados, porque exigem o projeto real.
- Validação com usuários reais e com estabelecimento parceiro: não realizada nesta etapa.

## Bugs encontrados e corrigidos

| Bug | Correção |
|---|---|
| Salvar o perfil do freelancer falhava: o app enviava campos de avaliação que a regra proíbe | O perfil não envia mais esses campos (teste em `fluxos_test.dart`) |
| Publicar vaga terminava com erro de navegação | Volta ao painel com `go` em vez de `pop` |
| Freelancer não conseguia abrir a conversa com a empresa | Botão "Conversar com a empresa" na vaga aprovada |
| Atalhos de categoria não filtravam a busca | Atalho abre a busca já filtrada |
| Notificações não levavam a nenhuma tela | Aviso abre a vaga, os candidatos ou a conversa |
| Notificações no celular abriam sem fundo e sem botão de voltar | Barra própria com voltar |
| A tela de login às vezes congelava: depois da senha aceita, o app esperava sem limite a leitura do perfil no Firestore | Limite de 10 s, com aviso de conexão lenta e botão liberado; abertura do app com limite também (teste em `login_lento_test.dart`, que falhava antes) |
