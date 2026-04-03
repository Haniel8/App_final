// ╔══════════════════════════════════════════════════════════════╗
// ║  REGISTER SCREEN  —  lib/screens/auth/register_screen.dart  ║
// ╠══════════════════════════════════════════════════════════════╣
// ║  Pantalla de registro de nuevos usuarios.                   ║
// ║  Campos: nombre completo, correo, contraseña.               ║
// ║  Valida mínimo 6 caracteres en contraseña.                  ║
// ║  Al éxito GoRouter redirige automáticamente a /home.        ║
// ╚══════════════════════════════════════════════════════════════╝

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../providers/auth_provider.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {

  final _nameCtrl  = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl  = TextEditingController();
  bool  _showPass  = false;
  bool  _loading   = false;
  String _error    = '';

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    setState(() { _error = ''; });
    final name  = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final pass  = _passCtrl.text;

    if (name.isEmpty || email.isEmpty || pass.isEmpty) {
      setState(() { _error = 'Completa todos los campos.'; });
      return;
    }
    if (pass.length < 6) {
      setState(() { _error = 'La contraseña debe tener al menos 6 caracteres.'; });
      return;
    }
    setState(() { _loading = true; });
    final err = await context.read<AuthProvider>().register(name, email, pass);
    if (!mounted) return;
    setState(() { _loading = false; });
    if (err != null) setState(() { _error = err; });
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

              // Header
              Row(children: [
                Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.travel_explore, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 12),
                const Text(kAppName,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold,
                    color: AppColors.primary, fontStyle: FontStyle.italic)),
              ]),
              const SizedBox(height: 36),
              const Text('Crear cuenta',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
              const SizedBox(height: 6),
              Row(children: [
                const Text('¿Ya tienes cuenta? ',
                  style: TextStyle(color: AppColors.textSecond, fontSize: 14)),
                GestureDetector(
                  onTap: () => context.go('/login'),
                  child: const Text('Inicia sesión',
                    style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600, fontSize: 14)),
                ),
              ]),
              const SizedBox(height: 32),

              // Campos
              TextField(
                controller:   _nameCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText:  'Nombre completo',
                  prefixIcon: Icon(Icons.person_outline),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller:   _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText:  'Correo electrónico',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller:  _passCtrl,
                obscureText: !_showPass,
                onSubmitted: (_) => _register(),
                decoration: InputDecoration(
                  labelText:  'Contraseña',
                  hintText:   'Mínimo 6 caracteres',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(_showPass ? Icons.visibility_off : Icons.visibility),
                    onPressed: () => setState(() { _showPass = !_showPass; }),
                  ),
                ),
              ),

              // Error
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

              // Botón
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: _loading ? null : _register,
                  child: _loading
                    ? const SizedBox(width: 22, height: 22,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                    : const Text('Crear cuenta'),
                ),
              ),
              const SizedBox(height: 16),

              // Nota de términos
              Text(
                'Al registrarte aceptas nuestros Términos de servicio y Política de privacidad.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}