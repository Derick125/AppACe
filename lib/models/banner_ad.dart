/// Banner com imagem real e ação de navegação ao ser tocado.
/// Armazenado na coleção Firestore `banner_ads`.
class BannerAd {
  final String id;
  final String imageUrl;

  /// 'categoria' | 'busca' | 'produto' | 'url'
  final String actionType;

  /// Valor correspondente ao tipo:
  /// categoria → nome da categoria (ex: "Blusas")
  /// busca     → termo de busca
  /// produto   → ID do documento do produto
  /// url       → URL completa (https://...)
  final String actionValue;

  final bool isActive;
  final int ordem;

  const BannerAd({
    required this.id,
    required this.imageUrl,
    required this.actionType,
    required this.actionValue,
    required this.isActive,
    required this.ordem,
  });

  factory BannerAd.fromMap(Map<String, dynamic> map, String id) => BannerAd(
        id: id,
        imageUrl: map['imageUrl'] as String? ?? '',
        actionType: map['actionType'] as String? ?? 'categoria',
        actionValue: map['actionValue'] as String? ?? '',
        isActive: map['isActive'] as bool? ?? true,
        ordem: (map['ordem'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toMap() => {
        'imageUrl': imageUrl,
        'actionType': actionType,
        'actionValue': actionValue,
        'isActive': isActive,
        'ordem': ordem,
      };

  BannerAd copyWith({
    String? imageUrl,
    String? actionType,
    String? actionValue,
    bool? isActive,
    int? ordem,
  }) =>
      BannerAd(
        id: id,
        imageUrl: imageUrl ?? this.imageUrl,
        actionType: actionType ?? this.actionType,
        actionValue: actionValue ?? this.actionValue,
        isActive: isActive ?? this.isActive,
        ordem: ordem ?? this.ordem,
      );
}
