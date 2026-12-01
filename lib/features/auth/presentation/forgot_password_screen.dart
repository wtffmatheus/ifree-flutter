import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_validators.dart';
import '../data/password_reset_service.dart';
import 'auth_page.dart';

/// Recuperação de senha pelo Firebase Authentication. O próprio Firebase envia
/// o e-mail com o link seguro; o app não guarda senha nem código.
class ForgotPasswordScreen extends StatefulWidget {
  /// [service] existe para os testes trocarem o envio real por um falso.
  final PasswordResetService? service;

  const ForgotPasswordScreen({super.key, this.service});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  late final PasswordResetService _service =
      widget.service ?? PasswordResetService();

  bool _loading = false;
  bool _sent = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_loading) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    final status = await _service.request(_emailCtrl.text);
    if (!mounted) return;

    setState(() {
      _loading = false;
      switch (status) {
        case PasswordResetStatus.success:
          _sent = true;
        case PasswordResetStatus.invalidEmail:
          _errorMessage = 'Informe um e-mail válido.';
        case PasswordResetStatus.networkError:
          _errorMessage =
              'Não foi possível conectar. Verifique sua internet e tente novamente.';
        case PasswordResetStatus.failure:
          _errorMessage =
              'Não foi possível enviar agora. Tente novamente em alguns minutos.';
      }
    });
  }

  void _backToLogin() => context.go('/login');

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: _sent ? _buildSuccess() : _buildForm(),
      ),
    );
  }

  Widget _buildSuccess() {
    final theme = Theme.of(context);
    return Semantics(
      liveRegion: true,
      child: Column(
        key: const ValueKey('sucesso'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.successSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.mark_email_read_outlined,
              size: 32,
              color: AppColors.success,
            ),
          ),
          const SizedBox(height: 20),
          Text('Verifique seu e-mail', style: theme.textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(
            'Se o e-mail informado estiver cadastrado, você receberá um link '
            'para criar uma nova senha. Confira também a caixa de spam.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'O link é enviado pelo Firebase e vale por tempo limitado.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 28),
          FilledButton(
            onPressed: _backToLogin,
            child: const Text('Voltar ao login'),
          ),
        ],
      ),
    );
  }

  Widget _buildForm() {
    final theme = Theme.of(context);
    return Form(
      key: _formKey,
      child: Column(
        key: const ValueKey('formulario'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: _loading ? null : _backToLogin,
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.onSurface,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.arrow_back_rounded, size: 20),
                  SizedBox(width: 6),
                  Text('Voltar ao login'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Semantics(
            header: true,
            child: Text(
              'Esqueceu sua senha?',
              style: theme.textTheme.headlineSmall,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Digite o e-mail da sua conta. Vamos enviar um link para você '
            'criar uma nova senha.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 24),
          TextFormField(
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            textInputAction: TextInputAction.done,
            enabled: !_loading,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'E-mail',
              prefixIcon: Icon(Icons.mail_outline_rounded),
            ),
            validator: AppValidators.email,
            onFieldSubmitted: (_) => _send(),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 16),
            FormErrorBanner(message: _errorMessage!),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _loading ? null : _send,
            child: _loading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      semanticsLabel: 'Enviando',
                    ),
                  )
                : const Text('Enviar link de recuperação'),
          ),
        ],
      ),
    );
  }
}
