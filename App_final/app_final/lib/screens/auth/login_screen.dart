// ╔══════════════════════════════════════════════════════════════╗
// ║  LOGIN SCREEN  —  lib/screens/auth/login_screen.dart        ║
// ╠══════════════════════════════════════════════════════════════╣
// ║  Pantalla de inicio de sesión.                              ║
// ║                                                              ║
// ║  MÉTODOS DE LOGIN:                                          ║
// ║    - Email / contraseña                                     ║
// ║    - Google Sign In                                         ║
// ║                                                              ║
// ║  Valida campos antes de llamar al AuthProvider.             ║
// ║  Muestra errores inline debajo del formulario.              ║
// ║  Al éxito GoRouter redirige automáticamente a /home.        ║
// ╚══════════════════════════════════════════════════════════════╝

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../providers/auth_provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {

  final _emailCtrl    = TextEditingController();
  final _passCtrl     = TextEditingController();
  bool  _showPass     = false;
  bool  _loading      = false;
  bool  _googleLoad   = false;
  String _error       = '';

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  // ── Login email/password ───────────────────────────────────
  Future<void> _login() async {
    setState(() { _error = ''; });
    final email = _emailCtrl.text.trim();
    final pass  = _passCtrl.text;
    if (email.isEmpty || pass.isEmpty) {
      setState(() { _error = 'Completa todos los campos.'; });
      return;
    }
    setState(() { _loading = true; });
    final err = await context.read<AuthProvider>().login(email, pass);
    if (!mounted) return;
    setState(() { _loading = false; });
    if (err != null) setState(() { _error = err; });
    // Si no hay error GoRouter redirige automáticamente
  }

  // ── Google Sign In ─────────────────────────────────────────
  Future<void> _googleSignIn() async {
    setState(() { _googleLoad = true; _error = ''; });
    final err = await context.read<AuthProvider>().signInWithGoogle();
    if (!mounted) return;
    setState(() { _googleLoad = false; });
    if (err != null && err != 'Inicio cancelado.') {
      setState(() { _error = err; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 48),

              // ── Header ──────────────────────────────────────
              Row(
                children: [
                  Container(
                    width: 44, height: 44,
                    decoration: BoxDecoration(
                      color:        AppColors.primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.travel_explore, color: Colors.white, size: 24),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    kAppName,
                    style: TextStyle(
                      fontSize: 22, fontWeight: FontWeight.bold,
                      color: AppColors.primary, fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 36),
              const Text(
                'Iniciar sesión',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Text('¿No tienes cuenta? ', style: TextStyle(color: AppColors.textSecond, fontSize: 14)),
                  GestureDetector(
                    onTap: () => context.go('/register'),
                    child: const Text('Regístrate gratis',
                      style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600, fontSize: 14)),
                  ),
                ],
              ),
              const SizedBox(height: 32),

              // ── Campos ──────────────────────────────────────
              TextField(
                controller:   _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText:   'Correo electrónico',
                  prefixIcon:  Icon(Icons.email_outlined),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller:  _passCtrl,
                obscureText: !_showPass,
                onSubmitted: (_) => _login(),
                decoration: InputDecoration(
                  labelText:  'Contraseña',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(_showPass ? Icons.visibility_off : Icons.visibility),
                    onPressed: () => setState(() { _showPass = !_showPass; }),
                  ),
                ),
              ),

              // ── Error ────────────────────────────────────────
              if (_error.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color:        const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(10),
                    border:       Border.all(color: const Color(0xFFFECACA)),
                  ),
                  child: Text(_error,
                    style: const TextStyle(color: AppColors.error, fontSize: 13)),
                ),
              ],
              const SizedBox(height: 24),

              // ── Botón principal ──────────────────────────────
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: _loading ? null : _login,
                  child: _loading
                    ? const SizedBox(width: 22, height: 22,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                    : const Text('Entrar a mi cuenta'),
                ),
              ),
              const SizedBox(height: 20),

              // ── Divisor ──────────────────────────────────────
              Row(children: [
                const Expanded(child: Divider()),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text('o continúa con',
                    style: TextStyle(color: Colors.grey.shade500, fontSize: 13)),
                ),
                const Expanded(child: Divider()),
              ]),
              const SizedBox(height: 20),

              // ── Google ───────────────────────────────────────
              SizedBox(
                height: 50,
                child: OutlinedButton.icon(
                  onPressed: _googleLoad ? null : _googleSignIn,
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: _googleLoad
                    ? const SizedBox(width: 18, height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : Image.network(
                        'https://www.google.com/favicon.ico',
                        width: 20, height: 20,
                        errorBuilder: (_, __, ___) => const Icon(Icons.g_mobiledata, size: 22),
                      ),
                  label: const Text('Continuar con Google',
                    style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w500)),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}