// ╔══════════════════════════════════════════════════════════════╗
// ║  SPLASH SCREEN  —  lib/screens/splash_screen.dart           ║
// ╠══════════════════════════════════════════════════════════════╣
// ║  Pantalla de carga inicial.                                 ║
// ║  Espera a que AuthProvider esté hidratado y redirige:       ║
// ║    → /home  si hay sesión activa                            ║
// ║    → /login si no hay sesión                               ║
// ╚══════════════════════════════════════════════════════════════╝

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/constants.dart';
import '../providers/auth_provider.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {

  late AnimationController _ctrl;
  late Animation<double>   _fadeAnim;
  late Animation<double>   _scaleAnim;

  @override
  void initState() {
    super.initState();

    // Animación de entrada del logo
    _ctrl = AnimationController(
      vsync:    this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnim  = CurvedAnimation(parent: _ctrl, curve: Curves.easeIn);
    _scaleAnim = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack),
    );
    _ctrl.forward();

    // Escuchar cuando AuthProvider termine de hidratar
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAuth();
    });
  }

  void _checkAuth() {
    final auth = context.read<AuthProvider>();

    // Si ya está hidratado, redirigir inmediatamente
    if (auth.hydrated) {
      _redirect(auth.isLoggedIn);
      return;
    }

    // Esperar a que hidrate
    void listener() {
      if (auth.hydrated) {
        auth.removeListener(listener);
        _redirect(auth.isLoggedIn);
      }
    }
    auth.addListener(listener);
  }

  void _redirect(bool loggedIn) {
    if (!mounted) return;
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (!mounted) return;
      context.go(loggedIn ? '/home' : '/login');
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: Center(
        child: FadeTransition(
          opacity: _fadeAnim,
          child: ScaleTransition(
            scale: _scaleAnim,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Logo
                Container(
                  width:  80,
                  height: 80,
                  decoration: BoxDecoration(
                    color:        Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(
                    Icons.travel_explore,
                    color: Colors.white,
                    size:  44,
                  ),
                ),
                const SizedBox(height: 20),
                // Nombre
                const Text(
                  kAppName,
                  style: TextStyle(
                    color:      Colors.white,
                    fontSize:   32,
                    fontWeight: FontWeight.bold,
                    fontStyle:  FontStyle.italic,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  kAppTagline,
                  style: TextStyle(
                    color:    Colors.white.withOpacity(0.8),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 48),
                // Indicador de carga
                SizedBox(
                  width:  28,
                  height: 28,
                  child: CircularProgressIndicator(
                    color:       Colors.white.withOpacity(0.7),
                    strokeWidth: 2.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}