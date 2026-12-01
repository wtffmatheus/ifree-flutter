import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/admin/presentation/admin_dashboard_page.dart';
import '../../features/auth/presentation/auth_page.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/chat/presentation/chat_page.dart';
import '../../features/freelancer/presentation/freelancer_dashboard.dart';
import '../../features/freelancer/presentation/job_detail_screen.dart';
import '../../features/freelancer/presentation/job_search_screen.dart';
import '../../features/freelancer/presentation/my_jobs_page.dart';
import '../../features/freelancer/presentation/profile_freelancer_page.dart';
import '../../features/notifications/presentation/notifications_page.dart';
import '../../features/restaurant/presentation/candidates_screen.dart';
import '../../features/restaurant/presentation/company_dashboard.dart';
import '../../features/restaurant/presentation/create_vacancy_screen.dart';
import '../../features/restaurant/presentation/profile_restaurant_page.dart';
import '../providers/app_providers.dart';
import '../services/user_role_service.dart';
import '../widgets/app_widgets.dart';
import '../widgets/responsive.dart';

/// Regras de acesso das rotas (separadas para poder testar sem Firebase).
/// Retorna o caminho para onde redirecionar, ou null se pode seguir.
String? redirectForAccess({
  required bool loggedIn,
  required String? role,
  required String location,
}) {
  // Telas que podem ser vistas sem login.
  final isPublicRoute =
      location == '/login' ||
      location == '/auth' ||
      location == '/cadastro' ||
      location == '/forgot-password';

  if (!loggedIn) {
    return isPublicRoute ? null : '/login';
  }

  // Logado: não precisa ver login nem a raiz. Vai para a home do seu perfil.
  if (location == '/' ||
      location == '/login' ||
      location == '/auth' ||
      location == '/cadastro') {
    return UserRoleService.homeFor(role);
  }

  // A área /admin é só para o perfil admin. Sem perfil carregado, também bloqueia.
  if (location.startsWith('/admin')) {
    if (role != null && UserRoleService.normalize(role) == 'admin') {
      return null;
    }
    return UserRoleService.homeFor(role);
  }

  // Perfil ainda não carregado: deixa passar (as regras do Firestore protegem os dados).
  if (role == null) return null;

  final normalized = UserRoleService.normalize(role);
  final isCompanyArea = location.startsWith('/company');
  final isFreelancerArea = location.startsWith('/freelancer');

  if (normalized == 'company' && isFreelancerArea) return '/company';
  if (normalized == 'freelancer' && isCompanyArea) return '/freelancer';

  return null;
}

final GoRouter appRouter = buildRouter(
  isLoggedIn: () => FirebaseAuth.instance.currentUser != null,
);

/// Cria o router. [isLoggedIn] é parâmetro para os testes rodarem sem Firebase.
GoRouter buildRouter({
  required bool Function() isLoggedIn,
  String initialLocation = '/',
}) => GoRouter(
  initialLocation: initialLocation,
  redirect: (context, state) {
    return redirectForAccess(
      loggedIn: isLoggedIn(),
      role: UserRoleService.cachedRole,
      location: state.matchedLocation,
    );
  },
  errorBuilder: (context, state) => const NotFoundPage(),
  routes: [
    // A rota '/' só existe para redirecionar (a regra fica em redirectForAccess).
    GoRoute(path: '/', builder: (context, state) => const AuthPage()),
    GoRoute(path: '/login', builder: (context, state) => const AuthPage()),
    GoRoute(path: '/auth', builder: (context, state) => const AuthPage()),
    GoRoute(
      path: '/cadastro',
      builder: (context, state) => const AuthPage(initialTab: 1),
    ),
    GoRoute(
      path: '/forgot-password',
      builder: (context, state) => const ForgotPasswordScreen(),
    ),

    // Área do freelancer
    GoRoute(
      path: '/freelancer',
      builder: (context, state) => const AreaShell(
        area: UserArea.freelancer,
        selectedIndex: 0,
        child: FreelancerDashboard(),
      ),
    ),
    GoRoute(
      path: '/freelancer/search',
      builder: (context, state) => AreaShell(
        area: UserArea.freelancer,
        selectedIndex: 1,
        child: JobSearchScreen(
          key: ValueKey(state.uri.queryParameters['tipo']),
          initialCategory: state.uri.queryParameters['tipo'],
        ),
      ),
    ),
    GoRoute(
      path: '/freelancer/vaga/:vagaId',
      builder: (context, state) => AreaShell(
        area: UserArea.freelancer,
        selectedIndex: null,
        desktopIndex: 1,
        child: JobDetailScreen(vagaId: state.pathParameters['vagaId'] ?? ''),
      ),
    ),
    GoRoute(
      path: '/freelancer/my-jobs',
      builder: (context, state) => const AreaShell(
        area: UserArea.freelancer,
        selectedIndex: 2,
        child: MyJobsPage(),
      ),
    ),
    GoRoute(
      path: '/freelancer/profile',
      builder: (context, state) => const AreaShell(
        area: UserArea.freelancer,
        selectedIndex: 3,
        child: ProfileFreelancerPage(),
      ),
    ),

    // Área da empresa
    GoRoute(
      path: '/company',
      builder: (context, state) => const AreaShell(
        area: UserArea.company,
        selectedIndex: 0,
        child: CompanyDashboard(),
      ),
    ),
    GoRoute(path: '/company/dashboard', redirect: (_, _) => '/company'),
    GoRoute(
      path: '/company/create-vacancy',
      builder: (context, state) => const AreaShell(
        area: UserArea.company,
        selectedIndex: 1,
        child: CreateVacancyScreen(),
      ),
    ),
    GoRoute(
      path: '/company/vaga/:vagaId/editar',
      builder: (context, state) => AreaShell(
        area: UserArea.company,
        selectedIndex: null,
        desktopIndex: 0,
        child: CreateVacancyScreen(vagaId: state.pathParameters['vagaId']),
      ),
    ),
    GoRoute(
      path: '/company/candidates/:vagaId',
      builder: (context, state) => AreaShell(
        area: UserArea.company,
        selectedIndex: null,
        desktopIndex: 0,
        child: CandidatesScreen(vagaId: state.pathParameters['vagaId'] ?? ''),
      ),
    ),
    GoRoute(
      path: '/company/profile',
      builder: (context, state) => const AreaShell(
        area: UserArea.company,
        selectedIndex: 2,
        child: ProfileRestaurantPage(),
      ),
    ),

    // Comuns aos dois perfis
    GoRoute(
      path: '/notifications',
      builder: (context, state) => AreaShell(
        area: UserArea.fromRole(UserRoleService.cachedRole),
        selectedIndex: null,
        notificationsSelected: true,
        child: const NotificationsPage(),
      ),
    ),
    GoRoute(
      path: '/chat',
      builder: (context, state) {
        final conversationId =
            state.uri.queryParameters['conversationId'] ?? '';
        final title = state.uri.queryParameters['title'] ?? 'Conversa';
        return AreaShell(
          area: UserArea.fromRole(UserRoleService.cachedRole),
          selectedIndex: null,
          child: ChatPage(conversationId: conversationId, title: title),
        );
      },
    ),
    GoRoute(
      path: '/admin',
      builder: (context, state) => const AdminDashboardPage(),
    ),
  ],
);

enum UserArea {
  freelancer,
  company;

  static UserArea fromRole(String? role) =>
      UserRoleService.normalize(role) == 'company'
      ? UserArea.company
      : UserArea.freelancer;
}

/// Menu das áreas logadas (freelancer ou empresa), com os dados do usuário.
class AreaShell extends ConsumerWidget {
  final UserArea area;
  final int? selectedIndex;

  /// Item destacado no menu lateral quando a página é interna
  /// (por exemplo, "Vagas" nos detalhes de uma vaga).
  final int? desktopIndex;
  final bool notificationsSelected;
  final Widget child;

  const AreaShell({
    super.key,
    required this.area,
    required this.selectedIndex,
    required this.child,
    this.desktopIndex,
    this.notificationsSelected = false,
  });

  static const freelancerRoutes = [
    '/freelancer',
    '/freelancer/search',
    '/freelancer/my-jobs',
    '/freelancer/profile',
  ];

  static const companyRoutes = [
    '/company',
    '/company/create-vacancy',
    '/company/profile',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isCompany = area == UserArea.company;
    final userData = ref.watch(currentUserDataProvider).value ?? {};
    final unread = ref.watch(unreadNotificationsProvider).value ?? 0;
    final routes = isCompany ? companyRoutes : freelancerRoutes;

    final name =
        (isCompany ? userData['companyName'] : null)?.toString() ??
        userData['name']?.toString() ??
        '';

    final wide = Breakpoints.isWide(context);

    return AdaptiveShell(
      selectedIndex: wide ? (selectedIndex ?? desktopIndex) : selectedIndex,
      onSelected: (index) => context.go(routes[index]),
      notificationsSelected: notificationsSelected,
      unreadNotifications: unread,
      onNotifications: () => context.go('/notifications'),
      onProfile: () => context.go(routes.last),
      userName: name,
      userRoleLabel: isCompany ? 'Empresa' : 'Freelancer',
      userPhoto: userData['photoUrl']?.toString(),
      destinations: isCompany
          ? const [
              AdaptiveDestination(
                Icons.space_dashboard_outlined,
                Icons.space_dashboard_rounded,
                'Painel',
              ),
              AdaptiveDestination(
                Icons.add_box_outlined,
                Icons.add_box_rounded,
                'Publicar vaga',
              ),
              AdaptiveDestination(
                Icons.storefront_outlined,
                Icons.storefront_rounded,
                'Perfil',
              ),
            ]
          : const [
              AdaptiveDestination(
                Icons.home_outlined,
                Icons.home_rounded,
                'Início',
              ),
              AdaptiveDestination(
                Icons.search_rounded,
                Icons.manage_search_rounded,
                'Vagas',
              ),
              AdaptiveDestination(
                Icons.assignment_outlined,
                Icons.assignment_rounded,
                'Candidaturas',
              ),
              AdaptiveDestination(
                Icons.person_outline_rounded,
                Icons.person_rounded,
                'Perfil',
              ),
            ],
      child: child,
    );
  }
}

class NotFoundPage extends ConsumerWidget {
  const NotFoundPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loggedIn = ref.watch(firebaseAuthProvider).currentUser != null;
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const BrandSymbol(size: 64),
                const SizedBox(height: 20),
                Text(
                  'Página não encontrada',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(
                  'O endereço pode estar incorreto ou a página foi removida.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => context.go(
                    loggedIn
                        ? UserRoleService.homeFor(UserRoleService.cachedRole)
                        : '/login',
                  ),
                  child: const Text('Voltar para o início'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
