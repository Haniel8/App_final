// ╔══════════════════════════════════════════════════════════════╗
// ║  APP ROUTER  —  lib/core/app_router.dart                    ║
// ╠══════════════════════════════════════════════════════════════╣
// ║  Rutas de la app con GoRouter.                              ║
// ║                                                              ║
// ║  RUTAS:                                                      ║
// ║    /splash       → SplashScreen (carga sesión)              ║
// ║    /login        → LoginScreen                              ║
// ║    /register     → RegisterScreen                           ║
// ║    /home         → HomeScreen (shell con bottomNav)         ║
// ║    /search       → SearchScreen                             ║
// ║    /destination/:id → DestinationDetailScreen               ║
// ║    /reservations → ReservationsScreen                       ║
// ║    /favorites    → FavoritesScreen                          ║
// ║    /chat         → ChatScreen                               ║
// ║    /profile      → ProfileScreen                            ║
// ║                                                              ║
// ║  GUARD: redirige a /login si no hay sesión activa.          ║
// ╚══════════════════════════════════════════════════════════════╝

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../screens/splash_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/search/search_screen.dart';
import '../screens/destination/destination_detail_screen.dart';
import '../screens/reservations/reservations_screen.dart';
import '../screens/favorites/favorites_screen.dart';
import '../screens/chat/chat_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../widgets/bottom_nav_bar.dart';

// Shell key para el bottom nav — mantiene estado entre tabs
final _shellKey = GlobalKey<NavigatorState>();

GoRouter createRouter(BuildContext context) {
  final authProvider = Provider.of<AuthProvider>(context, listen: false);

  return GoRouter(
    initialLocation: '/splash',
    // ── Guard global ─────────────────────────────────────────
    // Redirige a /login si no hay sesión, excepto en splash/auth
    redirect: (context, state) {
      final loggedIn  = authProvider.isLoggedIn;
      final inAuth    = state.matchedLocation == '/login' ||
                        state.matchedLocation == '/register' ||
                        state.matchedLocation == '/splash';
      if (!loggedIn && !inAuth) return '/login';
      if (loggedIn  &&  inAuth && state.matchedLocation != '/splash') return '/home';
      return null;
    },
    refreshListenable: authProvider, // re-evalúa el guard cuando cambia la sesión
    routes: [
      // Splash
      GoRoute(
        path: '/splash',
        builder: (_, __) => const SplashScreen(),
      ),

      // Auth
      GoRoute(
        path: '/login',
        builder: (_, __) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (_, __) => const RegisterScreen(),
      ),

      // Shell con BottomNavBar
      ShellRoute(
        navigatorKey: _shellKey,
        builder: (context, state, child) => BottomNavShell(child: child),
        routes: [
          GoRoute(path: '/home',         builder: (_, __) => const HomeScreen()),
          GoRoute(path: '/search',       builder: (_, __) => const SearchScreen()),
          GoRoute(path: '/reservations', builder: (_, __) => const ReservationsScreen()),
          GoRoute(path: '/favorites',    builder: (_, __) => const FavoritesScreen()),
          GoRoute(path: '/chat',         builder: (_, __) => const ChatScreen()),
        ],
      ),

      // Pantallas fuera del shell (sin bottom nav)
      GoRoute(
        path: '/destination/:id',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '1') ?? 1;
          return DestinationDetailScreen(destinationId: id);
        },
      ),
      GoRoute(
        path: '/profile',
        builder: (_, __) => const ProfileScreen(),
      ),
    ],
  );
}