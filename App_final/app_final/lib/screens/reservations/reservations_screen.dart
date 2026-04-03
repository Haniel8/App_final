// ╔══════════════════════════════════════════════════════════════╗
// ║  RESERVATIONS SCREEN  —  reservations_screen.dart           ║
// ╠══════════════════════════════════════════════════════════════╣
// ║  ÍNDICE                                                      ║
// ║  #1  CARGA RESERVAS       → línea ~50                       ║
// ║  #2  FILTRO ESTADO        → línea ~90                       ║
// ║  #3  RESERVATION CARD     → línea ~115                      ║
// ║  #4  CANCELAR             → línea ~160                      ║
// ╚══════════════════════════════════════════════════════════════╝

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/supabase_client.dart';
import '../../providers/auth_provider.dart';

class _Booking {
  final String id, destName, status, bookingDate;
  final String? destId, imageAsset, priceLabel;
  final int guests, localId;
  _Booking({required this.id, required this.destName, required this.status,
    required this.bookingDate, required this.guests, required this.localId,
    this.destId, this.imageAsset, this.priceLabel});
}

class ReservationsScreen extends StatefulWidget {
  const ReservationsScreen({super.key});
  @override
  State<ReservationsScreen> createState() => _ReservationsScreenState();
}

class _ReservationsScreenState extends State<ReservationsScreen> {
  List<_Booking> _all      = [];
  List<_Booking> _filtered = [];
  bool           _loading  = true;
  String         _selStatus = 'Todas';

  final _statuses = ['Todas','Confirmada','Pendiente','Cancelada'];

  @override
  void initState() { super.initState(); _loadBookings(); }

  // ── #1  CARGA ─────────────────────────────────────────────
  Future<void> _loadBookings() async {
    final auth = context.read<AuthProvider>();
    if (!auth.isLoggedIn || auth.userId == null) {
      setState(() { _loading = false; });
      return;
    }
    setState(() { _loading = true; });
    try {
      final data = await supabase
          .from('bookings')
          .select('id, destination_id, booking_date, guests, status, destination:destinations(name, price_label)')
          .eq('user_id', auth.userId!)
          .order('created_at', ascending: false);

      final list = (data as List).map((b) {
        final uuid    = b['destination_id'] as String? ?? '';
        final localId = kUuidToLocalId[uuid] ?? 0;
        final dest    = b['destination'] as Map<String, dynamic>? ?? {};
        final raw     = b['status'] as String? ?? 'pending';
        final status  = raw == 'confirmed' ? 'Confirmada'
            : raw == 'cancelled' ? 'Cancelada' : 'Pendiente';
        return _Booking(
          id:          b['id'] as String? ?? '',
          destId:      uuid,
          destName:    dest['name'] as String? ?? 'Destino',
          status:      status,
          bookingDate: b['booking_date'] as String? ?? '',
          guests:      b['guests'] as int? ?? 1,
          localId:     localId,
          imageAsset:  kDestMainImage[localId],
          priceLabel:  dest['price_label'] as String?,
        );
      }).toList();

      if (mounted) setState(() { _all = list; _filtered = list; _loading = false; });
    } catch (e) {
      debugPrint('Error reservas: $e');
      if (mounted) setState(() { _loading = false; });
    }
  }

  // ── #2  FILTRO ────────────────────────────────────────────
  void _filter(String s) => setState(() {
    _selStatus = s;
    _filtered  = s == 'Todas' ? _all
        : _all.where((b) => b.status == s).toList();
  });

  // ── #4  CANCELAR ──────────────────────────────────────────
  Future<void> _cancel(String id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title:   const Text('Cancelar reserva'),
        content: const Text('¿Estás seguro de que quieres cancelar esta reserva?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false),
            child: const Text('No, mantener')),
          TextButton(onPressed: () => Navigator.pop(context, true),
            child: const Text('Sí, cancelar',
              style: TextStyle(color: AppColors.error))),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await supabase.from('bookings')
          .update({'status': 'cancelled'}).eq('id', id);
      _loadBookings();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reserva cancelada')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadBookings,
          color: AppColors.primary,
          child: CustomScrollView(slivers: [

            // Header
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: Row(children: [
                  const Text('Mis Reservas',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary)),
                  const Spacer(),
                  if (_all.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20)),
                      child: Text('${_all.length} total',
                        style: const TextStyle(fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary))),
                ]),
              ),
            ),

            // ── #2  CHIPS ─────────────────────────────────
            SliverToBoxAdapter(
              child: SizedBox(
                height: 38,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: _statuses.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final s   = _statuses[i];
                    final sel = s == _selStatus;
                    final color = s == 'Confirmada' ? AppColors.success
                        : s == 'Cancelada'  ? AppColors.error
                        : s == 'Pendiente'  ? AppColors.warning
                        : AppColors.primary;
                    return GestureDetector(
                      onTap: () => _filter(s),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: sel ? color : Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: sel ? color : AppColors.border)),
                        child: Text(s, style: TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w600,
                          color: sel ? Colors.white : AppColors.textSecond)),
                      ),
                    );
                  },
                ),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 12)),

            // Loading
            if (_loading)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 60),
                  child: Center(child: CircularProgressIndicator(
                    color: AppColors.primary))))

            // Sin reservas
            else if (_filtered.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 60, horizontal: 40),
                  child: Column(children: [
                    Icon(Icons.calendar_today_outlined,
                      size: 56, color: Colors.grey.shade300),
                    const SizedBox(height: 16),
                    const Text('No tienes reservas aún',
                      style: TextStyle(fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary)),
                    const SizedBox(height: 8),
                    const Text('Explora destinos y haz tu primera reserva',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textSecond, fontSize: 13)),
                    const SizedBox(height: 20),
                    SizedBox(width: 180,
                      child: ElevatedButton(
                        onPressed: () => context.go('/search'),
                        child: const Text('Explorar destinos'))),
                  ]),
                ),
              )

            // ── #3  LISTA ─────────────────────────────────
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (_, i) => _BookingCard(
                      booking: _filtered[i],
                      onCancel: () => _cancel(_filtered[i].id),
                      onTap:    () => context.push(
                          '/destination/${_filtered[i].localId}'),
                    ),
                    childCount: _filtered.length,
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

// ── #3  BOOKING CARD ─────────────────────────────────────────
class _BookingCard extends StatelessWidget {
  final _Booking booking;
  final VoidCallback onCancel;
  final VoidCallback onTap;
  const _BookingCard({required this.booking,
    required this.onCancel, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final statusColor = booking.status == 'Confirmada' ? AppColors.success
        : booking.status == 'Cancelada' ? AppColors.error : AppColors.warning;
    final statusBg = booking.status == 'Confirmada'
        ? const Color(0xFFF0FDF4)
        : booking.status == 'Cancelada'
            ? const Color(0xFFFEF2F2)
            : const Color(0xFFFFFBEB);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06),
            blurRadius: 6, offset: const Offset(0, 2))]),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,      // ← sin overflow
          children: [
            // Imagen fija
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16)),
              child: Stack(children: [
                SizedBox(
                  height: 130, width: double.infinity,
                  child: booking.imageAsset != null
                    ? Image.asset(booking.imageAsset!, fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _imgFallback())
                    : _imgFallback(),
                ),
                // Badge estado
                Positioned(top: 10, right: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusBg,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: statusColor.withOpacity(0.4))),
                    child: Text(booking.status, style: TextStyle(
                      fontSize: 11, fontWeight: FontWeight.bold,
                      color: statusColor)))),
              ]),
            ),
            // Info
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(booking.destName, style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 15,
                    color: AppColors.textPrimary)),
                  const SizedBox(height: 8),
                  Wrap(spacing: 12, runSpacing: 4, children: [
                    _chip(Icons.calendar_today_outlined,
                      booking.bookingDate.isEmpty
                          ? 'Sin fecha' : booking.bookingDate),
                    _chip(Icons.people_outline,
                      '${booking.guests} persona${booking.guests != 1 ? "s" : ""}'),
                    if (booking.priceLabel != null)
                      _chip(Icons.attach_money,
                        booking.priceLabel!, color: AppColors.primary),
                  ]),
                  if (booking.status != 'Cancelada') ...[
                    const SizedBox(height: 10),
                    const Divider(height: 1),
                    const SizedBox(height: 10),
                    GestureDetector(
                      onTap: onCancel,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.cancel_outlined,
                            size: 14, color: Colors.grey.shade400),
                          const SizedBox(width: 5),
                          Text('Cancelar reserva',
                            style: TextStyle(fontSize: 12,
                              color: Colors.grey.shade400,
                              fontWeight: FontWeight.w500)),
                        ]),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _imgFallback() => Container(
    color: AppColors.primary.withOpacity(0.08),
    child: const Center(child: Icon(Icons.travel_explore,
      color: AppColors.primary, size: 40)));

  Widget _chip(IconData icon, String text, {Color color = AppColors.textSecond}) =>
    Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 12, color: color),
      const SizedBox(width: 3),
      Text(text, style: TextStyle(fontSize: 11, color: color,
        fontWeight: FontWeight.w500)),
    ]);
}