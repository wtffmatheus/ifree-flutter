import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/services/user_role_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/responsive.dart';
import '../data/chat_repository.dart';

/// Conversa entre empresa e freelancer sobre uma vaga.
class ChatPage extends ConsumerStatefulWidget {
  final String conversationId;
  final String title;

  const ChatPage({super.key, required this.conversationId, required this.title});

  @override
  ConsumerState<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends ConsumerState<ChatPage> {
  final _textCtrl = TextEditingController();
  late final Stream<List<ChatMessage>> _mensagens;
  late final Stream<Map<String, dynamic>?> _conversa;
  Map<String, dynamic>? _dadosConversa;
  int _totalMensagens = 0;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    final repo = ref.read(chatRepositoryProvider);
    _mensagens = repo.watchMessages(widget.conversationId);
    _conversa = repo.watchConversation(widget.conversationId);
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final user = ref.read(firebaseAuthProvider).currentUser;
    final text = _textCtrl.text.trim();
    if (user == null || text.isEmpty || _sending) return;

    setState(() => _sending = true);
    try {
      final primeira = _totalMensagens == 0;
      await ref
          .read(chatRepositoryProvider)
          .sendMessage(
            conversationId: widget.conversationId,
            senderId: user.uid,
            text: text,
          );
      _textCtrl.clear();

      // Na primeira mensagem, avisa a outra pessoa (o aviso abre a conversa).
      final participantes = (_dadosConversa?['participants'] as List?) ?? [];
      final outro = participantes
          .map((e) => e.toString())
          .firstWhere((id) => id != user.uid, orElse: () => '');
      if (primeira && outro.isNotEmpty) {
        await ref
            .read(notificationRepositoryProvider)
            .createNotification(
              uid: outro,
              title: 'Nova conversa',
              message:
                  'Você recebeu uma mensagem sobre "${_dadosConversa?['vagaTitulo'] ?? 'uma vaga'}".',
              type: 'mensagem',
              vagaId: _dadosConversa?['vagaId']?.toString(),
              conversationId: widget.conversationId,
            );
      }
    } catch (_) {
      if (mounted) AppSnack.error(context, 'Mensagem não enviada. Tente de novo.');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(firebaseAuthProvider).currentUser;
    final theme = Theme.of(context);
    final empresa =
        UserRoleService.normalize(UserRoleService.cachedRole) == 'company';

    return StreamBuilder<Map<String, dynamic>?>(
      stream: _conversa,
      builder: (context, convSnap) {
        _dadosConversa = convSnap.data;
        final conversa = convSnap.data ?? const <String, dynamic>{};
        final nomeOutro =
            (empresa ? conversa['freelancerName'] : conversa['empresaName'])
                ?.toString() ??
            '';
        final titulo = nomeOutro.isNotEmpty ? nomeOutro : widget.title;
        final vagaTitulo = conversa['vagaTitulo']?.toString();

        return Scaffold(
          appBar: AppBar(
            leading: BackTo(empresa ? '/company' : '/freelancer/my-jobs'),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titulo),
                if (vagaTitulo != null && vagaTitulo.isNotEmpty)
                  Text(vagaTitulo, style: theme.textTheme.bodySmall),
              ],
            ),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Divider(color: theme.colorScheme.outline),
            ),
          ),
          body: MaxWidthBody(
            maxWidth: 820,
            child: Column(
              children: [
                Expanded(
                  child: StreamBuilder<List<ChatMessage>>(
                    stream: _mensagens,
                    builder: (context, snap) {
                      if (snap.hasError) {
                        return const Padding(
                          padding: EdgeInsets.all(16),
                          child: ErrorState(
                            message: 'Não foi possível abrir a conversa.',
                          ),
                        );
                      }
                      if (!snap.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final msgs = snap.data!;
                      _totalMensagens = msgs.length;
                      if (msgs.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              'Combine horário, traje e ponto de encontro por aqui.',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                        );
                      }
                      // Lista invertida: a mensagem mais nova fica embaixo e
                      // a tela já abre no fim da conversa.
                      return ListView.builder(
                        reverse: true,
                        padding: const EdgeInsets.all(16),
                        itemCount: msgs.length,
                        itemBuilder: (context, i) {
                          final m = msgs[msgs.length - 1 - i];
                          return _Bubble(
                            message: m,
                            mine: m.senderId == user?.uid,
                          );
                        },
                      );
                    },
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(color: theme.colorScheme.outline),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _textCtrl,
                            minLines: 1,
                            maxLines: 4,
                            maxLength: 1000,
                            textInputAction: TextInputAction.send,
                            decoration: const InputDecoration(
                              hintText: 'Escreva uma mensagem',
                              counterText: '',
                            ),
                            onSubmitted: (_) => _send(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filled(
                          tooltip: 'Enviar mensagem',
                          onPressed: _sending ? null : _send,
                          style: IconButton.styleFrom(
                            minimumSize: const Size(52, 52),
                            backgroundColor: theme.colorScheme.primary,
                            foregroundColor: Colors.white,
                          ),
                          icon: _sending
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.send_rounded),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Bubble extends StatelessWidget {
  final ChatMessage message;
  final bool mine;

  const _Bubble({required this.message, required this.mine});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hora = message.createdAt == null
        ? 'enviando'
        : '${message.createdAt!.hour.toString().padLeft(2, '0')}:'
              '${message.createdAt!.minute.toString().padLeft(2, '0')}';

    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
          decoration: BoxDecoration(
            color: mine ? scheme.primary : scheme.surface,
            border: mine ? null : Border.all(color: scheme.outline),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(AppSpacing.radius),
              topRight: const Radius.circular(AppSpacing.radius),
              bottomLeft: Radius.circular(mine ? AppSpacing.radius : 4),
              bottomRight: Radius.circular(mine ? 4 : AppSpacing.radius),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                message.text,
                style: TextStyle(
                  color: mine ? Colors.white : scheme.onSurface,
                  fontSize: 15,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                hora,
                style: TextStyle(
                  color: mine
                      ? Colors.white.withValues(alpha: 0.85)
                      : scheme.onSurfaceVariant,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
