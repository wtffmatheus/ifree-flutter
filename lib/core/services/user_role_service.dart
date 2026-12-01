import 'package:cloud_firestore/cloud_firestore.dart';

class UserRoleService {
  /// Perfil do usuário logado ('freelancer', 'company' ou 'admin'), guardado
  /// em memória para o router bloquear telas do outro perfil sem consultar o
  /// banco a cada navegação. É null quando ninguém está logado ou ainda não
  /// foi carregado.
  static String? cachedRole;

  /// Converte os nomes antigos de perfil para 'company', 'admin' ou 'freelancer'.
  static String normalize(String? role) {
    if (role == 'company' || role == 'restaurant' || role == 'empresa') {
      return 'company';
    }
    if (role == 'admin') return 'admin';
    return 'freelancer';
  }

  /// Rota inicial de cada perfil.
  static String homeFor(String? role) {
    final normalized = normalize(role);
    if (normalized == 'admin') return '/admin';
    return normalized == 'company' ? '/company' : '/freelancer';
  }

  /// Carrega o perfil do Firestore e guarda em [cachedRole].
  static Future<void> loadRole(String uid) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get()
          .timeout(const Duration(seconds: 8));
      cachedRole = doc.exists
          ? normalize(doc.data()?['role'] as String?)
          : null;
    } catch (_) {
      cachedRole = null;
    }
  }

  static Future<String> getInitialRoute(String uid) async {
    await loadRole(uid);
    return cachedRole == null ? '/auth' : homeFor(cachedRole);
  }
}
