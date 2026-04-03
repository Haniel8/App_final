// ╔══════════════════════════════════════════════════════════════╗
// ║  CONSTANTS  —  lib/core/constants.dart                      ║
// ╠══════════════════════════════════════════════════════════════╣
// ║  Colores, UUIDs, imágenes, restaurantes y coordenadas.      ║
// ╚══════════════════════════════════════════════════════════════╝

import 'package:flutter/material.dart';

class AppColors {
  static const primary      = Color(0xFF2563EB);
  static const primaryDark  = Color(0xFF1D4ED8);
  static const background   = Color(0xFFF9FAFB);
  static const surface      = Colors.white;
  static const textPrimary  = Color(0xFF111827);
  static const textSecond   = Color(0xFF6B7280);
  static const border       = Color(0xFFE5E7EB);
  static const success      = Color(0xFF16A34A);
  static const error        = Color(0xFFDC2626);
  static const warning      = Color(0xFFD97706);
  static const star         = Color(0xFFFACC15);
}

// ── UUID Map ──────────────────────────────────────────────────
const Map<int, String> kDestUuidMap = {
  1:  'baa02500-fcfb-45e5-8226-0a4c31c6595c',
  2:  '9ed2484a-22ce-434b-95df-f477aaead4ac',
  3:  '0d94ea5d-7037-4825-b165-dee661c60ea8',
  4:  'b8caac93-603b-4da5-ae32-7e73beca95b1',
  5:  '7674621e-366d-4a82-9f7e-fe004fa3ff7c',
  6:  '4542140c-8c09-45eb-9e98-90a8d8780d40',
  7:  '1c1b6956-34cf-43d9-9566-96907e961f37',
  8:  'e83e2bd4-d033-4993-9139-4e239086c388',
  9:  '322de250-990f-422c-98e9-98929f46037a',
  10: 'ad1fd352-418f-43c8-81ce-326d6e2567fd',
};

final Map<String, int> kUuidToLocalId = {
  for (final e in kDestUuidMap.entries) e.value: e.key,
};

// ── Imágenes locales ──────────────────────────────────────────
const Map<int, String> kDestMainImage = {
  1:  'assets/images/Ciudadamurallada/1.jpg',
  2:  'assets/images/CastilloDeSanFelipe/1.jpg',
  3:  'assets/images/IslaDelRosario/1.jpg',
  4:  'assets/images/Getsemaní/1.jpg',
  5:  'assets/images/PlayaBlanca/1.jpg',
  6:  'assets/images/ConventoDeLaPopa/1.jpg',
  7:  'assets/images/MuseoDelOro/1.jpg',
  8:  'assets/images/BocagrandePlaya/1.jpg',
  9:  'assets/images/PalacioDeLaInquisicion/1.jpg',
  10: 'assets/images/AtardecerenLaBahía/1.jpg',
};

const Map<int, List<String>> kDestAllImages = {
  1:  ['assets/images/Ciudadamurallada/1.jpg','assets/images/Ciudadamurallada/2.jpg','assets/images/Ciudadamurallada/3.jpg','assets/images/Ciudadamurallada/4.jpg','assets/images/Ciudadamurallada/5.jpg'],
  2:  ['assets/images/CastilloDeSanFelipe/1.jpg','assets/images/CastilloDeSanFelipe/2.jpg','assets/images/CastilloDeSanFelipe/3.jpg','assets/images/CastilloDeSanFelipe/4.jpg','assets/images/CastilloDeSanFelipe/5.jpg'],
  3:  ['assets/images/IslaDelRosario/1.jpg','assets/images/IslaDelRosario/2.jpg','assets/images/IslaDelRosario/3.jpg','assets/images/IslaDelRosario/4.jpg','assets/images/IslaDelRosario/5.jpg'],
  4:  ['assets/images/Getsemaní/1.jpg','assets/images/Getsemaní/2.jpg','assets/images/Getsemaní/3.jpg','assets/images/Getsemaní/4.jpg','assets/images/Getsemaní/5.jpg'],
  5:  ['assets/images/PlayaBlanca/1.jpg','assets/images/PlayaBlanca/2.jpg','assets/images/PlayaBlanca/3.jpg','assets/images/PlayaBlanca/4.jpg','assets/images/PlayaBlanca/5.jpg'],
  6:  ['assets/images/ConventoDeLaPopa/1.jpg','assets/images/ConventoDeLaPopa/2.jpg','assets/images/ConventoDeLaPopa/3.jpg','assets/images/ConventoDeLaPopa/4.jpg','assets/images/ConventoDeLaPopa/5.jpg'],
  7:  ['assets/images/MuseoDelOro/1.jpg','assets/images/MuseoDelOro/2.jpg','assets/images/MuseoDelOro/3.jpg','assets/images/MuseoDelOro/4.jpg','assets/images/MuseoDelOro/5.jpg'],
  8:  ['assets/images/BocagrandePlaya/1.jpg','assets/images/BocagrandePlaya/2.jpg','assets/images/BocagrandePlaya/3.jpg','assets/images/BocagrandePlaya/4.jpg','assets/images/BocagrandePlaya/5.jpg'],
  9:  ['assets/images/PalacioDeLaInquisicion/1.jpg','assets/images/PalacioDeLaInquisicion/2.jpg','assets/images/PalacioDeLaInquisicion/3.jpg','assets/images/PalacioDeLaInquisicion/4.jpg','assets/images/PalacioDeLaInquisicion/5.jpg'],
  10: ['assets/images/AtardecerenLaBahía/1.jpg','assets/images/AtardecerenLaBahía/2.jpg','assets/images/AtardecerenLaBahía/3.jpg','assets/images/AtardecerenLaBahía/4.jpg','assets/images/AtardecerenLaBahía/5.jpg'],
};

String? getLocalImageByUuid(String uuid) {
  final id = kUuidToLocalId[uuid];
  return id != null ? kDestMainImage[id] : null;
}

List<String> getAllImagesByUuid(String uuid) {
  final id = kUuidToLocalId[uuid];
  return id != null ? (kDestAllImages[id] ?? []) : [];
}

// ── Coordenadas ───────────────────────────────────────────────
const Map<int, Map<String, double>> kDestCoords = {
  1:  {'lat': 10.4236, 'lng': -75.5510},
  2:  {'lat': 10.4211, 'lng': -75.5394},
  3:  {'lat': 10.1758, 'lng': -75.7697},
  4:  {'lat': 10.4197, 'lng': -75.5546},
  5:  {'lat': 10.2108, 'lng': -75.6358},
  6:  {'lat': 10.4356, 'lng': -75.5375},
  7:  {'lat': 10.4244, 'lng': -75.5509},
  8:  {'lat': 10.3953, 'lng': -75.5548},
  9:  {'lat': 10.4241, 'lng': -75.5513},
  10: {'lat': 10.4268, 'lng': -75.5491},
};

// ── Restaurantes cercanos ─────────────────────────────────────
class Restaurant {
  final String name, type, price, description;
  final double rating;
  const Restaurant({required this.name, required this.type,
    required this.price, required this.description, required this.rating});
}

const Map<int, List<Restaurant>> kDestRestaurants = {
  1: [
    Restaurant(name: 'Celele',             type: 'Alta cocina caribeña',          price: '\$\$\$',  description: 'Referente de la gastronomía del Caribe colombiano en Getsemaní.',            rating: 4.9),
    Restaurant(name: 'Carmen',             type: 'Cocina contemporánea',          price: '\$\$\$\$', description: 'Menú degustación de 7 tiempos que celebra la biodiversidad colombiana.',      rating: 4.8),
    Restaurant(name: 'La Cocina de Pepina',type: 'Caribeña tradicional',          price: '\$\$',    description: 'Auténtica cocina cartagenera. Famosa por el mote de queso.',                 rating: 4.7),
  ],
  2: [
    Restaurant(name: 'El Santísimo',       type: 'Colombiana / Caribeña',         price: '\$\$\$',  description: 'A pasos del castillo, cocina colombiana contemporánea en patio colonial.',    rating: 4.7),
    Restaurant(name: 'Alma',               type: 'Mediterránea / Colombiana',     price: '\$\$\$',  description: 'Brunch y almuerzos con productos locales de primera calidad.',               rating: 4.6),
    Restaurant(name: 'Candé',              type: 'Herencia cartagenera',          price: '\$\$\$',  description: 'Ganador Mejor Restaurante Nacional 2021. Cocina 100% cartagenera.',           rating: 4.8),
  ],
  3: [
    Restaurant(name: 'Rest. Isla Grande',  type: 'Mariscos frescos',              price: '\$\$',    description: 'Mariscos del día, arroz de coco y patacones frente al mar.',                 rating: 4.7),
    Restaurant(name: 'La Cholita',         type: 'Caribeña / Pescados',           price: '\$\$',    description: 'Cocina isleña con langosta, pargo y camarones a la plancha.',                rating: 4.5),
    Restaurant(name: 'Decamerón Isla',     type: 'Buffet / Internacional',        price: '\$\$\$',  description: 'Buffet de mariscos y cocina internacional en Isla Barú.',                    rating: 4.3),
  ],
  4: [
    Restaurant(name: 'Celele',             type: 'Alta cocina caribeña',          price: '\$\$\$',  description: 'El mejor restaurante de Cartagena. En la Calle del Espíritu Santo.',         rating: 4.9),
    Restaurant(name: 'La Cevichería',      type: 'Mariscos / Ceviche',            price: '\$\$',    description: 'El ceviche más famoso de Cartagena. Recomendado por Anthony Bourdain.',      rating: 4.8),
    Restaurant(name: 'Esquina Cocktail',   type: 'Cócteles / Tapas',             price: '\$\$',    description: 'Cócteles tropicales con frutas naturales en Plaza de la Trinidad.',          rating: 4.7),
  ],
  5: [
    Restaurant(name: 'María\'s Playa',     type: 'Mariscos / Caribeña',           price: '\$',      description: 'Mariscos frescos frente a la playa con vistas al mar Caribe.',               rating: 4.6),
    Restaurant(name: 'El Chiringuito',     type: 'Cocina de playa',               price: '\$',      description: 'Coctelería, ceviches y mojitos directamente en la arena.',                   rating: 4.4),
    Restaurant(name: 'Barú Beach Club',    type: 'Internacional / Fusion',        price: '\$\$\$',  description: 'Beach club con restaurante, piscina y música en vivo.',                     rating: 4.5),
  ],
  6: [
    Restaurant(name: 'El Mirador',         type: 'Colombiana / Vistas',           price: '\$\$',    description: 'Restaurante con vistas panorámicas de Cartagena y la bahía.',                rating: 4.5),
    Restaurant(name: 'La Popa Café',       type: 'Café / Snacks',                 price: '\$',      description: 'Café artesanal y snacks junto al convento histórico.',                       rating: 4.3),
    Restaurant(name: 'Terrace La Popa',    type: 'Cocina criolla',                price: '\$\$',    description: 'Platos criollos tradicionales en terraza con vista al cerro.',               rating: 4.4),
  ],
  7: [
    Restaurant(name: 'Interno',            type: 'Alta cocina / Innovadora',      price: '\$\$\$\$', description: 'Restaurante social dirigido por internos del INPEC. Único en Colombia.',     rating: 4.8),
    Restaurant(name: 'La Vitrola',         type: 'Cocina caribeña',               price: '\$\$\$',  description: 'Icónico restaurante con música en vivo y cocina del Caribe.',                rating: 4.7),
    Restaurant(name: 'El Boliche',         type: 'Cocina fusión',                 price: '\$\$',    description: 'Fusión colombiana con ingredientes locales y presentación moderna.',          rating: 4.5),
  ],
  8: [
    Restaurant(name: 'La Boquilla',        type: 'Mariscos / Playa',              price: '\$\$',    description: 'Mariscos frescos con vista al Mar Caribe en Bocagrande.',                    rating: 4.6),
    Restaurant(name: 'Moy\'s',             type: 'Carnes / Parrilla',             price: '\$\$\$',  description: 'Mejor parrilla de Bocagrande con cortes argentinos y colombianos.',          rating: 4.7),
    Restaurant(name: 'Donde Chucho',       type: 'Cocina local',                  price: '\$',      description: 'Favorito de los locales. Bandeja paisa y mote de queso auténtico.',          rating: 4.5),
  ],
  9: [
    Restaurant(name: 'El Coro',            type: 'Alta cocina / Colonial',        price: '\$\$\$\$', description: 'Restaurante gourmet en hotel boutique Santa Clara frente a la plaza.',       rating: 4.9),
    Restaurant(name: 'La Mulata',          type: 'Cocina costeña',                price: '\$\$',    description: 'Cocina costeña auténtica al lado del Palacio. Sin reserva.',                 rating: 4.6),
    Restaurant(name: 'Demente',            type: 'Burgers / Casual',              price: '\$\$',    description: 'Las mejores hamburguesas de Cartagena a pocos pasos del museo.',             rating: 4.5),
  ],
  10: [
    Restaurant(name: 'Club de Pesca',      type: 'Mariscos / Vista bahía',        price: '\$\$\$',  description: 'El restaurante más romántico de Cartagena frente a la bahía.',               rating: 4.8),
    Restaurant(name: 'El Barco Fantasma',  type: 'Experiencia náutica',           price: '\$\$\$\$', description: 'Cena en barco con show de piratas y espectáculo en la bahía.',               rating: 4.7),
    Restaurant(name: 'Marea by Rausch',    type: 'Cocina del mar',                price: '\$\$\$\$', description: 'Restaurante de los hermanos Rausch con lo mejor del mar Caribe.',           rating: 4.9),
  ],
};


// ── Gemini ────────────────────────────────────────────────────
const kGeminiModel = 'gemini-2.5-flash';
const kGeminiUrl   =
    'https://generativelanguage.googleapis.com/v1beta/models/$kGeminiModel:generateContent';
const kGeminiKey   = 'AIzaSyACxDZMQtevVsZivYaRU6ekg-8CGLHC27c';

// ── App ───────────────────────────────────────────────────────
const kAppName    = 'New Tourism';
const kAppTagline = 'Descubre Cartagena';
