import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';

/// Traduz erros do Firebase Authentication para mensagens em português.
/// Login com dados errados recebe sempre a mesma mensagem, para não revelar
/// quais e-mails estão cadastrados.
class FirebaseErrorHelper {
  static String authMessage(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-email':
          return 'O e-mail informado não é válido.';
        case 'user-disabled':
          return 'Esta conta foi desativada.';
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
        case 'INVALID_LOGIN_CREDENTIALS':
          return 'E-mail ou senha incorretos.';
        case 'email-already-in-use':
          return 'Este e-mail já tem conta. Entre com ele ou recupere a senha.';
        case 'weak-password':
          return 'Senha fraca. Use pelo menos 6 caracteres.';
        case 'operation-not-allowed':
          return 'Este tipo de login não está habilitado.';
        case 'network-request-failed':
          return 'Sem conexão. Verifique sua internet e tente de novo.';
        case 'too-many-requests':
          return 'Muitas tentativas seguidas. Aguarde alguns minutos.';
        case 'popup-closed-by-user':
        case 'cancelled-popup-request':
          return 'Login com Google cancelado.';
        case 'popup-blocked':
          return 'O navegador bloqueou a janela do Google. Libere pop-ups e tente de novo.';
        default:
          return 'Não foi possível entrar agora. Tente novamente.';
      }
    }

    if (error is TimeoutException) {
      return 'A conexão está lenta e o login não terminou. Tente novamente.';
    }

    if (error.toString().contains('cancelado')) {
      return 'Login com Google cancelado.';
    }

    return 'Ocorreu um erro inesperado. Tente novamente.';
  }
}
