import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../screens/achievements/achievements_screen.dart';
import '../screens/weight/weight_screen.dart';
import '../screens/analytics/analytics_screen.dart';
import '../screens/auth/forgot_password_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/detail/workout_detail_screen.dart';
import '../screens/goals/goals_screen.dart';
import '../screens/history/history_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/notifications/notifications_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/settings/account_security_screen.dart';
import '../screens/settings/units_screen.dart';
import '../screens/splash/splash_screen.dart';
import '../widgets/common/main_shell.dart';

/// App routes. Signed-out users can only reach the auth screens; the splash
/// screen shows until Firebase reports the restored auth state.
class AppRouter {
  AppRouter._();

  static const _authRoutes = {'/login', '/register', '/forgot-password'};

  static GoRouter create(AuthProvider auth) => GoRouter(
        initialLocation: '/splash',
        refreshListenable: auth,
        redirect: (context, state) {
          final loc = state.matchedLocation;
          switch (auth.status) {
            case AuthStatus.unknown:
              return loc == '/splash' ? null : '/splash';
            case AuthStatus.unauthenticated:
              return _authRoutes.contains(loc) ? null : '/login';
            case AuthStatus.authenticated:
              return (loc == '/splash' || _authRoutes.contains(loc))
                  ? '/home'
                  : null;
          }
        },
        routes: [
          GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
          GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
          GoRoute(
              path: '/register', builder: (_, __) => const RegisterScreen()),
          GoRoute(
              path: '/forgot-password',
              builder: (_, __) => const ForgotPasswordScreen()),
          GoRoute(
              path: '/notifications',
              builder: (_, __) => const NotificationsScreen()),
          GoRoute(path: '/units', builder: (_, __) => const UnitsScreen()),
          GoRoute(
              path: '/account-security',
              builder: (_, __) => const AccountSecurityScreen()),
          GoRoute(
              path: '/achievements',
              builder: (_, __) => const AchievementsScreen()),
          GoRoute(path: '/weight', builder: (_, __) => const WeightScreen()),
          ShellRoute(
            builder: (context, state, child) => MainShell(child: child),
            routes: [
              GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
              GoRoute(
                  path: '/history', builder: (_, __) => const HistoryScreen()),
              GoRoute(
                  path: '/analytics',
                  builder: (_, __) => const AnalyticsScreen()),
              GoRoute(path: '/goals', builder: (_, __) => const GoalsScreen()),
              GoRoute(
                  path: '/profile', builder: (_, __) => const ProfileScreen()),
            ],
          ),
          GoRoute(
            path: '/detail/:sessionId',
            builder: (context, state) => WorkoutDetailScreen(
                sessionId: state.pathParameters['sessionId']!),
          ),
        ],
      );
}
