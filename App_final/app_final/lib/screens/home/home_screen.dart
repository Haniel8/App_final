// ╔══════════════════════════════════════════════════════════════╗
// ║  HOME SCREEN  —  lib/screens/home/home_screen.dart          ║
// ╠══════════════════════════════════════════════════════════════╣
// ║  ÍNDICE                                                      ║
// ║  #1  CARGA DESTINOS       → línea ~80                       ║
// ║  #2  HEADER + campana IA  → línea ~155                      ║
// ║  #3  BANNER HERO          → línea ~185                      ║
// ║  #4  CATEGORÍAS           → línea ~220                      ║
// ║  #5  GRID DESTINOS        → línea ~260                      ║
// ║  #6  DEST CARD (sin overflow) → línea ~55                   ║
// ╚══════════════════════════════════════════════════════════════╝

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';

import '../../core/constants.dart';
import '../../core/supabase_client.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/ai_notifications.dart';

class _Dest {
  final String id, name, city, category, priceLabel;
  final double rating;
  final String? imageAsset;
  final int    localId;
  _Dest({required this.id, required this.name, required this.city,
    required this.category, required this.priceLabel, required this.rating,
    this.imageAsset, required this.localId});
}

// ── #6  DEST CARD ─────────────────────────────────────────────
// childAspectRatio 0.72 en el grid — imagen fija 120px
// para evitar el overflow rojo/negro
class _DestCard extends StatelessWidget {
  final _Dest dest;
  const _DestCard({required this.dest});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/destination/${dest.localId}'),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.07),
            blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,   // ← evita overflow
          children: [
            // Imagen con altura fija
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              child: SizedBox(
                height: 120,
                width: double.infinity,
                child: dest.imageAsset != null
                  ? Image.asset(dest.imageAsset!, fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _fallback())
                  : _fallback(),
              ),
            ),
            // Info con padding ajustado
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Badge categoría
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(6)),
                    child: Text(dest.category,
                      style: const TextStyle(color: AppColors.primary,
                        fontSize: 10, fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(height: 5),
                  Text(dest.name,
                    maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold,
                      fontSize: 13, color: AppColors.textPrimary)),
                  const SizedBox(height: 3),
                  Row(children: [
                    const Icon(Icons.location_on_outlined,
                      size: 11, color: AppColors.textSecond),
                    const SizedBox(width: 2),
                    Expanded(child: Text(dest.city,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, color: AppColors.textSecond))),
                  ]),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(children: [
                        const Icon(Icons.star, size: 12, color: AppColors.star),
                        const SizedBox(width: 2),
                        Text(dest.rating.toStringAsFixed(1),
                          style: const TextStyle(fontSize: 11,
                            fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                      ]),
                      Flexible(child: Text(dest.priceLabel,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11,
                          fontWeight: FontWeight.bold, color: AppColors.primary))),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fallback() => Container(
    color: AppColors.primary.withOpacity(0.08),
    child: const Center(child: Icon(Icons.travel_explore,
      color: AppColors.primary, size: 36)));
}

// ─────────────────────────────────────────────────────────────
// HOME SCREEN
// ─────────────────────────────────────────────────────────────
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<_Dest> _allDests = [];
  List<_Dest> _filtered = [];
  bool        _loading  = true;
  String      _selCat   = 'Todos';

  final _cats = ['Todos','Historia','Playa','Cultura',
                 'Museos','Aventura','Experiencias'];

  @override
  void initState() { super.initState(); _loadDestinations(); }

  // ── #1  CARGA DESTINOS ────────────────────────────────────
  Future<void> _loadDestinations() async {
    setState(() { _loading = true; });
    try {
      final data = await supabase
          .from('destinations')
          .select('id, name, city, category, price_label, rating')
          .order('rating', ascending: false);

      final List<_Dest> dests = [];
      int idx = 1;
      for (final d in (data as List)) {
        final uuid    = d['id'] as String;
        final localId = kUuidToLocalId[uuid] ?? idx;
        dests.add(_Dest(
          id: uuid, name: d['name'] ?? '',
          city: d['city'] ?? 'Cartagena',
          category: d['category'] ?? '',
          priceLabel: d['price_label'] ?? '',
          rating: (d['rating'] ?? 0.0).toDouble(),
          imageAsset: kDestMainImage[localId],
          localId: localId,
        ));
        idx++;
      }
      if (mounted) setState(() {
        _allDests = dests; _filtered = dests; _loading = false;
      });
    } catch (e) {
      debugPrint('Error: $e');
      if (mounted) setState(() { _loading = false; });
    }
  }

  void _filterCat(String cat) => setState(() {
    _selCat   = cat;
    _filtered = cat == 'Todos'
        ? _allDests
        : _allDests.where((d) => d.category == cat).toList();
  });

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        onRefresh: _loadDestinations,
        color: AppColors.primary,
        child: CustomScrollView(slivers: [

          // ── #2  HEADER ────────────────────────────────
          SliverToBoxAdapter(
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(20, 52, 20, 16),
              child: Row(children: [
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Hola, ${auth.userName.split(' ').first} 👋',
                      style: const TextStyle(fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary)),
                    const SizedBox(height: 2),
                    const Text('¿A dónde vamos hoy?',
                      style: TextStyle(fontSize: 14, color: AppColors.textSecond)),
                  ],
                )),
                // Campana IA
                const AiNotificationBell(),
                const SizedBox(width: 12),
                // Avatar → perfil
                GestureDetector(
                  onTap: () => context.push('/profile'),
                  child: CircleAvatar(
                    radius: 22,
                    backgroundColor: AppColors.primary,
                    backgroundImage: auth.userAvatar != null
                        ? CachedNetworkImageProvider(auth.userAvatar!) : null,
                    child: auth.userAvatar == null
                        ? Text(auth.userName[0].toUpperCase(),
                            style: const TextStyle(color: Colors.white,
                              fontWeight: FontWeight.bold))
                        : null,
                  ),
                ),
              ]),
            ),
          ),

          // ── #3  BANNER HERO ───────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: GestureDetector(
                onTap: () => context.go('/search'),
                child: Container(
                  height: 155,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF1D4ED8), Color(0xFF3B82F6)],
                      begin: Alignment.topLeft, end: Alignment.bottomRight),
                  ),
                  child: Stack(children: [
                    Positioned(top: -20, right: -20,
                      child: Container(width: 100, height: 100,
                        decoration: BoxDecoration(shape: BoxShape.circle,
                          color: Colors.white.withOpacity(0.07)))),
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment:  MainAxisAlignment.center,
                        children: [
                          const Text('Explora Cartagena',
                            style: TextStyle(color: Colors.white,
                              fontSize: 20, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          Text(
                            '${_allDests.length} destinos increíbles te esperan',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.85), fontSize: 13)),
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 7),
                            decoration: BoxDecoration(color: Colors.white,
                              borderRadius: BorderRadius.circular(20)),
                            child: const Row(mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.search, size: 14, color: AppColors.primary),
                                SizedBox(width: 5),
                                Text('Buscar destinos',
                                  style: TextStyle(color: AppColors.primary,
                                    fontWeight: FontWeight.w600, fontSize: 12)),
                              ]),
                          ),
                        ],
                      ),
                    ),
                  ]),
                ),
              ),
            ),
          ),

          // ── #4  CATEGORÍAS ────────────────────────────
          SliverToBoxAdapter(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start,
              children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 22, 20, 10),
                child: Text('Categorías',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary)),
              ),
              SizedBox(
                height: 36,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: _cats.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final cat = _cats[i];
                    final sel = cat == _selCat;
                    return GestureDetector(
                      onTap: () => _filterCat(cat),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: sel ? AppColors.primary : Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: sel ? AppColors.primary : AppColors.border)),
                        child: Text(cat, style: TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w600,
                          color: sel ? Colors.white : AppColors.textSecond)),
                      ),
                    );
                  },
                ),
              ),
            ]),
          ),

          // Título grid
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(_selCat == 'Todos' ? 'Todos los destinos' : _selCat,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary)),
                  Text('${_filtered.length} destinos',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecond)),
                ],
              ),
            ),
          ),

          // ── #5  GRID DESTINOS ─────────────────────────
          if (_loading)
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverGrid(
                delegate: SliverChildBuilderDelegate(
                  (_, __) => Shimmer.fromColors(
                    baseColor: Colors.grey.shade200,
                    highlightColor: Colors.grey.shade100,
                    child: Container(decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16)))),
                  childCount: 6),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount:   2,
                  mainAxisSpacing:  14,
                  crossAxisSpacing: 14,
                  // Ratio calculado para imagen 120 + info ~90 = 210
                  // ancho aprox 170 → 210/170 = 1.23 → invertido 0.81
                  childAspectRatio: 0.81,
                ),
              ),
            )
          else if (_filtered.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 48),
                child: Column(children: [
                  Icon(Icons.search_off, size: 48, color: Colors.grey.shade300),
                  const SizedBox(height: 12),
                  const Text('No hay destinos disponibles',
                    style: TextStyle(color: AppColors.textSecond)),
                  TextButton(
                    onPressed: _loadDestinations,
                    child: const Text('Reintentar')),
                ]),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
              sliver: SliverGrid(
                delegate: SliverChildBuilderDelegate(
                  (_, i) => _DestCard(dest: _filtered[i]),
                  childCount: _filtered.length),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount:   2,
                  mainAxisSpacing:  14,
                  crossAxisSpacing: 14,
                  childAspectRatio: 0.81,
                ),
              ),
            ),
        ]),
      ),
    );
  }
}