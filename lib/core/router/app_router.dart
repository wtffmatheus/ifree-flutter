import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/admin/presentation/admin_dashboard_page.dart';
import '../../features/auth/presentation/auth_page.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/chat/presentation/chat_page.dart';
import '../../features/freelancer/presentation/freelancer_dashboard.dart';
import '../../features/freelancer/presentation/job_search_screen.dart';
import '../../features/freelancer/presentation/my_jobs_page.dart';
import '../../features/freelancer/presentation/profile_freelancer_page.dart';
import '../../features/notifications/presentation/notifications_page.dart';
import '../../features/restaurant/presentation/candidates_screen.dart';
import '../../features/restaurant/presentation/company_dashboard.dart';
import '../../features/restaurant/presentation/create_vacancy_screen.dart';
import '../../features/restaurant/presentation/profile_restaurant_page.dart';
import '../services/user_role_service.dart';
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
      location == '/forgot-password';

  if (!loggedIn) {
    return isPublicRoute ? null : '/login';
  }

  // Logado: não precisa ver login nem a raiz. Vai para a home do seu perfil.
  if (location == '/' || location == '/login' || location == '/auth') {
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

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  debugLogDiagnostics: true,
  redirect: (context, state) {
    return redirectForAccess(
      loggedIn: FirebaseAuth.instance.currentUser != null,
      role: UserRoleService.cachedRole,
      location: state.matchedLocation,
    );
  },
  errorBuilder: (context, state) {
    return _NotFoundPage(
      message: state.error?.toString() ?? 'Rota não encontrada.',
    );
  },
  routes: [
    // A rota '/' só existe para redirecionar (a regra fica em redirectForAccess).
    GoRoute(path: '/', builder: (context, state) => const AuthPage()),
    GoRoute(path: '/login', builder: (context, state) => const AuthPage()),
    GoRoute(
      path: '/forgot-password',
      builder: (context, state) => const ForgotPasswordScreen(),
    ),
    GoRoute(path: '/auth', builder: (context, state) => const AuthPage()),

    GoRoute(
      path: '/freelancer',
      builder: (context, state) => const _FreelancerShell(
        selectedIndex: 0,
        child: FreelancerDashboard(),
      ),
    ),
    GoRoute(
      path: '/freelancer/search',
      builder: (context, state) =>
          const _FreelancerShell(selectedIndex: 1, child: JobSearchScreen()),
    ),
    GoRoute(
      path: '/freelancer/my-jobs',
      builder: (context, state) =>
          const _FreelancerShell(selectedIndex: 2, child: MyJobsPage()),
    ),
    GoRoute(
      path: '/freelancer/profile',
      builder: (context, state) => const _FreelancerShell(
        selectedIndex: 3,
        child: ProfileFreelancerPage(),
      ),
    ),

    GoRoute(
      path: '/company',
      builder: (context, state) =>
          const _CompanyShell(selectedIndex: 0, child: CompanyDashboard()),
    ),
    GoRoute(
      path: '/company/dashboard',
      builder: (context, state) =>
          const _CompanyShell(selectedIndex: 0, child: CompanyDashboard()),
    ),
    GoRoute(
      path: '/company/create-vacancy',
      builder: (context, state) =>
          const MaxWidthBody(maxWidth: 800, child: CreateVacancyScreen()),
    ),
    GoRoute(
      path: '/company/profile',
      builder: (context, state) =>
          const _CompanyShell(selectedIndex: 1, child: ProfileRestaurantPage()),
    ),
    GoRoute(
      path: '/company/candidates/:vagaId',
      builder: (context, state) {
        final vagaId = state.pathParameters['vagaId'] ?? '';

        return MaxWidthBody(child: CandidatesScreen(vagaId: vagaId));
      },
    ),

    GoRoute(
      path: '/notifications',
      builder: (context, state) =>
          const MaxWidthBody(maxWidth: 800, child: NotificationsPage()),
    ),
    GoRoute(
      path: '/admin',
      builder: (context, state) =>
          const MaxWidthBody(child: AdminDashboardPage()),
    ),
    GoRoute(
      path: '/chat',
      builder: (context, state) {
        final conversationId =
            state.uri.queryParameters['conversationId'] ?? '';
        final title = state.uri.queryParameters['title'] ?? 'Chat';

        return MaxWidthBody(
          maxWidth: 800,
          child: ChatPage(conversationId: conversationId, title: title),
        );
      },
    ),
  ],
);

class _FreelancerShell extends StatelessWidget {
  final int selectedIndex;
  final Widget child;

  const _FreelancerShell({required this.selectedIndex, required this.child});

  void _goToTab(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go('/freelancer');
        break;
      case 1:
        context.go('/freelancer/search');
        break;
      case 2:
        context.go('/freelancer/my-jobs');
        break;
      case 3:
        context.go('/freelancer/profile');
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdaptiveShell(
      selectedIndex: selectedIndex,
      onSelected: (index) => _goToTab(context, index),
      destinations: const [
        AdaptiveDestination(Icons.home_outlined, Icons.home_rounded, 'Início'),
        AdaptiveDestination(
          Icons.search_outlined,
          Icons.search_rounded,
          'Buscar',
        ),
        AdaptiveDestination(
          Icons.work_outline_rounded,
          Icons.work_rounded,
          'Meus Jobs',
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

class _CompanyShell extends StatelessWidget {
  final int selectedIndex;
  final Widget child;

  const _CompanyShell({required this.selectedIndex, required this.child});

  void _goToTab(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go('/company');
        break;
      case 1:
        context.go('/company/profile');
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdaptiveShell(
      selectedIndex: selectedIndex,
      onSelected: (index) => _goToTab(context, index),
      destinations: const [
        AdaptiveDestination(
          Icons.dashboard_outlined,
          Icons.dashboard_rounded,
          'Painel',
        ),
        AdaptiveDestination(
          Icons.storefront_outlined,
          Icons.storefront_rounded,
          'Perfil',
        ),
      ],
      child: child,
    );
  }
}

class _NotFoundPage extends StatelessWidget {
  final String message;

  const _NotFoundPage({required this.message});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text('Página não encontrada')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, size: 54),
              const SizedBox(height: 14),
              const Text(
                'Página não encontrada',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: () {
                  if (user == null) {
                    context.go('/login');
                  } else {
                    context.go(
                      UserRoleService.homeFor(UserRoleService.cachedRole),
                    );
                  }
                },
                icon: const Icon(Icons.home_rounded),
                label: const Text('Voltar para o início'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
