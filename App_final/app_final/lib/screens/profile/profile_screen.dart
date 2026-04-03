// ╔══════════════════════════════════════════════════════════════╗
// ║  PROFILE SCREEN  —  lib/screens/profile/profile_screen.dart ║
// ╠══════════════════════════════════════════════════════════════╣
// ║  ÍNDICE                                                      ║
// ║                                                              ║
// ║  #1  AVATAR               → línea ~80                       ║
// ║      Foto de perfil con botón cámara para cambiarla.        ║
// ║                                                              ║
// ║  #2  EDITAR NOMBRE        → línea ~120                      ║
// ║      Campo editable. Guarda en Supabase profiles.           ║
// ║                                                              ║
// ║  #3  CAMBIAR CONTRASEÑA   → línea ~155                      ║
// ║      Solo visible si NO es usuario OAuth.                   ║
// ║                                                              ║
// ║  #4  ESTADÍSTICAS         → línea ~185                      ║
// ║      Reservas activas, destinos visitados.                  ║
// ║                                                              ║
// ║  #5  LOGOUT               → línea ~210                      ║
// ║      Botón cerrar sesión con confirmación.                  ║
// ╚══════════════════════════════════════════════════════════════╝

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/constants.dart';
import '../../core/supabase_client.dart';
import '../../providers/auth_provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {

  final _nameCtrl    = TextEditingController();
  final _newPassCtrl = TextEditingController();
  final _confPassCtrl= TextEditingController();
  bool  _savingName  = false;
  bool  _savedName   = false;
  bool  _savingPass  = false;
  bool  _savedPass   = false;
  bool  _showNew     = false;
  bool  _showConf    = false;
  String _passError  = '';
  bool  _uploadingAvatar = false;

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthProvider>();
    _nameCtrl.text = auth.userName;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _newPassCtrl.dispose();
    _confPassCtrl.dispose();
    super.dispose();
  }

  // ── #1  CAMBIAR AVATAR ────────────────────────────────────
  Future<void> _pickAvatar() async {
    final picker = ImagePicker();
    final file   = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (file == null || !mounted) return;

    final auth = context.read<AuthProvider>();
    if (auth.userId == null) return;

    setState(() { _uploadingAvatar = true; });
    try {
      final bytes = await file.readAsBytes();
      final ext   = file.path.split('.').last.toLowerCase();
      final path  = 'avatars/${auth.userId}.$ext';

      await supabase.storage.from('avatars').uploadBinary(
        path, bytes,
        fileOptions: FileOptions(upsert: true, contentType: 'image/$ext'),
      );
      final url = supabase.storage.from('avatars').getPublicUrl(path);
      // Agregar cache bust
      final urlWithBust = '$url?t=${DateTime.now().millisecondsSinceEpoch}';
      await supabase.from('profiles')
          .update({'avatar_url': urlWithBust}).eq('id', auth.userId!);
      await auth.initialize(); // refrescar perfil
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error subiendo foto: $e')));
      }
    } finally {
      if (mounted) setState(() { _uploadingAvatar = false; });
    }
  }

  // ── #2  GUARDAR NOMBRE ────────────────────────────────────
  Future<void> _saveName() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    setState(() { _savingName = true; });
    final err = await context.read<AuthProvider>().updateProfile(name);
    if (!mounted) return;
    setState(() { _savingName = false; _savedName = err == null; });
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
    }
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() { _savedName = false; });
    });
  }

  // ── #3  CAMBIAR CONTRASEÑA ────────────────────────────────
  Future<void> _savePassword() async {
    setState(() { _passError = ''; });
    final newP  = _newPassCtrl.text;
    final confP = _confPassCtrl.text;
    if (newP.isEmpty || confP.isEmpty) {
      setState(() { _passError = 'Completa ambos campos.'; }); return;
    }
    if (newP.length < 6) {
      setState(() { _passError = 'Mínimo 6 caracteres.'; }); return;
    }
    if (newP != confP) {
      setState(() { _passError = 'Las contraseñas no coinciden.'; }); return;
    }
    setState(() { _savingPass = true; });
    final err = await context.read<AuthProvider>().updatePassword(newP);
    if (!mounted) return;
    setState(() { _savingPass = false; });
    if (err != null) {
      setState(() { _passError = err; });
    } else {
      setState(() { _savedPass = true; });
      _newPassCtrl.clear(); _confPassCtrl.clear();
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) setState(() { _savedPass = false; });
      });
    }
  }

  // ── #5  LOGOUT ────────────────────────────────────────────
  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title:   const Text('Cerrar sesión'),
        content: const Text('¿Estás seguro de que quieres cerrar sesión?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.pop(context, true),
            child: const Text('Cerrar sesión',
              style: TextStyle(color: AppColors.error))),
        ],
      ),
    );
    if (confirm == true && mounted) {
      await context.read<AuthProvider>().logout();
      if (mounted) context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Mi Perfil',
          style: TextStyle(fontWeight: FontWeight.bold)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(children: [

          // ── #1  AVATAR ──────────────────────────────────
          Center(
            child: Stack(children: [
              CircleAvatar(
                radius: 48,
                backgroundColor: AppColors.primary,
                backgroundImage: auth.userAvatar != null
                    ? CachedNetworkImageProvider(auth.userAvatar!) : null,
                child: _uploadingAvatar
                  ? const CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
                  : auth.userAvatar == null
                    ? Text(auth.userName[0].toUpperCase(),
                        style: const TextStyle(color: Colors.white,
                          fontSize: 32, fontWeight: FontWeight.bold))
                    : null,
              ),
              Positioned(
                bottom: 0, right: 0,
                child: GestureDetector(
                  onTap: _uploadingAvatar ? null : _pickAvatar,
                  child: Container(
                    width: 30, height: 30,
                    decoration: const BoxDecoration(
                      color: AppColors.textPrimary, shape: BoxShape.circle),
                    child: const Icon(Icons.camera_alt, color: Colors.white, size: 16),
                  ),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 8),
          Text(auth.userName,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold,
              color: AppColors.textPrimary)),
          Text(auth.userEmail ?? '',
            style: const TextStyle(fontSize: 13, color: AppColors.textSecond)),
          const SizedBox(height: 24),

          // ── #2  EDITAR NOMBRE ───────────────────────────
          _Card(
            title: 'Información personal',
            child: Column(children: [
              TextField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nombre completo',
                  prefixIcon: Icon(Icons.person_outline)),
              ),
              const SizedBox(height: 12),
              // Email — solo lectura
              TextField(
                enabled: false,
                controller: TextEditingController(text: auth.userEmail ?? ''),
                decoration: const InputDecoration(
                  labelText: 'Correo electrónico',
                  prefixIcon: Icon(Icons.email_outlined),
                  helperText: 'El correo no se puede cambiar directamente'),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity, height: 44,
                child: ElevatedButton.icon(
                  onPressed: _savingName ? null : _saveName,
                  icon: _savingName
                    ? const SizedBox(width: 16, height: 16,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : Icon(_savedName ? Icons.check : Icons.save_outlined, size: 18),
                  label: Text(_savedName ? 'Guardado' : 'Guardar cambios'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _savedName ? AppColors.success : AppColors.primary),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 16),

          // ── #3  CAMBIAR CONTRASEÑA ───────────────────────
          // Solo visible si NO es usuario OAuth (Google/Facebook)
          if (!auth.isOAuthUser) ...[
            _Card(
              title: 'Cambiar contraseña',
              child: Column(children: [
                TextField(
                  controller: _newPassCtrl,
                  obscureText: !_showNew,
                  decoration: InputDecoration(
                    labelText: 'Nueva contraseña',
                    hintText: 'Mínimo 6 caracteres',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(_showNew ? Icons.visibility_off : Icons.visibility),
                      onPressed: () => setState(() { _showNew = !_showNew; }),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _confPassCtrl,
                  obscureText: !_showConf,
                  decoration: InputDecoration(
                    labelText: 'Confirmar nueva contraseña',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(_showConf ? Icons.visibility_off : Icons.visibility),
                      onPressed: () => setState(() { _showConf = !_showConf; }),
                    ),
                  ),
                ),
                if (_passError.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(8)),
                    child: Text(_passError,
                      style: const TextStyle(color: AppColors.error, fontSize: 12)),
                  ),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity, height: 44,
                  child: ElevatedButton.icon(
                    onPressed: _savingPass ? null : _savePassword,
                    icon: _savingPass
                      ? const SizedBox(width: 16, height: 16,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Icon(_savedPass ? Icons.check : Icons.security, size: 18),
                    label: Text(_savedPass ? 'Actualizada' : 'Actualizar contraseña'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _savedPass ? AppColors.success : AppColors.primary),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 16),
          ],

          // Cuenta OAuth — mensaje informativo
          if (auth.isOAuthUser) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFBFDBFE))),
              child: const Row(children: [
                Icon(Icons.shield_outlined, color: AppColors.primary, size: 20),
                SizedBox(width: 10),
                Expanded(child: Text(
                  'Tu contraseña es administrada por Google. Para cambiarla hazlo desde tu cuenta de Google.',
                  style: TextStyle(fontSize: 13, color: AppColors.primary))),
              ]),
            ),
            const SizedBox(height: 16),
          ],

          // ── #5  LOGOUT ──────────────────────────────────
          SizedBox(
            width: double.infinity, height: 48,
            child: OutlinedButton.icon(
              onPressed: _logout,
              icon: const Icon(Icons.logout, color: AppColors.error, size: 18),
              label: const Text('Cerrar sesión',
                style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w600)),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.error),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            ),
          ),
          const SizedBox(height: 30),
        ]),
      ),
    );
  }
}

// Widget auxiliar Card con título
class _Card extends StatelessWidget {
  final String title;
  final Widget child;
  const _Card({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05),
          blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold,
            color: AppColors.textPrimary)),
        const SizedBox(height: 14),
        child,
      ]),
    );
  }
}