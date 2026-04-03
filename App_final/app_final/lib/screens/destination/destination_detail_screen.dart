// ╔══════════════════════════════════════════════════════════════╗
// ║  DESTINATION DETAIL  —  destination_detail_screen.dart      ║
// ╠══════════════════════════════════════════════════════════════╣
// ║  ÍNDICE                                                      ║
// ║  #1  CARGA DATOS          → línea ~75                       ║
// ║  #2  CARRUSEL + LIGHTBOX  → línea ~165                      ║
// ║  #3  INFO PRINCIPAL       → línea ~240                      ║
// ║  #4  GALERÍA MINIATURAS   → línea ~285                      ║
// ║  #5  RESTAURANTES CERCANOS→ línea ~305                      ║
// ║  #6  UBICACIÓN            → línea ~345                      ║
// ║  #7  RESEÑAS + foto click → línea ~375                      ║
// ║  #8  BOTÓN RESERVAR       → línea ~430                      ║
// ╚══════════════════════════════════════════════════════════════╝

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants.dart';
import '../../core/supabase_client.dart';
import '../../providers/auth_provider.dart';

class DestinationDetailScreen extends StatefulWidget {
  final int destinationId;
  const DestinationDetailScreen({super.key, required this.destinationId});
  @override
  State<DestinationDetailScreen> createState() => _State();
}

class _State extends State<DestinationDetailScreen> {
  Map<String, dynamic>?      _dest;
  List<Map<String, dynamic>> _reviews  = [];
  bool    _loading   = true;
  bool    _isFav     = false;
  bool    _toggling  = false;
  int     _imgIndex  = 0;
  String? _supabaseId;
  List<String> _images = [];
  DateTime? _selDate;
  int _guests  = 1;
  bool _booking = false;

  @override
  void initState() {
    super.initState();
    _images     = kDestAllImages[widget.destinationId] ?? [];
    _supabaseId = kDestUuidMap[widget.destinationId];
    _loadData();
  }

  // ── #1  CARGA DATOS ───────────────────────────────────────
  Future<void> _loadData() async {
    setState(() { _loading = true; });
    if (_supabaseId == null) {
      try {
        final all = await supabase.from('destinations')
            .select('id').order('rating', ascending: false);
        final idx = widget.destinationId - 1;
        if ((all as List).isNotEmpty && idx < all.length) {
          _supabaseId = all[idx]['id'] as String;
          final lid = kUuidToLocalId[_supabaseId!];
          if (lid != null) _images = kDestAllImages[lid] ?? _images;
        }
      } catch (_) {}
      if (_supabaseId == null) { setState(() { _loading = false; }); return; }
    }
    try {
      final dest = await supabase.from('destinations')
          .select('id,name,city,category,price_label,rating,description')
          .eq('id', _supabaseId!).single();
      final revs = await supabase.from('reviews')
          .select('id,rating,comment,created_at,profile:profiles(full_name,avatar_url),review_photos(url,sort_order)')
          .eq('destination_id', _supabaseId!).eq('is_published', true)
          .order('created_at', ascending: false);
      final auth = context.read<AuthProvider>();
      bool isFav = false;
      if (auth.isLoggedIn && auth.userId != null) {
        try {
          final f = await supabase.from('favorites').select('id')
              .eq('user_id', auth.userId!).eq('destination_id', _supabaseId!).maybeSingle();
          isFav = f != null;
        } catch (_) {}
      }
      if (mounted) setState(() {
        _dest = dest; _reviews = List<Map<String,dynamic>>.from(revs);
        _isFav = isFav; _loading = false;
      });
    } catch (e) {
      debugPrint('Error: $e');
      if (mounted) setState(() { _loading = false; });
    }
  }

  // ── #2  LIGHTBOX ──────────────────────────────────────────
  void _openLightbox(int idx) => Navigator.of(context).push(PageRouteBuilder(
    opaque: false, barrierColor: Colors.black,
    pageBuilder: (_, __, ___) => _Lightbox(images: _images, initialIndex: idx),
  ));

  // ── Favorito ──────────────────────────────────────────────
  Future<void> _toggleFav() async {
    final auth = context.read<AuthProvider>();
    if (!auth.isLoggedIn) { context.push('/login'); return; }
    if (_toggling || _supabaseId == null) return;
    setState(() { _toggling = true; });
    try {
      if (_isFav) {
        await supabase.from('favorites').delete()
            .eq('user_id', auth.userId!).eq('destination_id', _supabaseId!);
      } else {
        await supabase.from('favorites').insert(
            {'user_id': auth.userId!, 'destination_id': _supabaseId!});
      }
      setState(() { _isFav = !_isFav; });
    } finally { setState(() { _toggling = false; }); }
  }

  // ── #6  ABRIR MAPS ────────────────────────────────────────
  Future<void> _openMaps() async {
    final coords = kDestCoords[widget.destinationId];
    if (coords == null) return;
    final lat = coords['lat']!; final lng = coords['lng']!;
    final name = Uri.encodeComponent(_dest?['name'] ?? 'Destino');
    final uri  = Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lng&query_place_id=$name');
    if (await canLaunchUrl(uri)) await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  // ── #8  RESERVAR ──────────────────────────────────────────
  Future<void> _makeReservation() async {
    final auth = context.read<AuthProvider>();
    if (!auth.isLoggedIn) { context.push('/login'); return; }
    if (_selDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona una fecha primero'))); return;
    }
    setState(() { _booking = true; });
    try {
      await supabase.from('bookings').insert({
        'user_id': auth.userId!, 'destination_id': _supabaseId!,
        'booking_date': _selDate!.toIso8601String().split('T').first,
        'guests': _guests, 'status': 'confirmed',
      });
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('¡Reserva confirmada! 🎉'),
          backgroundColor: AppColors.success));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally { if (mounted) setState(() { _booking = false; }); }
  }

  void _showBookingSheet() {
    showModalBottomSheet(
      context: context, isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => StatefulBuilder(
        builder: (ctx, set) => Padding(
          padding: EdgeInsets.fromLTRB(24, 20, 24,
            MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(child: Container(width: 40, height: 4,
              decoration: BoxDecoration(color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 20),
            Text('Reservar — ${_dest?['name'] ?? ''}',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            const Text('Fecha del viaje',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () async {
                final d = await showDatePicker(context: ctx,
                  initialDate: DateTime.now().add(const Duration(days: 1)),
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 365)));
                if (d != null) set(() { _selDate = d; });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  border: Border.all(color: _selDate != null ? AppColors.primary : AppColors.border),
                  borderRadius: BorderRadius.circular(12), color: AppColors.background),
                child: Row(children: [
                  Icon(Icons.calendar_today_outlined, size: 18,
                    color: _selDate != null ? AppColors.primary : AppColors.textSecond),
                  const SizedBox(width: 10),
                  Text(_selDate == null ? 'Seleccionar fecha'
                    : '${_selDate!.day}/${_selDate!.month}/${_selDate!.year}',
                    style: TextStyle(fontSize: 14,
                      color: _selDate != null ? AppColors.textPrimary : AppColors.textSecond)),
                ]),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Número de personas',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Row(children: [
              IconButton(
                onPressed: () { if (_guests > 1) set(() { _guests--; }); },
                icon: const Icon(Icons.remove_circle_outline, color: AppColors.primary)),
              Text('$_guests', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              IconButton(
                onPressed: () { if (_guests < 20) set(() { _guests++; }); },
                icon: const Icon(Icons.add_circle_outline, color: AppColors.primary)),
              const Spacer(),
              Text(_dest?['price_label'] ?? '',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold,
                  color: AppColors.primary)),
              const Text(' / persona',
                style: TextStyle(fontSize: 12, color: AppColors.textSecond)),
            ]),
            const SizedBox(height: 20),
            SizedBox(width: double.infinity, height: 50,
              child: ElevatedButton(
                onPressed: _booking ? null : _makeReservation,
                child: _booking
                  ? const SizedBox(width: 20, height: 20,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Confirmar reserva'),
              )),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(
      body: Center(child: CircularProgressIndicator(color: AppColors.primary)));
    if (_dest == null) return Scaffold(appBar: AppBar(),
      body: const Center(child: Text('Destino no encontrado')));

    final localId    = kUuidToLocalId[_supabaseId!] ?? widget.destinationId;
    final restaurants= kDestRestaurants[localId] ?? [];
    final avgRating  = _reviews.isEmpty ? (_dest!['rating'] ?? 0.0).toDouble()
        : _reviews.map((r) => (r['rating'] ?? 0) as num).reduce((a,b) => a+b) / _reviews.length;

    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(slivers: [

        // ── #2  CARRUSEL ─────────────────────────────────
        SliverAppBar(
          expandedHeight: 290,
          pinned: true,
          backgroundColor: Colors.white,
          leading: GestureDetector(
            onTap: () => context.pop(),
            child: Container(margin: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: Colors.black.withOpacity(0.4),
                shape: BoxShape.circle),
              child: const Icon(Icons.arrow_back, color: Colors.white))),
          actions: [
            GestureDetector(
              onTap: _toggleFav,
              child: Container(margin: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: Colors.black.withOpacity(0.4),
                  shape: BoxShape.circle),
                child: Padding(padding: const EdgeInsets.all(8),
                  child: _toggling
                    ? const SizedBox(width: 20, height: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : Icon(_isFav ? Icons.favorite : Icons.favorite_border,
                        color: _isFav ? Colors.red : Colors.white, size: 20)))),
          ],
          flexibleSpace: FlexibleSpaceBar(
            background: _images.isEmpty
              ? Container(color: AppColors.primary.withOpacity(0.1),
                  child: const Center(child: Icon(Icons.travel_explore,
                    color: AppColors.primary, size: 64)))
              : Stack(children: [
                  PageView.builder(
                    itemCount: _images.length,
                    onPageChanged: (i) => setState(() { _imgIndex = i; }),
                    itemBuilder: (_, i) => GestureDetector(
                      onTap: () => _openLightbox(i),
                      child: Image.asset(_images[i], fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: AppColors.primary.withOpacity(0.1))))),
                  // Puntos indicadores
                  Positioned(bottom: 14, left: 0, right: 0,
                    child: Row(mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(_images.length, (i) =>
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: _imgIndex == i ? 18 : 6, height: 6,
                          decoration: BoxDecoration(
                            color: _imgIndex == i ? Colors.white : Colors.white.withOpacity(0.5),
                            borderRadius: BorderRadius.circular(3)))))),
                  // Contador
                  Positioned(top: 58, right: 14,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: Colors.black.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(20)),
                      child: Text('${_imgIndex+1}/${_images.length}',
                        style: const TextStyle(color: Colors.white, fontSize: 11)))),
                ]),
          ),
        ),

        // ── #3  INFO PRINCIPAL ────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(8)),
                child: Text(_dest!['category'] ?? '',
                  style: const TextStyle(color: AppColors.primary,
                    fontSize: 12, fontWeight: FontWeight.w600))),
              const SizedBox(height: 8),
              Text(_dest!['name'] ?? '',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary)),
              const SizedBox(height: 4),
              Row(children: [
                const Icon(Icons.location_on_outlined, size: 14, color: AppColors.textSecond),
                const SizedBox(width: 4),
                Text(_dest!['city'] ?? 'Cartagena',
                  style: const TextStyle(fontSize: 13, color: AppColors.textSecond)),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                RatingBarIndicator(rating: avgRating, itemSize: 17,
                  itemBuilder: (_, __) => const Icon(Icons.star, color: AppColors.star)),
                const SizedBox(width: 6),
                Text(avgRating.toStringAsFixed(1),
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary)),
                Text(' (${_reviews.length} reseñas)',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecond)),
                const Spacer(),
                Text(_dest!['price_label'] ?? '',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold,
                    color: AppColors.primary)),
              ]),
              const SizedBox(height: 14),
              const Divider(),
              const SizedBox(height: 10),
              const Text('Descripción', style: TextStyle(fontSize: 15,
                fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
              const SizedBox(height: 6),
              Text(_dest!['description'] ?? '',
                style: const TextStyle(fontSize: 14, color: AppColors.textSecond, height: 1.6)),
            ]),
          ),
        ),

        // ── #4  GALERÍA MINIATURAS ────────────────────────
        if (_images.length > 1)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Galería', style: TextStyle(fontSize: 15,
                  fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                const SizedBox(height: 10),
                SizedBox(height: 76,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal, itemCount: _images.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) => GestureDetector(
                      onTap: () => _openLightbox(i),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.asset(_images[i], width: 76, height: 76,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(width: 76, height: 76,
                            color: AppColors.primary.withOpacity(0.1)))))),
                ),
              ]),
            ),
          ),

        // ── #5  RESTAURANTES CERCANOS ─────────────────────
        if (restaurants.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Divider(),
                const SizedBox(height: 10),
                const Row(children: [
                  Icon(Icons.restaurant, color: AppColors.primary, size: 18),
                  SizedBox(width: 8),
                  Text('Restaurantes cercanos', style: TextStyle(fontSize: 15,
                    fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                ]),
                const SizedBox(height: 12),
                ...restaurants.map((r) => Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.background, borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border)),
                  child: Row(children: [
                    Container(width: 40, height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.restaurant_menu,
                        color: AppColors.primary, size: 20)),
                    const SizedBox(width: 12),
                    Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Expanded(child: Text(r.name, style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 13,
                          color: AppColors.textPrimary))),
                        Row(children: [
                          const Icon(Icons.star, size: 11, color: AppColors.star),
                          const SizedBox(width: 2),
                          Text(r.rating.toStringAsFixed(1),
                            style: const TextStyle(fontSize: 11,
                              fontWeight: FontWeight.bold)),
                        ]),
                      ]),
                      const SizedBox(height: 2),
                      Row(children: [
                        Text(r.type, style: const TextStyle(fontSize: 11,
                          color: AppColors.textSecond)),
                        const SizedBox(width: 6),
                        Container(padding: const EdgeInsets.symmetric(
                          horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(
                            color: AppColors.success.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(4)),
                          child: Text(r.price, style: const TextStyle(
                            fontSize: 10, color: AppColors.success,
                            fontWeight: FontWeight.w600))),
                      ]),
                      const SizedBox(height: 2),
                      Text(r.description, maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11, color: AppColors.textSecond)),
                    ])),
                  ]),
                )),
              ]),
            ),
          ),

        // ── #6  UBICACIÓN ─────────────────────────────────
        if (kDestCoords[widget.destinationId] != null)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Divider(),
                const SizedBox(height: 10),
                const Row(children: [
                  Icon(Icons.map_outlined, color: AppColors.primary, size: 18),
                  SizedBox(width: 8),
                  Text('Ubicación', style: TextStyle(fontSize: 15,
                    fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                ]),
                const SizedBox(height: 10),
                GestureDetector(
                  onTap: _openMaps,
                  child: Container(
                    height: 120,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                      gradient: LinearGradient(
                        colors: [AppColors.primary.withOpacity(0.05),
                          AppColors.primary.withOpacity(0.1)],
                        begin: Alignment.topLeft, end: Alignment.bottomRight)),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.location_on, color: AppColors.primary, size: 32),
                        const SizedBox(width: 12),
                        Column(mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(_dest!['name'] ?? '',
                            style: const TextStyle(fontWeight: FontWeight.bold,
                              fontSize: 14, color: AppColors.textPrimary)),
                          const SizedBox(height: 4),
                          const Text('Toca para abrir en Google Maps',
                            style: TextStyle(fontSize: 12, color: AppColors.textSecond)),
                          const SizedBox(height: 6),
                          Container(padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 5),
                            decoration: BoxDecoration(color: AppColors.primary,
                              borderRadius: BorderRadius.circular(20)),
                            child: const Text('Ver en Maps',
                              style: TextStyle(color: Colors.white, fontSize: 11,
                                fontWeight: FontWeight.w600))),
                        ]),
                      ]),
                  ),
                ),
              ]),
            ),
          ),

        // ── #7  RESEÑAS ───────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Divider(),
              const SizedBox(height: 10),
              Text('Reseñas (${_reviews.length})', style: const TextStyle(
                fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
              const SizedBox(height: 12),
              if (_reviews.isEmpty)
                Container(padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: AppColors.background,
                    borderRadius: BorderRadius.circular(12)),
                  child: const Center(child: Text('Sé el primero en dejar una reseña',
                    style: TextStyle(color: AppColors.textSecond))))
              else
                ..._reviews.map((r) => _ReviewCard(review: r,
                  onPhotoTap: (photos, idx) => Navigator.of(context).push(
                    PageRouteBuilder(opaque: false, barrierColor: Colors.black,
                      pageBuilder: (_, __, ___) => _NetworkLightbox(
                        urls: photos, initialIndex: idx))))),
            ]),
          ),
        ),
      ]),

      // ── #8  BOTÓN RESERVAR ────────────────────────────────
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        decoration: const BoxDecoration(color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.border))),
        child: SizedBox(height: 52,
          child: ElevatedButton.icon(
            onPressed: _showBookingSheet,
            icon: const Icon(Icons.calendar_today, size: 18),
            label: const Text('Reservar ahora'),
          )),
      ),
    );
  }
}

// ── Lightbox imágenes locales ─────────────────────────────────
class _Lightbox extends StatefulWidget {
  final List<String> images;
  final int          initialIndex;
  const _Lightbox({required this.images, required this.initialIndex});
  @override
  State<_Lightbox> createState() => _LightboxState();
}
class _LightboxState extends State<_Lightbox> {
  late PageController _ctrl;
  late int _cur;
  @override
  void initState() { super.initState(); _cur = widget.initialIndex;
    _ctrl = PageController(initialPage: widget.initialIndex); }
  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    body: Stack(children: [
      PageView.builder(controller: _ctrl, itemCount: widget.images.length,
        onPageChanged: (i) => setState(() { _cur = i; }),
        itemBuilder: (_, i) => InteractiveViewer(
          child: Image.asset(widget.images[i], fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Center(
              child: Icon(Icons.image_not_supported, color: Colors.white54, size: 64))))),
      SafeArea(child: Align(alignment: Alignment.topRight,
        child: Padding(padding: const EdgeInsets.all(12),
          child: GestureDetector(onTap: () => Navigator.pop(context),
            child: Container(width: 36, height: 36,
              decoration: BoxDecoration(color: Colors.black.withOpacity(0.6),
                shape: BoxShape.circle),
              child: const Icon(Icons.close, color: Colors.white, size: 20)))))),
      SafeArea(child: Align(alignment: Alignment.topLeft,
        child: Padding(padding: const EdgeInsets.all(14),
          child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(color: Colors.black.withOpacity(0.6),
              borderRadius: BorderRadius.circular(20)),
            child: Text('${_cur+1}/${widget.images.length}',
              style: const TextStyle(color: Colors.white, fontSize: 13)))))),
      Positioned(bottom: 28, left: 0, right: 0,
        child: Row(mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(widget.images.length, (i) =>
            AnimatedContainer(duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: _cur == i ? 18 : 6, height: 6,
              decoration: BoxDecoration(
                color: _cur == i ? Colors.white : Colors.white38,
                borderRadius: BorderRadius.circular(3)))))),
    ]),
  );
}

// ── Lightbox fotos de reseñas (network) ──────────────────────
class _NetworkLightbox extends StatefulWidget {
  final List<String> urls;
  final int          initialIndex;
  const _NetworkLightbox({required this.urls, required this.initialIndex});
  @override
  State<_NetworkLightbox> createState() => _NetworkLightboxState();
}
class _NetworkLightboxState extends State<_NetworkLightbox> {
  late PageController _ctrl;
  late int _cur;
  @override
  void initState() { super.initState(); _cur = widget.initialIndex;
    _ctrl = PageController(initialPage: widget.initialIndex); }
  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    body: Stack(children: [
      PageView.builder(controller: _ctrl, itemCount: widget.urls.length,
        onPageChanged: (i) => setState(() { _cur = i; }),
        itemBuilder: (_, i) => InteractiveViewer(
          child: CachedNetworkImage(imageUrl: widget.urls[i], fit: BoxFit.contain))),
      SafeArea(child: Align(alignment: Alignment.topRight,
        child: Padding(padding: const EdgeInsets.all(12),
          child: GestureDetector(onTap: () => Navigator.pop(context),
            child: Container(width: 36, height: 36,
              decoration: BoxDecoration(color: Colors.black.withOpacity(0.6),
                shape: BoxShape.circle),
              child: const Icon(Icons.close, color: Colors.white, size: 20)))))),
    ]),
  );
}

// ── Review Card ───────────────────────────────────────────────
class _ReviewCard extends StatelessWidget {
  final Map<String, dynamic> review;
  final void Function(List<String>, int) onPhotoTap;
  const _ReviewCard({required this.review, required this.onPhotoTap});

  @override
  Widget build(BuildContext context) {
    final photos = (review['review_photos'] as List? ?? [])
      ..sort((a, b) => (a['sort_order']??0).compareTo(b['sort_order']??0));
    final photoUrls = photos.map((p) => p['url'] as String).toList();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          CircleAvatar(radius: 17, backgroundColor: AppColors.primary,
            backgroundImage: review['profile']?['avatar_url'] != null
              ? CachedNetworkImageProvider(review['profile']['avatar_url']) : null,
            child: review['profile']?['avatar_url'] == null
              ? Text((review['profile']?['full_name'] ?? 'U')[0].toUpperCase(),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))
              : null),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(review['profile']?['full_name'] ?? 'Usuario',
              style: const TextStyle(fontWeight: FontWeight.bold,
                fontSize: 13, color: AppColors.textPrimary)),
            Text(_fmt(review['created_at']),
              style: const TextStyle(fontSize: 10, color: AppColors.textSecond)),
          ])),
          RatingBarIndicator(rating: (review['rating']??0).toDouble(), itemSize: 13,
            itemBuilder: (_, __) => const Icon(Icons.star, color: AppColors.star)),
        ]),
        const SizedBox(height: 8),
        Text(review['comment'] ?? '',
          style: const TextStyle(fontSize: 13, color: AppColors.textSecond, height: 1.5)),
        if (photoUrls.isNotEmpty) ...[
          const SizedBox(height: 10),
          SizedBox(height: 68,
            child: ListView.separated(scrollDirection: Axis.horizontal,
              itemCount: photoUrls.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (_, i) => GestureDetector(
                onTap: () => onPhotoTap(photoUrls, i),
                child: ClipRRect(borderRadius: BorderRadius.circular(8),
                  child: CachedNetworkImage(imageUrl: photoUrls[i],
                    width: 68, height: 68, fit: BoxFit.cover))))),
        ],
      ]),
    );
  }

  String _fmt(String? iso) {
    if (iso == null) return '';
    final d = DateTime.tryParse(iso); if (d == null) return '';
    return '${d.day}/${d.month}/${d.year}';
  }
}