// ╔══════════════════════════════════════════════════════════════╗
// ║  CHAT SCREEN  —  lib/screens/chat/chat_screen.dart          ║
// ╠══════════════════════════════════════════════════════════════╣
// ║  ÍNDICE                                                      ║
// ║                                                              ║
// ║  #1  MENSAJES             → línea ~55                       ║
// ║      Lista de burbujas usuario/IA con hora.                 ║
// ║                                                              ║
// ║  #2  SEND MESSAGE         → línea ~100                      ║
// ║      Llama a Gemini API directamente con historial.         ║
// ║      System prompt con contexto de Cartagena.              ║
// ║                                                              ║
// ║  #3  QUICK QUESTIONS      → línea ~155                      ║
// ║      Chips de preguntas rápidas al inicio.                  ║
// ║                                                              ║
// ║  #4  INPUT                → línea ~175                      ║
// ║      TextField + botón enviar. Enter = enviar.              ║
// ╚══════════════════════════════════════════════════════════════╝

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../providers/auth_provider.dart';

// Modelo de mensaje
class _Msg {
  final String role;    // 'user' | 'assistant'
  final String content;
  final String time;
  _Msg({required this.role, required this.content, required this.time});
}

String _getTime(BuildContext context) {
  return TimeOfDay.now().format(context);
}
// System prompt con contexto de Cartagena
String _systemPrompt(String userName) => '''
Eres TravelBot, asistente de viajes de New Tourism especializado en Cartagena de Indias, Colombia.

Destinos disponibles:
1. Ciudad Amurallada — Patrimonio UNESCO, historia colonial
2. Castillo San Felipe — Fortaleza siglo XVII con túneles
3. Islas del Rosario — Snorkel y buceo en aguas cristalinas
4. Barrio Getsemaní — Arte urbano y vida nocturna
5. Playa Blanca — Playa en Isla Barú, arena blanca
6. Convento de La Popa — Vistas panorámicas desde la colina
7. Museo del Oro Zenú — Orfebrería indígena
8. Bocagrande — Zona moderna con hoteles y restaurantes
9. Palacio de la Inquisición — Museo histórico
10. Tour Atardecer en Bahía — Velero al atardecer

Reglas: responde en español, sé amigable y conciso, máximo 3 párrafos.
El usuario se llama ${userName}.
''';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {

  final _inputCtrl  = TextEditingController();
  final _scrollCtrl = ScrollController();
  bool  _loading    = false;
  List<_Msg> _msgs  = [];

  final _quickQ = [
    '¿Qué destinos me recomiendas?',
    '¿Cuál es el mejor momento para visitar?',
    'Recomiéndame un itinerario de 3 días',
    '¿Cómo llego a las Islas del Rosario?',
  ];

  @override
  void initState() {
    super.initState();
    // Mensaje de bienvenida
    final auth = context.read<AuthProvider>();
    _msgs = [
      _Msg(
        role:    'assistant',
        content: '¡Hola ${auth.userName.split(' ').first}! 👋 Soy TravelBot, tu asistente de viajes. Puedo ayudarte a planificar tu visita a Cartagena. ¿En qué puedo ayudarte?',
        time:    _getTime(),
      ),
    ];
  }

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  String _getTime() {
    final now = DateTime.now();
    final h   = now.hour.toString().padLeft(2, '0');
    final m   = now.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve:    Curves.easeOut,
        );
      }
    });
  }

  // ── #2  SEND MESSAGE ──────────────────────────────────────
  Future<void> _sendMessage(String text) async {
    if (text.trim().isEmpty || _loading) return;
    _inputCtrl.clear();

    final auth = context.read<AuthProvider>();

    // Agregar mensaje del usuario
    setState(() {
      _msgs.add(_Msg(role: 'user', content: text.trim(), time: _getTime()));
      _loading = true;
    });
    _scrollToBottom();

    try {
      // Historial para Gemini (excluye bienvenida)
      final history = _msgs
          .where((m) => m.role != 'assistant' || _msgs.indexOf(m) > 0)
          .map((m) => {
            'role':  m.role == 'assistant' ? 'model' : 'user',
            'parts': [{'text': m.content}],
          }).toList();

      // Quitar el último mensaje (ya lo pasamos como current)
      final historyWithoutLast = history.length > 1
          ? history.sublist(0, history.length - 1)
          : <Map>[];

      final response = await http.post(
        Uri.parse('$kGeminiUrl?key=$kGeminiKey'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'system_instruction': {
            'parts': [{'text': _systemPrompt(auth.userName)}],
          },
          'contents': [
            ...historyWithoutLast,
            {'role': 'user', 'parts': [{'text': text.trim()}]},
          ],
          'generationConfig': {
            'maxOutputTokens': 800,
            'temperature':     0.7,
          },
        }),
      );

      if (response.statusCode == 200) {
        final data  = jsonDecode(response.body);
        final reply = data['candidates']?[0]?['content']?['parts']?[0]?['text']
            ?? 'No pude generar una respuesta.';
        setState(() {
          _msgs.add(_Msg(role: 'assistant', content: reply, time: _getTime()));
          _loading = false;
        });
      } else {
        throw Exception('Error ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        _msgs.add(_Msg(
          role:    'assistant',
          content: '⚠️ Error al conectar. Verifica tu conexión e intenta de nuevo.',
          time:    _getTime(),
        ));
        _loading = false;
      });
    }
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Row(children: [
          CircleAvatar(
            radius:          16,
            backgroundColor: Color(0xFF7C3AED),
            child: Icon(Icons.smart_toy, color: Colors.white, size: 16),
          ),
          SizedBox(width: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('TravelBot',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            Text('Asistente IA · Cartagena',
              style: TextStyle(fontSize: 11, color: AppColors.textSecond)),
          ]),
        ]),
        automaticallyImplyLeading: false,
      ),
      body: Column(children: [

        // ── #1  MENSAJES ──────────────────────────────────
        Expanded(
          child: ListView.builder(
            controller:  _scrollCtrl,
            padding:     const EdgeInsets.all(16),
            itemCount:   _msgs.length + (_loading ? 1 : 0),
            itemBuilder: (_, i) {
              // Dots de carga
              if (i == _msgs.length) return _LoadingBubble();

              final msg     = _msgs[i];
              final isUser  = msg.role == 'user';
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  mainAxisAlignment: isUser
                      ? MainAxisAlignment.end : MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (!isUser) ...[
                      const CircleAvatar(
                        radius:          16,
                        backgroundColor: Color(0xFF7C3AED),
                        child: Icon(Icons.smart_toy, color: Colors.white, size: 14),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Column(
                        crossAxisAlignment: isUser
                            ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: isUser ? AppColors.primary : Colors.white,
                              borderRadius: BorderRadius.only(
                                topLeft:     const Radius.circular(16),
                                topRight:    const Radius.circular(16),
                                bottomLeft:  Radius.circular(isUser ? 16 : 4),
                                bottomRight: Radius.circular(isUser ? 4  : 16),
                              ),
                              boxShadow: [BoxShadow(
                                color:      Colors.black.withOpacity(0.06),
                                blurRadius: 4, offset: const Offset(0, 2))],
                            ),
                            child: Text(
                              msg.content,
                              style: TextStyle(
                                fontSize: 14, height: 1.45,
                                color: isUser ? Colors.white : AppColors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(msg.time,
                            style: const TextStyle(
                              fontSize: 10, color: AppColors.textSecond)),
                        ],
                      ),
                    ),
                    if (isUser) const SizedBox(width: 8),
                  ],
                ),
              );
            },
          ),
        ),

        // ── #3  QUICK QUESTIONS ───────────────────────────
        if (_msgs.length <= 1)
          Container(
            color:   Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Preguntas rápidas:',
                style: TextStyle(fontSize: 12, color: AppColors.textSecond,
                  fontWeight: FontWeight.w500)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8, runSpacing: 6,
                children: _quickQ.map((q) => GestureDetector(
                  onTap: () => _sendMessage(q),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color:        AppColors.primary.withOpacity(0.07),
                      borderRadius: BorderRadius.circular(20),
                      border:       Border.all(color: AppColors.primary.withOpacity(0.2)),
                    ),
                    child: Text(q,
                      style: const TextStyle(fontSize: 12, color: AppColors.primary,
                        fontWeight: FontWeight.w500)),
                  ),
                )).toList(),
              ),
            ]),
          ),

        // ── #4  INPUT ─────────────────────────────────────
        Container(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: AppColors.border))),
          child: SafeArea(
            top: false,
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller:  _inputCtrl,
                  enabled:     !_loading,
                  maxLines:    null,
                  textInputAction: TextInputAction.send,
                  onSubmitted: _sendMessage,
                  decoration: InputDecoration(
                    hintText:    'Escribe tu pregunta...',
                    hintStyle:   const TextStyle(color: AppColors.textSecond),
                    filled:      true,
                    fillColor:   AppColors.background,
                    border:      OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide:   BorderSide.none),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _loading ? null : () => _sendMessage(_inputCtrl.text),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    color:  _loading ? Colors.grey.shade300 : AppColors.primary,
                    shape:  BoxShape.circle,
                  ),
                  child: const Icon(Icons.send, color: Colors.white, size: 18),
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

// Burbuja de carga animada
class _LoadingBubble extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(children: [
        const CircleAvatar(
          radius:          16,
          backgroundColor: Color(0xFF7C3AED),
          child: Icon(Icons.smart_toy, color: Colors.white, size: 14),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color:        Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06),
              blurRadius: 4, offset: const Offset(0, 2))],
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            _Dot(delay: 0),
            const SizedBox(width: 4),
            _Dot(delay: 200),
            const SizedBox(width: 4),
            _Dot(delay: 400),
          ]),
        ),
      ]),
    );
  }
}

class _Dot extends StatefulWidget {
  final int delay;
  const _Dot({required this.delay});

  @override
  State<_Dot> createState() => _DotState();
}

class _DotState extends State<_Dot> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double>   _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync:    this,
      duration: const Duration(milliseconds: 600),
    )..repeat(reverse: true);
    _anim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve:  Interval(widget.delay / 1000, (widget.delay + 400) / 1000,
          curve: Curves.easeInOut),
      ),
    );
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => Transform.translate(
        offset: Offset(0, -4 * _anim.value),
        child:  Container(width: 7, height: 7,
          decoration: const BoxDecoration(
            color: AppColors.textSecond, shape: BoxShape.circle)),
      ),
    );
  }
}