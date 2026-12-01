import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/services/user_role_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_validators.dart';
import '../../../core/utils/firebase_error_helper.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/responsive.dart';

/// Tela de entrada: login e cadastro (freelancer ou empresa).
class AuthPage extends ConsumerStatefulWidget {
  /// 0 = Entrar, 1 = Criar conta.
  final int initialTab;

  const AuthPage({super.key, this.initialTab = 0});

  /// Tempo máximo esperando o perfil (users/{uid}) depois do login. Na web, o
  /// Firestore reabre a conexão quando o usuário muda e, às vezes, a leitura
  /// demora ou não responde: sem esse limite, o botão ficava girando para sempre.
  static const limiteCarregarPerfil = Duration(seconds: 10);

  @override
  ConsumerState<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends ConsumerState<AuthPage> {
  late int _tab = widget.initialTab;

  final _loginFormKey = GlobalKey<FormState>();
  final _loginEmailCtrl = TextEditingController();
  final _loginPasswordCtrl = TextEditingController();

  final _signupFormKey = GlobalKey<FormState>();
  final _signupNameCtrl = TextEditingController();
  final _signupEmailCtrl = TextEditingController();
  final _signupPasswordCtrl = TextEditingController();
  final _signupConfirmCtrl = TextEditingController();
  String _role = 'freelancer';

  bool _loading = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _loginEmailCtrl.dispose();
    _loginPasswordCtrl.dispose();
    _signupNameCtrl.dispose();
    _signupEmailCtrl.dispose();
    _signupPasswordCtrl.dispose();
    _signupConfirmCtrl.dispose();
    super.dispose();
  }

  void _changeTab(int tab) {
    setState(() {
      _tab = tab;
      _error = null;
    });
  }

  Future<void> _afterLogin(String uid) async {
    final repo = ref.read(authRepositoryProvider);
    final role = await repo
        .getUserRole(uid)
        .timeout(AuthPage.limiteCarregarPerfil);
    if (!mounted) return;
    UserRoleService.cachedRole = UserRoleService.normalize(role);
    context.go(UserRoleService.homeFor(role));
  }

  Future<void> _run(Future<String> Function() action) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final uid = await action();
      await _afterLogin(uid);
    } catch (e) {
      if (mounted) setState(() => _error = FirebaseErrorHelper.authMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _login() async {
    if (_loading || !_loginFormKey.currentState!.validate()) return;
    await _run(() async {
      final cred = await ref
          .read(authRepositoryProvider)
          .signInWithEmail(_loginEmailCtrl.text, _loginPasswordCtrl.text);
      return cred.user!.uid;
    });
  }

  Future<void> _signup() async {
    if (_loading || !_signupFormKey.currentState!.validate()) return;
    await _run(() async {
      final cred = await ref
          .read(authRepositoryProvider)
          .signUp(
            name: _signupNameCtrl.text,
            email: _signupEmailCtrl.text,
            password: _signupPasswordCtrl.text,
            role: _role,
          );
      return cred.user!.uid;
    });
  }

  Future<void> _google() async {
    if (_loading) return;
    await _run(() async {
      final cred = await ref
          .read(authRepositoryProvider)
          .signInWithGoogle(defaultRole: _tab == 1 ? _role : 'freelancer');
      return cred.user!.uid;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLogin = _tab == 0;

    final form = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!Breakpoints.isWide(context)) ...[
          const Center(child: BrandLogo(height: 44)),
          const SizedBox(height: 28),
        ],
        Semantics(
          header: true,
          child: Text(
            isLogin ? 'Entrar no iFree' : 'Criar sua conta',
            style: theme.textTheme.headlineSmall,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          isLogin
              ? 'Acesse suas vagas, candidaturas e conversas.'
              : 'Leva menos de um minuto. Você completa o perfil depois.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 24),
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 0, label: Text('Entrar')),
            ButtonSegment(value: 1, label: Text('Criar conta')),
          ],
          selected: {_tab},
          showSelectedIcon: false,
          onSelectionChanged: _loading ? null : (s) => _changeTab(s.first),
          style: SegmentedButton.styleFrom(
            minimumSize: const Size(0, 46),
            selectedBackgroundColor: theme.colorScheme.secondary,
            selectedForegroundColor: theme.colorScheme.onSecondary,
          ),
        ),
        const SizedBox(height: 24),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: isLogin ? _buildLogin() : _buildSignup(),
        ),
        if (_error != null) ...[
          const SizedBox(height: 16),
          FormErrorBanner(message: _error!),
        ],
        const SizedBox(height: 20),
        FilledButton(
          onPressed: _loading ? null : (isLogin ? _login : _signup),
          child: _loading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: Colors.white,
                    semanticsLabel: 'Carregando',
                  ),
                )
              : Text(isLogin ? 'Entrar' : 'Criar conta'),
        ),
        if (isLogin)
          Align(
            alignment: Alignment.center,
            child: TextButton(
              onPressed: _loading ? null : () => context.go('/forgot-password'),
              child: const Text('Esqueci minha senha'),
            ),
          ),
        const SizedBox(height: 12),
        Row(
          children: [
            const Expanded(child: Divider()),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text('ou', style: theme.textTheme.bodySmall),
            ),
            const Expanded(child: Divider()),
          ],
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _loading ? null : _google,
          icon: const _GoogleMark(),
          label: const Text('Continuar com Google'),
        ),
      ],
    );

    return AuthLayout(child: form);
  }

  Widget _buildLogin() {
    return Form(
      key: _loginFormKey,
      child: AutofillGroup(
        child: Column(
          children: [
            TextFormField(
              controller: _loginEmailCtrl,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'E-mail',
                prefixIcon: Icon(Icons.mail_outline_rounded),
              ),
              validator: AppValidators.email,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _loginPasswordCtrl,
              obscureText: _obscure,
              autofillHints: const [AutofillHints.password],
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: 'Senha',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: _ObscureToggle(
                  obscure: _obscure,
                  onTap: () => setState(() => _obscure = !_obscure),
                ),
              ),
              validator: (v) =>
                  (v ?? '').isEmpty ? 'Informe a senha.' : null,
              onFieldSubmitted: (_) => _login(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSignup() {
    final isCompany = _role == 'company';
    return Form(
      key: _signupFormKey,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Como você vai usar o iFree?',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _RoleOption(
                    icon: Icons.badge_outlined,
                    title: 'Freelancer',
                    subtitle: 'Quero trabalhar',
                    selected: !isCompany,
                    onTap: () => setState(() => _role = 'freelancer'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _RoleOption(
                    icon: Icons.storefront_outlined,
                    title: 'Empresa',
                    subtitle: 'Quero contratar',
                    selected: isCompany,
                    onTap: () => setState(() => _role = 'company'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: _signupNameCtrl,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              autofillHints: [
                isCompany ? AutofillHints.organizationName : AutofillHints.name,
              ],
              decoration: InputDecoration(
                labelText: isCompany
                    ? 'Nome do estabelecimento'
                    : 'Nome completo',
                prefixIcon: Icon(
                  isCompany
                      ? Icons.storefront_outlined
                      : Icons.person_outline_rounded,
                ),
              ),
              validator: (v) => AppValidators.minLength(
                v,
                2,
                message: 'Informe o nome (mínimo de 2 letras).',
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _signupEmailCtrl,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(
                labelText: 'E-mail',
                prefixIcon: Icon(Icons.mail_outline_rounded),
              ),
              validator: AppValidators.email,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _signupPasswordCtrl,
              obscureText: _obscure,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newPassword],
              decoration: InputDecoration(
                labelText: 'Senha',
                helperText: 'Mínimo de 6 caracteres.',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: _ObscureToggle(
                  obscure: _obscure,
                  onTap: () => setState(() => _obscure = !_obscure),
                ),
              ),
              validator: AppValidators.password,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _signupConfirmCtrl,
              obscureText: _obscure,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                labelText: 'Confirmar senha',
                prefixIcon: Icon(Icons.lock_outline_rounded),
              ),
              validator: (v) => v == _signupPasswordCtrl.text
                  ? null
                  : 'As senhas não são iguais.',
              onFieldSubmitted: (_) => _signup(),
            ),
          ],
        ),
      ),
    );
  }
}

/// Moldura das telas de autenticação: painel da marca à esquerda no
/// computador e formulário centralizado (no celular, só o formulário).
class AuthLayout extends StatelessWidget {
  final Widget child;

  const AuthLayout({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final wide = Breakpoints.isWide(context);

    final formArea = SafeArea(
      child: Center(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.symmetric(
            horizontal: wide ? 48 : 20,
            vertical: 32,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Breakpoints.formMax),
            child: child,
          ),
        ),
      ),
    );

    if (!wide) {
      return Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surface,
        body: formArea,
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: Row(
        children: [
          const Expanded(flex: 5, child: _BrandPanel()),
          Expanded(flex: 6, child: formArea),
        ],
      ),
    );
  }
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) {
    const white70 = Color(0xB3FFFFFF);
    return Container(
      color: AppColors.charcoal,
      padding: const EdgeInsets.fromLTRB(56, 48, 56, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const BrandLogo(height: 44, negative: true),
          const Spacer(),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: const Text(
              'Diárias em restaurantes, bares e eventos, do anúncio à avaliação.',
              style: TextStyle(
                color: Colors.white,
                fontSize: 34,
                fontWeight: FontWeight.w700,
                height: 1.2,
              ),
            ),
          ),
          const SizedBox(height: 32),
          const _PanelItem(
            icon: Icons.storefront_rounded,
            text: 'A empresa publica a vaga com data, horário e valor da diária.',
          ),
          const _PanelItem(
            icon: Icons.badge_rounded,
            text: 'O freelancer se candidata e acompanha a resposta pelo app.',
          ),
          const _PanelItem(
            icon: Icons.forum_rounded,
            text: 'Os dois conversam e, no fim, o trabalho recebe uma avaliação.',
          ),
          const Spacer(),
          const Text(
            'Projeto Integrador de Análise e Desenvolvimento de Sistemas, UNISO.',
            style: TextStyle(color: white70, fontSize: 12.5),
          ),
        ],
      ),
    );
  }
}

class _PanelItem extends StatelessWidget {
  final IconData icon;
  final String text;

  const _PanelItem({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.red,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  text,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    height: 1.45,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Mensagem de erro do formulário (lida por leitores de tela na hora).
class FormErrorBanner extends StatelessWidget {
  final String message;

  const FormErrorBanner({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: dark ? const Color(0xFF3B1714) : AppColors.errorSoft,
          borderRadius: BorderRadius.circular(AppSpacing.radius),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.error_outline_rounded,
              color: Theme.of(context).colorScheme.error,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  color: dark ? Colors.white : AppColors.error,
                  fontWeight: FontWeight.w500,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _RoleOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      button: true,
      label: '$title, $subtitle',
      child: Material(
        color: selected ? scheme.primaryContainer : scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radius),
          side: BorderSide(
            color: selected ? scheme.primary : scheme.outline,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSpacing.radius),
          child: ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Icon(
                    icon,
                    color: selected ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ObscureToggle extends StatelessWidget {
  final bool obscure;
  final VoidCallback onTap;

  const _ObscureToggle({required this.obscure, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: obscure ? 'Mostrar senha' : 'Ocultar senha',
      icon: Icon(
        obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
      ),
      onPressed: onTap,
    );
  }
}

/// "G" do Google desenhado com as quatro cores (sem baixar imagem).
class _GoogleMark extends StatelessWidget {
  const _GoogleMark();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 18,
      height: 18,
      child: CustomPaint(painter: _GooglePainter()),
    );
  }
}

class _GooglePainter extends CustomPainter {
  const _GooglePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.2;
    final rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.height - stroke,
    );
    Paint p(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawArc(rect, -0.75, -1.6, false, p(const Color(0xFFEA4335)));
    canvas.drawArc(rect, -2.35, -1.25, false, p(const Color(0xFFFBBC05)));
    canvas.drawArc(rect, 2.55, -1.75, false, p(const Color(0xFF34A853)));
    canvas.drawArc(rect, 0.8, -0.8, false, p(const Color(0xFF4285F4)));
    canvas.drawLine(
      Offset(size.width / 2, size.height / 2),
      Offset(size.width - stroke / 2, size.height / 2),
      p(const Color(0xFF4285F4)),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
