// ╔══════════════════════════════════════════════════════════════╗
// ║  SEARCH SCREEN  —  lib/screens/search/search_screen.dart    ║
// ╠══════════════════════════════════════════════════════════════╣
// ║  ÍNDICE                                                      ║
// ║                                                              ║
// ║  #1  CARGA DESTINOS       → línea ~55                       ║
// ║      Fetch desde Supabase con imágenes.                     ║
// ║                                                              ║
// ║  #2  FILTROS              → línea ~90                       ║
// ║      Búsqueda por texto, categoría y rating mínimo.         ║
// ║                                                              ║
// ║  #3  BARRA DE BÚSQUEDA    → línea ~130                      ║
// ║      TextField con debounce de 300ms.                       ║
// ║                                                              ║
// ║  #4  CHIPS CATEGORÍA      → línea ~160                      ║
// ║      Scroll horizontal de filtros.                          ║
// ║                                                              ║
// ║  #5  LISTA RESULTADOS     → línea ~190                      ║
// ║      Cards horizontales con imagen, info y rating.          ║
// ╚══════════════════════════════════════════════════════════════╝

import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';

import '../../core/constants.dart';
import '../../core/supabase_client.dart';

// Modelo de destino para búsqueda
class _Dest {
  final String id, name, city, category, priceLabel, description;
  final double rating;
  final String? imageUrl;
  final int localId;
  _Dest({required this.id, required this.name, required this.city,
    required this.category, required this.priceLabel, required this.rating,
    required this.description, this.imageUrl, required this.localId});
}

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {

  final _searchCtrl = TextEditingController();
  List<_Dest> _allDests  = [];
  List<_Dest> _filtered  = [];
  bool        _loading   = true;
  String      _selCat    = 'Todas';
  double      _minRating = 0;
  Timer?      _debounce;

  final _cats    = ['Todas','Historia','Playa','Cultura','Museos','Aventura','Experiencias'];
  final _ratings = [0.0, 4.0, 4.5, 4.8];
  final _ratLabels = ['Todas', '4+', '4.5+', '4.8+'];

  @override
  void initState() {
    super.initState();
    _loadDestinations();
    _searchCtrl.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  // ── #1  CARGA DESTINOS ────────────────────────────────────
  // #1 CARGA DESTINOS
  Future<void> _loadDestinations() async {
    setState(() { _loading = true; });
    try {
      final data = await supabase
          .from('destinations')
          .select('id, name, city, category, price_label, rating, description')
          .order('rating', ascending: false);

      final List<_Dest> dests = [];
      for (final d in (data as List)) {
        final uuid    = d['id'] as String;
        final localId = kUuidToLocalId[uuid] ?? 0;
        dests.add(_Dest(
          id: uuid, name: d['name'] ?? '', city: d['city'] ?? 'Cartagena',
          category: d['category'] ?? '', priceLabel: d['price_label'] ?? '',
          rating: (d['rating'] ?? 0.0).toDouble(),
          description: d['description'] ?? '',
          imageUrl: kDestMainImage[localId],  // imagen local
          localId: localId,
        ));
      }
      setState(() { _allDests = dests; _filtered = dests; _loading = false; });
    } catch (e) {
      debugPrint('Error cargando destinos: $e');
      setState(() { _loading = false; });
    }
  }

  // ── #2  FILTROS ───────────────────────────────────────────
  // Aplica búsqueda por texto + categoría + rating mínimo
  void _applyFilters() {
    final q = _searchCtrl.text.toLowerCase().trim();
    setState(() {
      _filtered = _allDests.where((d) {
        final matchText = q.isEmpty ||
            d.name.toLowerCase().contains(q) ||
            d.city.toLowerCase().contains(q) ||
            d.description.toLowerCase().contains(q);
        final matchCat  = _selCat == 'Todas' || d.category == _selCat;
        final matchRat  = d.rating >= _minRating;
        return matchText && matchCat && matchRat;
      }).toList();
    });
  }

  // ── #3  DEBOUNCE 300ms en búsqueda ────────────────────────
  void _onSearchChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _applyFilters);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(children: [

          // Header + barra búsqueda
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Buscar Destinos',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary)),
              const SizedBox(height: 12),

              // ── #3  BARRA DE BÚSQUEDA ──────────────────
              TextField(
                controller: _searchCtrl,
                decoration: InputDecoration(
                  hintText:    'Buscar por nombre, ciudad...',
                  prefixIcon:  const Icon(Icons.search, color: AppColors.textSecond),
                  suffixIcon:  _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () { _searchCtrl.clear(); _applyFilters(); })
                    : null,
                  filled:      true,
                  fillColor:   AppColors.background,
                  border:      OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:   BorderSide.none),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
              ),
            ]),
          ),

          // ── #4  CHIPS CATEGORÍA ───────────────────────
          Container(
            color: Colors.white,
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(
                height: 34,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: _cats.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final cat = _cats[i];
                    final sel = cat == _selCat;
                    return GestureDetector(
                      onTap: () { setState(() { _selCat = cat; }); _applyFilters(); },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color:        sel ? AppColors.primary : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                          border:       Border.all(
                            color: sel ? AppColors.primary : AppColors.border)),
                        child: Text(cat,
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                            color: sel ? Colors.white : AppColors.textSecond)),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
              // Filtro por rating
              SizedBox(
                height: 30,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: _ratings.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final sel = _minRating == _ratings[i];
                    return GestureDetector(
                      onTap: () { setState(() { _minRating = _ratings[i]; }); _applyFilters(); },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color:        sel ? AppColors.star : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                          border:       Border.all(
                            color: sel ? AppColors.star : AppColors.border)),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.star, size: 11,
                            color: sel ? Colors.white : AppColors.textSecond),
                          const SizedBox(width: 3),
                          Text(_ratLabels[i],
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600,
                              color: sel ? Colors.white : AppColors.textSecond)),
                        ]),
                      ),
                    );
                  },
                ),
              ),
            ]),
          ),

          // Contador resultados
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
            child: Row(children: [
              Text('${_filtered.length} destino${_filtered.length != 1 ? "s" : ""} encontrado${_filtered.length != 1 ? "s" : ""}',
                style: const TextStyle(fontSize: 13, color: AppColors.textSecond,
                  fontWeight: FontWeight.w500)),
            ]),
          ),

          // ── #5  LISTA RESULTADOS ──────────────────────
          Expanded(
            child: _loading
              ? ListView.separated(
                  padding: const EdgeInsets.all(20),
                  itemCount: 5,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, __) => Shimmer.fromColors(
                    baseColor: Colors.grey.shade200,
                    highlightColor: Colors.grey.shade100,
                    child: Container(height: 100,
                      decoration: BoxDecoration(color: Colors.white,
                        borderRadius: BorderRadius.circular(16))),
                  ),
                )
              : _filtered.isEmpty
                ? Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.search_off, size: 52, color: Colors.grey.shade300),
                      const SizedBox(height: 12),
                      const Text('No se encontraron destinos',
                        style: TextStyle(color: AppColors.textSecond, fontSize: 15)),
                      const SizedBox(height: 6),
                      const Text('Intenta con otros filtros',
                        style: TextStyle(color: AppColors.textSecond, fontSize: 13)),
                    ]),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    itemCount: _filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (_, i) => _SearchCard(dest: _filtered[i]),
                  ),
          ),
        ]),
      ),
    );
  }
}

// ── Card horizontal de resultado ──────────────────────────────
class _SearchCard extends StatelessWidget {
  final _Dest dest;
  const _SearchCard({required this.dest});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/destination/${dest.localId}'),
      child: Container(
        height: 110,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06),
            blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Row(children: [
          // Imagen
          ClipRRect(
            borderRadius: const BorderRadius.horizontal(left: Radius.circular(16)),
            child: SizedBox(
              width: 110, height: double.infinity,
              child: dest.imageUrl != null
                ? Image.asset(dest.imageUrl!, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: AppColors.primary.withOpacity(0.08),
                      child: const Icon(Icons.travel_explore,
                        color: AppColors.primary, size: 32)))
                : Container(color: AppColors.primary.withOpacity(0.08),
                    child: const Icon(Icons.travel_explore,
                      color: AppColors.primary, size: 32)),
            ),
          ),
          // Info
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment:  MainAxisAlignment.center,
                children: [
                  // Badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(6)),
                    child: Text(dest.category,
                      style: const TextStyle(color: AppColors.primary,
                        fontSize: 9, fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(height: 4),
                  Text(dest.name,
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold,
                      fontSize: 14, color: AppColors.textPrimary)),
                  const SizedBox(height: 3),
                  Row(children: [
                    const Icon(Icons.location_on_outlined, size: 11, color: AppColors.textSecond),
                    const SizedBox(width: 2),
                    Text(dest.city,
                      style: const TextStyle(fontSize: 11, color: AppColors.textSecond)),
                  ]),
                  const SizedBox(height: 6),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Row(children: [
                      const Icon(Icons.star, size: 13, color: AppColors.star),
                      const SizedBox(width: 2),
                      Text(dest.rating.toStringAsFixed(1),
                        style: const TextStyle(fontSize: 12,
                          fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                    ]),
                    Text(dest.priceLabel,
                      style: const TextStyle(fontSize: 12,
                        fontWeight: FontWeight.bold, color: AppColors.primary)),
                  ]),
                ],
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.only(right: 12),
            child: Icon(Icons.arrow_forward_ios, size: 14, color: AppColors.textSecond),
          ),
        ]),
      ),
    );
  }
}