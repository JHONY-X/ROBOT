import 'package:flutter/material.dart';

import '../features/auth/auth_api_service.dart';
import '../features/splash/splash_screen.dart';
import '../features/public/landing_screen.dart';
import '../features/public/privacy_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/unauthorized_screen.dart';
import '../features/auth/verify_email_screen.dart';
import '../features/auth/forgot_password_screen.dart';
import '../features/auth/account_settings_screen.dart';
import '../features/employer/employer_registration_screen.dart';
import '../features/candidate/candidate_overview_screen.dart';
import '../features/candidate/candidate_profile_screen.dart';
import '../features/candidate/candidate_interviews_screen.dart';
import '../features/candidate/candidate_placements_screen.dart';
import '../features/candidate/candidate_requests_screen.dart';
import '../features/candidate/candidate_events_screen.dart';
import '../features/candidate/candidate_feedback_screen.dart';
import '../features/employer/employer_overview_screen.dart';
import '../features/employer/employer_search_screen.dart';
import '../features/employer/employer_packages_screen.dart';
import '../features/employer/employer_portal_screens.dart';
import 'dashboard_scaffold.dart';

enum AppRoute {
  splash,
  landing,
  privacy,
  login,
  unauthorized,
  candidateDashboard,
  employerDashboard,
  employerPackages,
  employerPayment,
  employerRegistration,
  verifyEmail,
  forgotPassword,
}

class AppRouter extends StatefulWidget {
  const AppRouter({super.key, this.initialRoute = AppRoute.splash});

  final AppRoute initialRoute;

  @override
  State<AppRouter> createState() => _AppRouterState();
}

class _AppRouterState extends State<AppRouter> {
  late AppRoute _currentRoute;
  final List<AppRoute> _routeHistory = [];
  String? _verificationEmail;
  final AuthApiService _authApi = AuthApiService();
  final _candidateDashboardKey = GlobalKey<DashboardScaffoldState>();
  final _employerDashboardKey = GlobalKey<DashboardScaffoldState>();
  int? _selectedPlanId;

  @override
  void initState() {
    super.initState();
    _currentRoute = widget.initialRoute;
  }

  void _navigateTo(AppRoute route) {
    if (route == _currentRoute) return;
    setState(() {
      if (_currentRoute != AppRoute.splash) {
        _routeHistory.add(_currentRoute);
      }
      _currentRoute = route;
    });
  }

  void _navigateBackTo(AppRoute route) {
    if (route == _currentRoute) return;
    setState(() {
      final routeIndex = _routeHistory.lastIndexOf(route);
      if (routeIndex >= 0) {
        _routeHistory.removeRange(routeIndex, _routeHistory.length);
      } else {
        _routeHistory.clear();
        if (route != AppRoute.landing) {
          _routeHistory.add(AppRoute.landing);
        }
      }
      _currentRoute = route;
    });
  }

  bool get _canPopSystemBack {
    if (_routeHistory.isNotEmpty) return false;
    if (_currentRoute == AppRoute.candidateDashboard) {
      return !(_candidateDashboardKey.currentState?.canGoBack ?? false);
    }
    if (_currentRoute == AppRoute.employerDashboard) {
      return !(_employerDashboardKey.currentState?.canGoBack ?? false);
    }
    return true;
  }

  void _handleSystemBack() {
    final dashboard = switch (_currentRoute) {
      AppRoute.candidateDashboard => _candidateDashboardKey.currentState,
      AppRoute.employerDashboard => _employerDashboardKey.currentState,
      _ => null,
    };
    if (dashboard?.handleSystemBack() ?? false) return;
    if (_routeHistory.isEmpty) return;
    setState(() => _currentRoute = _routeHistory.removeLast());
  }

  void _startEmployerPayment(int planId) {
    setState(() {
      _routeHistory.add(_currentRoute);
      _selectedPlanId = planId;
      _currentRoute = AppRoute.employerPayment;
    });
  }

  void _handleLoginSuccess(String role) {
    setState(() {
      _routeHistory
        ..clear()
        ..add(AppRoute.landing);
      switch (role) {
        case 'employer':
          _currentRoute = AppRoute.employerDashboard;
          break;
        case 'admin':
          _currentRoute = AppRoute.unauthorized;
          break;
        default:
          _currentRoute = AppRoute.candidateDashboard;
          break;
      }
    });
  }

  Future<void> _handleLogout() async {
    try {
      await _authApi.logout();
    } finally {
      if (mounted) _navigateBackTo(AppRoute.landing);
    }
  }

  Future<void> _finishSplash() async {
    final savedRole = await _authApi.restoreRole();
    if (!mounted) return;
    if (savedRole == null) {
      _navigateBackTo(AppRoute.landing);
    } else {
      _handleLoginSuccess(savedRole);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<Object?>(
      canPop: _canPopSystemBack,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleSystemBack();
      },
      child: _buildCurrentRoute(),
    );
  }

  Widget _buildCurrentRoute() {
    switch (_currentRoute) {
      case AppRoute.splash:
        return SplashScreen(onFinish: _finishSplash);

      case AppRoute.landing:
        return LandingScreen(
          onLogin: () => _navigateTo(AppRoute.login),
          onRegisterEmployer: () => _navigateTo(AppRoute.employerRegistration),
          onNavigateCandidate: () => _navigateTo(AppRoute.login),
          onNavigatePrivacy: () => _navigateTo(AppRoute.privacy),
        );

      case AppRoute.privacy:
        return PrivacyScreen(onBack: () => _navigateBackTo(AppRoute.landing));

      case AppRoute.login:
        return LoginScreen(
          onLoginSuccess: _handleLoginSuccess,
          onRegisterEmployer: () => _navigateTo(AppRoute.employerRegistration),
          onBackToHome: () => _navigateBackTo(AppRoute.landing),
          onForgotPassword: () => _navigateTo(AppRoute.forgotPassword),
        );

      case AppRoute.unauthorized:
        return UnauthorizedScreen(
          onReturnHome: () => _navigateBackTo(AppRoute.landing),
        );

      case AppRoute.employerPackages:
        return EmployerPackagesScreen(onSelectPackage: _startEmployerPayment);

      case AppRoute.employerPayment:
        return EmployerPaymentScreen(
          planId: _selectedPlanId,
          onComplete: () => _navigateBackTo(AppRoute.employerDashboard),
          onBack: () => _navigateBackTo(AppRoute.employerDashboard),
        );

      case AppRoute.employerRegistration:
        return EmployerRegistrationScreen(
          onBack: _handleSystemBack,
          onRegistered: (email) {
            _verificationEmail = email;
            _navigateTo(AppRoute.verifyEmail);
          },
        );

      case AppRoute.verifyEmail:
        return VerifyEmailScreen(
          email: _verificationEmail ?? '',
          onBackToLogin: () => _navigateBackTo(AppRoute.login),
        );

      case AppRoute.forgotPassword:
        return ForgotPasswordScreen(
          onBack: () => _navigateBackTo(AppRoute.login),
        );

      case AppRoute.candidateDashboard:
        return DashboardScaffold(
          key: _candidateDashboardKey,
          role: 'candidate',
          onSignOut: _handleLogout,
          navItems: [
            NavItem(
              title: 'Overview',
              icon: Icons.dashboard_outlined,
              screen: CandidateOverviewScreen(
                onStartOnboarding: () =>
                    _candidateDashboardKey.currentState?.selectIndex(1),
                onViewInterviews: () =>
                    _candidateDashboardKey.currentState?.selectIndex(2),
              ),
            ),
            const NavItem(
              title: 'My Profile',
              icon: Icons.person_outline,
              screen: CandidateProfileScreen(),
            ),
            const NavItem(
              title: 'Interviews',
              icon: Icons.calendar_month_outlined,
              screen: CandidateInterviewsScreen(),
            ),
            const NavItem(
              title: 'My Placements',
              icon: Icons.work_outline,
              screen: CandidatePlacementsScreen(),
            ),
            const NavItem(
              title: 'Requests',
              icon: Icons.work_history_outlined,
              screen: CandidateRequestsScreen(),
            ),
            const NavItem(
              title: 'Events',
              icon: Icons.event_outlined,
              screen: CandidateEventsScreen(),
            ),
            const NavItem(
              title: 'Feedback',
              icon: Icons.chat_bubble_outline,
              screen: CandidateFeedbackScreen(),
            ),
            const NavItem(
              title: 'Account settings',
              icon: Icons.manage_accounts_outlined,
              screen: AccountSettingsScreen(),
            ),
          ],
        );

      case AppRoute.employerDashboard:
        return DashboardScaffold(
          key: _employerDashboardKey,
          role: 'employer',
          onSignOut: _handleLogout,
          navItems: [
            NavItem(
              title: 'Overview',
              icon: Icons.dashboard_outlined,
              screen: EmployerOverviewScreen(
                onSearchTalent: () =>
                    _employerDashboardKey.currentState?.selectIndex(1),
                onUpgradePackage: () =>
                    _employerDashboardKey.currentState?.selectIndex(8),
                onRegisterOrganization: () =>
                    _employerDashboardKey.currentState?.selectIndex(3),
                onSavedTalent: () =>
                    _employerDashboardKey.currentState?.selectIndex(2),
                onManageInterviews: () =>
                    _employerDashboardKey.currentState?.selectIndex(7),
              ),
            ),
            const NavItem(
              title: 'Search Talent',
              icon: Icons.search_rounded,
              screen: EmployerSearchScreen(),
            ),
            const NavItem(
              title: 'Saved Talent',
              icon: Icons.bookmark_outline,
              screen: EmployerSavedTalentScreen(),
            ),
            const NavItem(
              title: 'Organization',
              icon: Icons.domain_outlined,
              screen: EmployerOrganizationScreen(),
            ),
            NavItem(
              title: 'Organization documents',
              icon: Icons.description_outlined,
              screen: EmployerOrganizationDocumentsScreen(
                onBackToOrganization: () =>
                    _employerDashboardKey.currentState?.selectIndex(3),
              ),
            ),
            const NavItem(
              title: 'Placements',
              icon: Icons.work_outline,
              screen: EmployerPlacementsScreen(),
            ),
            const NavItem(
              title: 'Recruitment requests',
              icon: Icons.work_history_outlined,
              screen: EmployerRecruitmentRequestsScreen(),
            ),
            const NavItem(
              title: 'Interviews',
              icon: Icons.calendar_month_outlined,
              screen: EmployerInterviewsScreen(),
            ),
            NavItem(
              title: 'Subscribe',
              icon: Icons.add_card_outlined,
              screen: EmployerSubscribeScreen(
                onContinue: _startEmployerPayment,
              ),
            ),
            const NavItem(
              title: 'Subscription',
              icon: Icons.credit_card_outlined,
              screen: EmployerSubscriptionScreen(),
            ),
            const NavItem(
              title: 'Subscription usage',
              icon: Icons.query_stats_outlined,
              screen: EmployerSubscriptionUsageScreen(),
            ),
            const NavItem(
              title: 'Feedback',
              icon: Icons.chat_bubble_outline,
              screen: CandidateFeedbackScreen(employer: true),
            ),
            const NavItem(
              title: 'Account settings',
              icon: Icons.manage_accounts_outlined,
              screen: AccountSettingsScreen(),
            ),
          ],
        );
    }
  }
}
