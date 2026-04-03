// ╔══════════════════════════════════════════════════════════════╗
// ║  SUPABASE CLIENT  —  lib/core/supabase_client.dart          ║
// ╠══════════════════════════════════════════════════════════════╣
// ║  Inicialización de Supabase. Se llama una sola vez          ║
// ║  en main.dart antes de runApp().                            ║
// ║                                                              ║
// ║  IMPORTANTE: reemplaza las credenciales con las de          ║
// ║  tu proyecto en Supabase → Settings → API.                  ║
// ╚══════════════════════════════════════════════════════════════╝

import 'package:supabase_flutter/supabase_flutter.dart';

// ── Credenciales — REEMPLAZA con las tuyas ────────────────────
const String kSupabaseUrl    = 'https://xymlzsnsffnvszfuolds.supabase.co';
const String kSupabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Inh5bWx6c25zZmZudnN6ZnVvbGRzIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzIzOTUyNzYsImV4cCI6MjA4Nzk3MTI3Nn0.wH1Nl3lsPW_syK9hGguppdP4YXNMVr3riZfLUPBVRwI';

// Acceso global al cliente de Supabase
// Uso: supabase.from('profiles').select(...)
final supabase = Supabase.instance.client;

// Inicializa Supabase — llamar en main() antes de runApp
Future<void> initSupabase() async {
  await Supabase.initialize(
    url:       kSupabaseUrl,
    anonKey:   kSupabaseAnonKey,
    // Configuración de autenticación
    authOptions: const FlutterAuthClientOptions(
      authFlowType: AuthFlowType.pkce, // más seguro en móvil
    ),
  );
}