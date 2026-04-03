// ╔══════════════════════════════════════════════════════════════╗
// ║  MAIN  —  lib/main.dart                                     ║
// ╠══════════════════════════════════════════════════════════════╣
// ║  Punto de entrada de la app.                                ║
// ║                                                              ║
// ║  ORDEN DE INICIALIZACIÓN:                                   ║
// ║  1. WidgetsFlutterBinding.ensureInitialized()               ║
// ║  2. initSupabase() — conecta a la BD                        ║
// ║  3. AuthProvider.initialize() — verifica sesión             ║
// ║  4. runApp(NewTourismApp)                                   ║
// ║                                                              ║
// ║  PROVIDERS disponibles en toda la app:                      ║
// ║    AuthProvider — sesión y autenticación                    ║
// ╚══════════════════════════════════════════════════════════════╝

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'core/supabase_client.dart';
import 'core/constants.dart';
import 'providers/auth_provider.dart';
import 'core/app_router.dart';

Future<void> main() async {
  // 1. Inicializar binding de Flutter
  WidgetsFlutterBinding.ensureInitialized();

  // Forzar orientación vertical
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Estilo de la barra de estado
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor:      Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
  ));

  // 2. Inicializar Supabase
  await initSupabase();

  // 3. Crear AuthProvider e inicializar sesión
  final authProvider = AuthProvider();
  await authProvider.initialize();

  // 4. Arrancar la app
  runApp(NewTourismApp(authProvider: authProvider));
}

class NewTourismApp extends StatelessWidget {
  final AuthProvider authProvider;
  const NewTourismApp({super.key, required this.authProvider});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: authProvider),
      ],
      child: Builder(
        builder: (context) {
          // GoRouter necesita el context con providers ya disponibles
          final router = createRouter(context);
          return MaterialApp.router(
            title:            kAppName,
            debugShowCheckedModeBanner: false,
            routerConfig:     router,
            theme: ThemeData(
              useMaterial3:      true,
              colorSchemeSeed:   AppColors.primary,
              scaffoldBackgroundColor: AppColors.background,
              // Fuente del sistema (limpia y legible)
              fontFamily: 'Roboto',
              appBarTheme: const AppBarTheme(
                backgroundColor:  Colors.white,
                foregroundColor:  AppColors.textPrimary,
                elevation:        0,
                centerTitle:      false,
                surfaceTintColor: Colors.transparent,
                systemOverlayStyle: SystemUiOverlayStyle(
                  statusBarColor:          Colors.transparent,
                  statusBarIconBrightness: Brightness.dark,
                ),
              ),
              elevatedButtonTheme: ElevatedButtonThemeData(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  textStyle: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              inputDecorationTheme: InputDecorationTheme(
                filled:      true,
                fillColor:   const Color(0xFFF9FAFB),
                border:      OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:   const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:   const BorderSide(color: AppColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:   const BorderSide(color: AppColors.primary, width: 2),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 14,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}