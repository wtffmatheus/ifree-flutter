import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/utils/app_validators.dart';

/// Resultado do pedido de recuperação de senha.
enum PasswordResetStatus {
  /// Pedido aceito. A tela mostra a mesma mensagem exista o e-mail ou não.
  success,

  /// E-mail vazio ou com formato inválido.
  invalidEmail,

  /// Sem internet ou tempo esgotado.
  networkError,

  /// Qualquer outro erro do Firebase.
  failure,
}

/// Função que realmente envia o e-mail. Em produção é
/// FirebaseAuth.sendPasswordResetEmail; nos testes é uma função falsa.
typedef PasswordResetSender = Future<void> Function(String email);

Future<void> _sendWithFirebase(String email) {
  return FirebaseAuth.instance.sendPasswordResetEmail(email: email);
}

class PasswordResetService {
  final PasswordResetSender _sender;

  PasswordResetService({PasswordResetSender? sender})
    : _sender = sender ?? _sendWithFirebase;

  /// Valida o e-mail e pede ao Firebase o envio do link de redefinição.
  Future<PasswordResetStatus> request(String email) async {
    final cleanEmail = email.trim();

    if (AppValidators.email(cleanEmail) != null) {
      return PasswordResetStatus.invalidEmail;
    }

    try {
      await _sender(cleanEmail).timeout(const Duration(seconds: 20));
      return PasswordResetStatus.success;
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        // Não revela se o e-mail existe: trata como sucesso.
        case 'user-not-found':
          return PasswordResetStatus.success;
        case 'invalid-email':
          return PasswordResetStatus.invalidEmail;
        case 'network-request-failed':
          return PasswordResetStatus.networkError;
        default:
          return PasswordResetStatus.failure;
      }
    } on TimeoutException {
      return PasswordResetStatus.networkError;
    } catch (_) {
      return PasswordResetStatus.failure;
    }
  }
}
