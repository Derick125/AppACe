import 'package:flutter/material.dart';

class BannerPromo {
  final String id;
  final String tag;
  final String headline;

  /// Tema visual: 'preto' | 'azul' | 'vermelho' | 'dourado' | 'verde'
  final String tema;
  final int ordem;
  final bool ativo;

  const BannerPromo({
    required this.id,
    required this.tag,
    required this.headline,
    required this.tema,
    required this.ordem,
    required this.ativo,
  });

  static const _gradientes = <String, List<Color>>{
    'preto':    [Color(0xFF1A1A1A), Color(0xFF4A3728)],
    'azul':     [Color(0xFF1565C0), Color(0xFF0288D1)],
    'vermelho': [Color(0xFFB71C1C), Color(0xFFE53935)],
    'dourado':  [Color(0xFF795548), Color(0xFFF9A825)],
    'verde':    [Color(0xFF1B5E20), Color(0xFF388E3C)],
  };

  static const _icones = <String, IconData>{
    'preto':    Icons.auto_awesome,
    'azul':     Icons.local_shipping_outlined,
    'vermelho': Icons.percent,
    'dourado':  Icons.star_outline,
    'verde':    Icons.eco_outlined,
  };

  List<Color> get gradientColors =>
      _gradientes[tema] ?? _gradientes['preto']!;

  IconData get icone => _icones[tema] ?? Icons.star_outline;

  factory BannerPromo.fromMap(Map<String, dynamic> map, String id) =>
      BannerPromo(
        id: id,
        tag: map['tag'] ?? '',
        headline: map['headline'] ?? '',
        tema: map['tema'] ?? 'preto',
        ordem: (map['ordem'] as num?)?.toInt() ?? 0,
        ativo: map['ativo'] as bool? ?? true,
      );

  Map<String, dynamic> toMap() => {
        'tag': tag,
        'headline': headline,
        'tema': tema,
        'ordem': ordem,
        'ativo': ativo,
      };

  BannerPromo copyWith({
    String? tag,
    String? headline,
    String? tema,
    int? ordem,
    bool? ativo,
  }) =>
      BannerPromo(
        id: id,
        tag: tag ?? this.tag,
        headline: headline ?? this.headline,
        tema: tema ?? this.tema,
        ordem: ordem ?? this.ordem,
        ativo: ativo ?? this.ativo,
      );
}
