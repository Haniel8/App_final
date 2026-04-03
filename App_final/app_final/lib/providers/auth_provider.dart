// ╔══════════════════════════════════════════════════════════════╗
// ║  AUTH PROVIDER  —  lib/providers/auth_provider.dart         ║
// ╠══════════════════════════════════════════════════════════════╣
// ║  Maneja toda la autenticación de la app.                    ║
// ║                                                              ║
// ║  MÉTODOS:                                                    ║
// ║    login(email, password) → error string | null             ║
// ║    register(name, email, password) → error | null           ║
// ║    signInWithGoogle() → error | null                        ║
// ║    logout()                                                  ║
// ║    updateProfile(name) → error | null                       ║
// ║                                                              ║
// ║  ESTADO:                                                     ║
// ║    isLoggedIn, userId, userName, userEmail, userAvatar      ║
// ║    isLoading, hydrated                                      ║
// ║                                                              ║
// ║  Extiende ChangeNotifier para que GoRouter reaccione        ║
// ║  automáticamente a cambios de sesión.                       ║
// ╚══════════════════════════════════════════════════════════════╝

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/supabase_client.dart';

class AuthProvider extends ChangeNotifier {

  // ── Estado ────────────────────────────────────────────────
  Session? _session;
  Map<String, dynamic>? _profile;
  bool _hydrated = false; // true cuando la sesión inicial ya fue verificada

  // ── Getters ───────────────────────────────────────────────
  bool    get hydrated   => _hydrated;
  bool    get isLoggedIn => _session != null;
  String? get userId     => _session?.user.id;
  String? get userEmail  => _session?.user.email;
  String  get userName   => _profile?['full_name'] ?? userEmail?.split('@').first ?? 'Viajero';
  String? get userAvatar => _profile?['avatar_url'];
  bool    get isOAuthUser {
    final identities = _session?.user.identities ?? [];
    return identities.any((i) => i.provider == 'google' || i.provider == 'facebook');
  }

  // ── Inicialización ────────────────────────────────────────
  // Llamar en main.dart después de initSupabase()
  Future<void> initialize() async {
    // Escuchar cambios de sesión (login, logout, token refresh)
    supabase.auth.onAuthStateChange.listen((data) async {
      _session = data.session;
      if (_session != null) await _loadProfile();
      _hydrated = true;
      notifyListeners();
    });

    // Verificar sesión existente al arrancar
    final session = supabase.auth.currentSession;
    _session = session;
    if (_session != null) await _loadProfile();
    _hydrated = true;
    notifyListeners();
  }

  // ── Cargar perfil desde Supabase ──────────────────────────
  Future<void> _loadProfile() async {
    if (userId == null) return;
    final res = await supabase
        .from('profiles')
        .select()
        .eq('id', userId!)
        .single();
    _profile = res;
  }

  // ── Login con email/password ──────────────────────────────
  Future<String?> login(String email, String password) async {
    try {
      await supabase.auth.signInWithPassword(email: email, password: password);
      return null; // éxito
    } on AuthException catch (e) {
      if (e.message.contains('Invalid login') || e.message.contains('invalid_credentials')) {
        return 'Correo o contraseña incorrectos.';
      }
      if (e.message.contains('Email not confirmed')) {
        return 'Confirma tu correo antes de iniciar sesión.';
      }
      return e.message;
    } catch (e) {
      return 'Error inesperado. Intenta de nuevo.';
    }
  }

  // ── Registro con email/password ───────────────────────────
  Future<String?> register(String name, String email, String password) async {
    try {
      final res = await supabase.auth.signUp(
        email: email,
        password: password,
        data: {'full_name': name},
      );
      // Si no hay sesión automática, hacer login manual
      if (res.session == null) {
        final loginErr = await login(email, password);
        if (loginErr != null) return loginErr;
      }
      // Guardar nombre en profiles
      if (res.user != null) {
        await supabase.from('profiles').upsert({
          'id':        res.user!.id,
          'full_name': name,
        });
      }
      return null;
    } on AuthException catch (e) {
      if (e.message.contains('already registered')) {
        return 'Este correo ya está registrado.';
      }
      return e.message;
    } catch (e) {
      return 'Error inesperado. Intenta de nuevo.';
    }
  }

  // ── Google Sign In ────────────────────────────────────────
  Future<String?> signInWithGoogle() async {
    try {
      const webClientId = 'TU_WEB_CLIENT_ID.apps.googleusercontent.com';

      final googleSignIn = GoogleSignIn(serverClientId: webClientId);
      final googleUser   = await googleSignIn.signIn();
      if (googleUser == null) return 'Inicio cancelado.';

      final googleAuth = await googleUser.authentication;
      final idToken    = googleAuth.idToken;
      if (idToken == null) return 'Error al obtener token de Google.';

      await supabase.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken:  idToken,
        accessToken: googleAuth.accessToken,
      );
      return null;
    } catch (e) {
      return 'Error al iniciar con Google: $e';
    }
  }

  // ── Logout ────────────────────────────────────────────────
  Future<void> logout() async {
    await supabase.auth.signOut();
    _profile = null;
    notifyListeners();
  }

  // ── Actualizar nombre en perfil ───────────────────────────
  Future<String?> updateProfile(String name) async {
    if (userId == null) return 'No hay sesión activa.';
    try {
      await supabase
          .from('profiles')
          .update({'full_name': name})
          .eq('id', userId!);
      _profile = {...?_profile, 'full_name': name};
      notifyListeners();
      return null;
    } catch (e) {
      return 'Error al guardar. Intenta de nuevo.';
    }
  }

  // ── Cambiar contraseña ────────────────────────────────────
  // Solo disponible para usuarios email/password (no OAuth)
  Future<String?> updatePassword(String newPassword) async {
    try {
      await supabase.auth.updateUser(UserAttributes(password: newPassword));
      return null;
    } on AuthException catch (e) {
      return e.message;
    }
  }
}