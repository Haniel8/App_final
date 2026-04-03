// ╔══════════════════════════════════════════════════════════════╗
// ║  FAVORITES SCREEN  —  lib/screens/favorites/               ║
// ║                        favorites_screen.dart               ║
// ╠══════════════════════════════════════════════════════════════╣
// ║  ÍNDICE                                                      ║
// ║                                                              ║
// ║  #1  CARGA FAVORITOS      → línea ~45                       ║
// ║      Fetch desde Supabase tabla favorites del usuario.      ║
// ║      Usa imágenes locales por UUID.                         ║
// ║                                                              ║
// ║  #2  QUITAR FAVORITO      → línea ~85                       ║
// ║      Elimina de Supabase con animación de salida.           ║
// ║                                                              ║
// ║  #3  GRID DE CARDS        → línea ~105                      ║
// ║      2 columnas con imagen local, nombre y precio.          ║
// ║      Toca la card → detalle del destino.                    ║
// ╚══════════════════════════════════════════════════════════════╝

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/supabase_client.dart';
import '../../providers/auth_provider.dart';

class _FavDest {
  final String uuid, name, city, category, priceLabel;
  final double rating;
  final int    localId;
  final String? imageAsset;
  _FavDest({required this.uuid, required this.name, required this.city,
    required this.category, required this.priceLabel, required this.rating,
    required this.localId, this.imageAsset});
}

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  List<_FavDest> _favs    = [];
  bool           _loading = true;

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  // ── #1  CARGA FAVORITOS ───────────────────────────────────
  Future<void> _loadFavorites() async {
    final auth = context.read<AuthProvider>();
    if (!auth.isLoggedIn || auth.userId == null) {
      setState(() { _loading = false; }); return;
    }
    setState(() { _loading = true; });
    try {
      final data = await supabase
          .from('favorites')
          .select('destination_id, destination:destinations(id, name, city, category, price_label, rating)')
          .eq('user_id', auth.userId!)
          .order('created_at', ascending: false);

      final favs = (data as List).map((f) {
        final d       = f['destination'] as Map<String, dynamic>? ?? {};
        final uuid    = d['id'] as String? ?? '';
        final localId = kUuidToLocalId[uuid] ?? 0;
        return _FavDest(
          uuid:       uuid,
          name:       d['name']        ?? '',
          city:       d['city']        ?? 'Cartagena',
          category:   d['category']    ?? '',
          priceLabel: d['price_label'] ?? '',
          rating:     (d['rating']     ?? 0.0).toDouble(),
          localId:    localId,
          imageAsset: kDestMainImage[localId],
        );
      }).toList();

      setState(() { _favs = favs; _loading = false; });
    } catch (e) {
      debugPrint('Error cargando favoritos: $e');
      setState(() { _loading = false; });
    }
  }

  // ── #2  QUITAR FAVORITO ───────────────────────────────────
  Future<void> _removeFav(String uuid) async {
    final auth = context.read<AuthProvider>();
    if (auth.userId == null) return;
    setState(() { _favs.removeWhere((f) => f.uuid == uuid); });
    try {
      await supabase.from('favorites').delete()
          .eq('user_id', auth.userId!)
          .eq('destination_id', uuid);
    } catch (e) {
      _loadFavorites(); // Recargar si falla
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadFavorites,
          color:     AppColors.primary,
          child: CustomScrollView(slivers: [

            // Header
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: Row(children: [
                  const Icon(Icons.favorite, color: Colors.red, size: 24),
                  const SizedBox(width: 10),
                  const Text('Mis Favoritos',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary)),
                  const Spacer(),
                  if (_favs.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20)),
                      child: Text('${_favs.length} guardados',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                          color: Colors.red)),
                    ),
                ]),
              ),
            ),

            // Loading
            if (_loading)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 80),
                  child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
                ),
              )

            // Empty state
            else if (_favs.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 40),
                  child: Column(children: [
                    Icon(Icons.favorite_border, size: 64, color: Colors.grey.shade300),
                    const SizedBox(height: 16),
                    const Text('Aún no tienes favoritos',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary)),
                    const SizedBox(height: 8),
                    const Text('Explora destinos y guarda los que más te gusten',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.textSecond, fontSize: 13)),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: 180,
                      child: ElevatedButton(
                        onPressed: () => context.go('/search'),
                        child: const Text('Explorar destinos')),
                    ),
                  ]),
                ),
              )

            // ── #3  GRID ─────────────────────────────────
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                sliver: SliverGrid(
                  delegate: SliverChildBuilderDelegate(
                    (_, i) {
                      final fav = _favs[i];
                      return GestureDetector(
                        onTap: () => context.push('/destination/${fav.localId}'),
                        child: Container(
                          decoration: BoxDecoration(
                            color:        Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [BoxShadow(
                              color:      Colors.black.withOpacity(0.07),
                              blurRadius: 8, offset: const Offset(0, 2))],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Imagen
                              ClipRRect(
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(16)),
                                child: Stack(children: [
                                  SizedBox(
                                    height: 130, width: double.infinity,
                                    child: fav.imageAsset != null
                                      ? Image.asset(fav.imageAsset!, fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) => _imgFallback())
                                      : _imgFallback(),
                                  ),
                                  // Botón quitar favorito
                                  Positioned(top: 8, right: 8,
                                    child: GestureDetector(
                                      onTap: () => _removeFav(fav.uuid),
                                      child: Container(
                                        width: 30, height: 30,
                                        decoration: BoxDecoration(
                                          color: Colors.black.withOpacity(0.4),
                                          shape: BoxShape.circle),
                                        child: const Icon(Icons.favorite,
                                          color: Colors.red, size: 16)),
                                    ),
                                  ),
                                ]),
                              ),
                              // Info
                              Padding(
                                padding: const EdgeInsets.all(10),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(fav.name,
                                      maxLines: 2, overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontWeight: FontWeight.bold,
                                        fontSize: 13, color: AppColors.textPrimary)),
                                    const SizedBox(height: 3),
                                    Row(children: [
                                      const Icon(Icons.location_on_outlined,
                                        size: 11, color: AppColors.textSecond),
                                      const SizedBox(width: 2),
                                      Expanded(child: Text(fav.city,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 11,
                                          color: AppColors.textSecond))),
                                    ]),
                                    const SizedBox(height: 5),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Row(children: [
                                          const Icon(Icons.star, size: 12, color: AppColors.star),
                                          const SizedBox(width: 2),
                                          Text(fav.rating.toStringAsFixed(1),
                                            style: const TextStyle(fontSize: 11,
                                              fontWeight: FontWeight.bold)),
                                        ]),
                                        Text(fav.priceLabel,
                                          style: const TextStyle(fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.primary)),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                    childCount: _favs.length,
                  ),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount:   2,
                    mainAxisSpacing:  14,
                    crossAxisSpacing: 14,
                    childAspectRatio: 0.70,
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }

  Widget _imgFallback() => Container(
    color: AppColors.primary.withOpacity(0.08),
    child: const Center(child: Icon(Icons.travel_explore,
      color: AppColors.primary, size: 36)));
}