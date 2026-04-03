// ╔══════════════════════════════════════════════════════════════╗
// ║  AI NOTIFICATIONS  —  lib/widgets/ai_notifications.dart     ║
// ╠══════════════════════════════════════════════════════════════╣
// ║  Campana en el header del Home con recomendaciones IA.      ║
// ║                                                              ║
// ║  #1  CARGA RECS    → Gemini genera 3 recomendaciones        ║
// ║      Se cachean en SharedPreferences por día.               ║
// ║  #2  PANEL         → BottomSheet con las 3 cards.           ║
// ║  #3  CARD CLICK    → Navega al destino y marca como visto.  ║
// ╚══════════════════════════════════════════════════════════════╝

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants.dart';
import '../providers/auth_provider.dart';

class _Rec {
  final int    destinationId;
  final String phrase;
  _Rec({required this.destinationId, required this.phrase});
  factory _Rec.fromJson(Map j) => _Rec(
    destinationId: j['destinationId'] as int,
    phrase:        j['phrase'] as String);
  Map toJson() => {'destinationId': destinationId, 'phrase': phrase};
}

class AiNotificationBell extends StatefulWidget {
  const AiNotificationBell({super.key});
  @override
  State<AiNotificationBell> createState() => _AiNotificationBellState();
}

class _AiNotificationBellState extends State<AiNotificationBell> {
  List<_Rec> _recs    = [];
  Set<int>   _seen    = {};  // destinationIds ya vistos hoy
  bool       _loading = false;

  String get _today => DateTime.now().toIso8601String().substring(0, 10);
  String _recsKey(String uid) => 'nt_recs_${uid}_$_today';
  String _seenKey(String uid) => 'nt_seen_${uid}_$_today';

  int get _pendingCount => _recs.where((r) => !_seen.contains(r.destinationId)).length;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadFromCache());
  }

  // ── #1  CACHÉ ─────────────────────────────────────────────
  Future<void> _loadFromCache() async {
    final auth = context.read<AuthProvider>();
    if (!auth.isLoggedIn || auth.userId == null) return;
    final prefs = await SharedPreferences.getInstance();
    final uid   = auth.userId!;

    // Cargar recs del día
    final recsJson = prefs.getString(_recsKey(uid));
    if (recsJson != null) {
      try {
        final list = jsonDecode(recsJson) as List;
        if (mounted) setState(() { _recs = list.map((j) => _Rec.fromJson(j)).toList(); });
      } catch (_) {}
    }
    // Cargar vistas del día
    final seenJson = prefs.getString(_seenKey(uid));
    if (seenJson != null) {
      try {
        final list = jsonDecode(seenJson) as List;
        if (mounted) setState(() { _seen = Set<int>.from(list); });
      } catch (_) {}
    }
  }

  Future<void> _fetchFromGemini() async {
    final auth = context.read<AuthProvider>();
    if (!auth.isLoggedIn || auth.userId == null) return;
    setState(() { _loading = true; });
    try {
      final prompt = '''
Eres TravelBot de New Tourism (Cartagena, Colombia).
Destinos con sus IDs:
1-Ciudad Amurallada, 2-Castillo San Felipe, 3-Islas del Rosario,
4-Barrio Getsemaní, 5-Playa Blanca, 6-Convento La Popa,
7-Museo del Oro Zenú, 8-Bocagrande, 9-Palacio Inquisición, 10-Tour Atardecer.

Genera 3 recomendaciones aleatorias y distintas.
Frase máximo 12 palabras, atractiva y específica al destino.
Responde SOLO JSON sin markdown:
[{"destinationId":3,"phrase":"Sumérgete en aguas turquesas del Caribe"},{"destinationId":7,"phrase":"Descubre la majestuosa orfebrería Zenú"},{"destinationId":10,"phrase":"Vive el atardecer en velero sobre la bahía"}]
''';
      final res = await http.post(
        Uri.parse('$kGeminiUrl?key=$kGeminiKey'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [{'role': 'user', 'parts': [{'text': prompt}]}],
          'generationConfig': {'maxOutputTokens': 200, 'temperature': 0.95},
        }),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final text = data['candidates']?[0]?['content']?['parts']?[0]?['text'] ?? '[]';
        final clean = text.replaceAll(RegExp(r'```json|```'), '').trim();
        final list  = jsonDecode(clean) as List;
        final recs  = list.map((j) => _Rec.fromJson(j)).toList();

        // Guardar en caché del día
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_recsKey(auth.userId!),
            jsonEncode(recs.map((r) => r.toJson()).toList()));

        if (mounted) setState(() { _recs = recs; _seen = {}; });
      }
    } catch (e) {
      debugPrint('Error Gemini recs: $e');
    } finally {
      if (mounted) setState(() { _loading = false; });
    }
  }

  // ── #3  MARCAR VISTO ──────────────────────────────────────
  Future<void> _markSeen(int destId) async {
    final auth = context.read<AuthProvider>();
    if (auth.userId == null) return;
    final newSeen = {..._seen, destId};
    setState(() { _seen = newSeen; });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_seenKey(auth.userId!), jsonEncode(newSeen.toList()));
  }

  // ── #2  MOSTRAR PANEL ─────────────────────────────────────
  void _showPanel() {
    if (_recs.isEmpty && !_loading) _fetchFromGemini();

    showModalBottomSheet(
      context:     context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          // Sync state with parent
          final pending = _recs.where((r) => !_seen.contains(r.destinationId)).toList();

          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              // Handle
              Container(width: 40, height: 4, margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2))),

              // Header
              Row(children: [
                Container(width: 32, height: 32,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8)),
                  child: const Icon(Icons.auto_awesome,
                    color: AppColors.primary, size: 16)),
                const SizedBox(width: 10),
                const Expanded(child: Text('Recomendaciones del día',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary))),
                if (pending.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: AppColors.primary,
                      borderRadius: BorderRadius.circular(12)),
                    child: Text('${pending.length}',
                      style: const TextStyle(color: Colors.white,
                        fontSize: 12, fontWeight: FontWeight.bold))),
                const SizedBox(width: 8),
                // Refrescar
                GestureDetector(
                  onTap: () async {
                    Navigator.pop(ctx);
                    await _fetchFromGemini();
                    if (mounted) _showPanel();
                  },
                  child: Container(width: 32, height: 32,
                    decoration: BoxDecoration(color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(8)),
                    child: const Icon(Icons.refresh, size: 16, color: AppColors.textSecond))),
              ]),
              const SizedBox(height: 16),

              // Loading
              if (_loading)
                const Padding(padding: EdgeInsets.symmetric(vertical: 30),
                  child: Column(children: [
                    CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2),
                    SizedBox(height: 12),
                    Text('Generando recomendaciones personalizadas...',
                      style: TextStyle(color: AppColors.textSecond, fontSize: 13)),
                  ]))

              // Cards
              else if (_recs.isEmpty)
                Padding(padding: const EdgeInsets.symmetric(vertical: 30),
                  child: Column(children: [
                    const Icon(Icons.auto_awesome_outlined,
                      size: 40, color: AppColors.textSecond),
                    const SizedBox(height: 12),
                    const Text('Toca el botón de refrescar para obtener recomendaciones',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.textSecond, fontSize: 13)),
                  ]))

              else
                Column(children: [
                  // Todas vistas
                  if (pending.isEmpty)
                    Container(margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(color: AppColors.background,
                        borderRadius: BorderRadius.circular(12)),
                      child: const Column(children: [
                        Text('🎉', style: TextStyle(fontSize: 28)),
                        SizedBox(height: 6),
                        Text('¡Todo visto por hoy!',
                          style: TextStyle(fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary)),
                        SizedBox(height: 4),
                        Text('Vuelve mañana para nuevas recomendaciones',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.textSecond, fontSize: 12)),
                      ])),

                  // Recs pendientes
                  ..._recs.map((rec) {
                    final seen    = _seen.contains(rec.destinationId);
                    final imgPath = kDestMainImage[rec.destinationId];
                    return Opacity(
                      opacity: seen ? 0.45 : 1.0,
                      child: GestureDetector(
                        onTap: seen ? null : () async {
                          await _markSeen(rec.destinationId);
                          if (mounted) Navigator.pop(ctx);
                          if (mounted) context.push('/destination/${rec.destinationId}');
                        },
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: seen ? Colors.grey.shade50 : Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: seen ? AppColors.border
                                  : AppColors.primary.withOpacity(0.2))),
                          child: Row(children: [
                            // Miniatura
                            ClipRRect(borderRadius: BorderRadius.circular(10),
                              child: SizedBox(width: 56, height: 56,
                                child: imgPath != null
                                  ? Image.asset(imgPath, fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => Container(
                                        color: AppColors.primary.withOpacity(0.1),
                                        child: const Icon(Icons.travel_explore,
                                          color: AppColors.primary, size: 24)))
                                  : Container(color: AppColors.primary.withOpacity(0.1),
                                      child: const Icon(Icons.travel_explore,
                                        color: AppColors.primary, size: 24)))),
                            const SizedBox(width: 12),
                            Expanded(child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(rec.phrase, style: TextStyle(
                                  fontWeight: FontWeight.w600, fontSize: 13,
                                  color: seen ? AppColors.textSecond : AppColors.textPrimary)),
                                const SizedBox(height: 3),
                                Text(seen ? 'Ya visto ✓' : 'Ver destino →',
                                  style: TextStyle(fontSize: 11,
                                    color: seen ? AppColors.textSecond : AppColors.primary,
                                    fontWeight: FontWeight.w500)),
                              ],
                            )),
                          ]),
                        ),
                      ),
                    );
                  }),
                ]),
            ]),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _showPanel,
      child: Stack(children: [
        Container(
          width: 38, height: 38,
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.08),
            shape: BoxShape.circle),
          child: const Icon(Icons.notifications_outlined,
            color: AppColors.primary, size: 20)),
        if (_pendingCount > 0)
          Positioned(top: 0, right: 0,
            child: Container(
              width: 16, height: 16,
              decoration: const BoxDecoration(
                color: AppColors.error, shape: BoxShape.circle),
              child: Center(child: Text('$_pendingCount',
                style: const TextStyle(color: Colors.white,
                  fontSize: 9, fontWeight: FontWeight.bold))))),
      ]),
    );
  }
}