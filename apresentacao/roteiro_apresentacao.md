# Roteiro da apresentação do iFree

Apresentação ao professor: 02/12/2026. Dia do Projeto Integrador: 05/12/2026. Tempo sugerido: 12 minutos.

Antes de começar
- Abrir o app no Chrome (`flutter run -d chrome` ou o link publicado, se houver) com internet.
- Ter uma conta de empresa e uma de freelancer de teste, com e-mails do grupo, e uma vaga já publicada.
- Deixar o relatório (`documentacao/Relatorio_PI_iFree.pdf`) e a pasta `testes/evidencias` abertos.
- Plano B se a internet falhar: mostrar as capturas de `testes/evidencias` e rodar `flutter test`.

| Tempo | Assunto | O que mostrar |
|---|---|---|
| 1 min | Problema: diárias em restaurantes e eventos são combinadas em grupos de mensagem e indicações | Introdução do relatório |
| 1 min | Proposta e ODS 8: vagas com data, horário e valor claros antes da candidatura | Seção 2.2 do relatório |
| 1 min | Comparação com 99Freelas, GetNinjas, Instawork e Indeed Flex, sem dizer que o iFree é melhor | Quadro 1 |
| 3 min | Demonstração da empresa: publicar vaga (calendário e horário), ver candidatos, aprovar, conversar | Conta de empresa |
| 2 min | Demonstração do freelancer: buscar por função, abrir a vaga, candidatar-se, ver a notificação de aprovação | Conta de freelancer |
| 1 min | Responsividade: redimensionar a janela (menu lateral vira menu inferior abaixo de 900 px) | F12, modo dispositivo, 360 e 1366 px |
| 1 min | Recuperação de senha: link no login, mensagem que não revela se o e-mail existe | Tela "Esqueceu sua senha?" |
| 1 min | Testes: 133 automatizados, 36 regras no emulador, 22 de 23 passos no navegador | Quadro 5 e `testes/resultados_dos_testes.md` |
| 1 min | Limitações e próximos passos: parceria e testes com usuários reais, F5 no ambiente real, pagamentos fora do escopo | Considerações finais |

Respostas para perguntas prováveis
- Por que Flutter na web? O mesmo código gera a versão web e Android; a etapa priorizou o navegador.
- Como as permissões funcionam? Além das rotas, as regras do Firestore bloqueiam no servidor o que cada perfil
  não pode fazer, e isso foi testado no emulador.
- A senha fica guardada no app? Não. O Firebase Authentication cuida da senha e do link de redefinição.
