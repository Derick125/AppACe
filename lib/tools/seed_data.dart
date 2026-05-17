import 'package:cloud_firestore/cloud_firestore.dart';

/// Popula o Firestore com produtos de demonstração, banners e cupons.
/// Não adiciona dados se a coleção já tiver documentos (idempotente por coleção).
Future<void> seedDatabase() async {
  await Future.wait([
    _seedProdutos(),
    _seedBanners(),
    _seedCupons(),
  ]);
}

// ── helpers ──────────────────────────────────────────────────────────────────

final _db = FirebaseFirestore.instance;

String _img(String id) =>
    'https://images.unsplash.com/photo-$id?w=500&q=80&auto=format&fit=crop';

// ── Produtos ─────────────────────────────────────────────────────────────────

Future<void> _seedProdutos() async {
  final col = _db.collection('produtos');
  if ((await col.limit(1).get()).docs.isNotEmpty) return;

  final produtos = [
    _produto(
      nome: 'Camiseta Básica Branca',
      descricao: 'Camiseta básica de algodão penteado com caimento regular. '
          'Ideal para o dia a dia, combina com qualquer look.',
      composicao: '100% Algodão Penteado',
      categoria: 'Blusas',
      genero: 'Unissex',
      publico: 'Adulto',
      preco: 39.90,
      estoque: {'PP': 5, 'P': 8, 'M': 10, 'G': 8, 'GG': 4},
      imagemUrl: _img('1581655353564-df123a1eb820'),
      guiaMedidas: 'PP: busto 84–88 cm | P: busto 88–92 cm | M: busto 92–96 cm | G: busto 96–100 cm | GG: busto 100–104 cm',
    ),
    _produto(
      nome: 'Camiseta Oversized Preta',
      descricao: 'Camiseta com caimento amplo e oversized. '
          'Modelagem street wear com gola careca reforçada.',
      composicao: '95% Algodão, 5% Elastano',
      categoria: 'Blusas',
      genero: 'Masculino',
      publico: 'Adulto',
      preco: 54.90,
      estoque: {'P': 6, 'M': 12, 'G': 10, 'GG': 5},
      imagemUrl: _img('1583743814966-8936f5b7be1a'),
      guiaMedidas: 'P: comprimento 70 cm | M: comprimento 73 cm | G: comprimento 76 cm | GG: comprimento 79 cm',
    ),
    _produto(
      nome: 'Blusa Cropped Feminina',
      descricao: 'Blusa cropped com decote redondo e manga curta franzida. '
          'Tecido leve e confortável, perfeita para dias quentes.',
      composicao: '100% Viscose',
      categoria: 'Blusas',
      genero: 'Feminino',
      publico: 'Adulto',
      preco: 45.90,
      estoque: {'PP': 4, 'P': 7, 'M': 9, 'G': 6},
      imagemUrl: _img('1434389677669-e08b4cac3105'),
      guiaMedidas: 'PP: busto até 80 cm | P: busto 80–84 cm | M: busto 84–88 cm | G: busto 88–92 cm',
    ),
    _produto(
      nome: 'Jaqueta Corta-Vento',
      descricao: 'Jaqueta leve impermeável com capuz. '
          'Ideal para atividades ao ar livre e dias de chuva leve.',
      composicao: '100% Nylon Ripstop',
      categoria: 'Blusas',
      genero: 'Unissex',
      publico: 'Adulto',
      preco: 149.90,
      estoque: {'P': 3, 'M': 7, 'G': 6, 'GG': 3},
      imagemUrl: _img('1551028719-00167b16eac5'),
      guiaMedidas: 'P: comprimento 68 cm, ombro 42 cm | M: comprimento 70 cm, ombro 44 cm | G: comprimento 72 cm, ombro 46 cm',
    ),
    _produto(
      nome: 'Calça Jeans Slim Fit',
      descricao: 'Calça jeans com modelagem slim e leve elastano para maior conforto. '
          'Lavagem stonewashed classic.',
      composicao: '98% Algodão, 2% Elastano',
      categoria: 'Calças',
      genero: 'Unissex',
      publico: 'Adulto',
      preco: 99.90,
      estoque: {'36': 4, '38': 6, '40': 8, '42': 8, '44': 5, '46': 3},
      imagemUrl: _img('1542272604-787c3835535d'),
      guiaMedidas: '36: cintura 72 cm | 38: cintura 76 cm | 40: cintura 80 cm | 42: cintura 84 cm | 44: cintura 88 cm | 46: cintura 92 cm',
    ),
    _produto(
      nome: 'Calça de Moletom',
      descricao: 'Calça de moletom com elástico na cintura e punhos, '
          'dois bolsos laterais e cordão ajustável.',
      composicao: '70% Algodão, 30% Poliéster',
      categoria: 'Calças',
      genero: 'Unissex',
      publico: 'Adulto',
      preco: 74.90,
      estoque: {'P': 5, 'M': 10, 'G': 8, 'GG': 4},
      imagemUrl: _img('1552902865-b72c031ac5ea'),
      guiaMedidas: 'P: cintura 68-74 cm | M: cintura 74-80 cm | G: cintura 80-86 cm | GG: cintura 86-92 cm',
    ),
    _produto(
      nome: 'Calça Social Masculina',
      descricao: 'Calça social de alfaiataria com corte reto e tecido de alta qualidade. '
          'Ideal para ambientes formais e corporativos.',
      composicao: '65% Poliéster, 35% Viscose',
      categoria: 'Calças',
      genero: 'Masculino',
      publico: 'Adulto',
      preco: 119.90,
      estoque: {'38': 3, '40': 5, '42': 7, '44': 6, '46': 3},
      imagemUrl: _img('1473966968600-fa801b869a1a'),
      guiaMedidas: '38: cintura 72 cm | 40: cintura 76 cm | 42: cintura 80 cm | 44: cintura 84 cm | 46: cintura 88 cm',
    ),
    _produto(
      nome: 'Short Jeans Destroyed',
      descricao: 'Short jeans com puídos e rasgos na frente, barra desfiada. '
          'Estilo despojado e moderno.',
      composicao: '98% Algodão, 2% Elastano',
      categoria: 'Shorts',
      genero: 'Feminino',
      publico: 'Adulto',
      preco: 64.90,
      estoque: {'36': 5, '38': 8, '40': 7, '42': 5, '44': 3},
      imagemUrl: _img('1591195853828-11db59a44f43'),
      guiaMedidas: '36: cintura 70 cm | 38: cintura 74 cm | 40: cintura 78 cm | 42: cintura 82 cm | 44: cintura 86 cm',
    ),
    _produto(
      nome: 'Short Esportivo',
      descricao: 'Short esportivo com elastano para máxima mobilidade. '
          'Bolso lateral com zíper e ajuste interno.',
      composicao: '85% Poliamida, 15% Elastano',
      categoria: 'Shorts',
      genero: 'Unissex',
      publico: 'Adulto',
      preco: 44.90,
      estoque: {'P': 6, 'M': 10, 'G': 8, 'GG': 4},
      imagemUrl: _img('1571019613454-1cb2f99b2d8b'),
      guiaMedidas: 'P: cintura 66-70 cm | M: cintura 70-74 cm | G: cintura 74-78 cm | GG: cintura 78-82 cm',
    ),
    _produto(
      nome: 'Conjunto Moletom Feminino',
      descricao: 'Conjunto de moletom com blusa de capuz e calça jogger. '
          'Tecido macio e confortável com acabamento em ribana.',
      composicao: '70% Algodão, 30% Poliéster',
      categoria: 'Conjuntos',
      genero: 'Feminino',
      publico: 'Adulto',
      preco: 139.90,
      estoque: {'PP': 3, 'P': 5, 'M': 7, 'G': 5, 'GG': 2},
      imagemUrl: _img('1515886657613-9f3515b0c78f'),
      guiaMedidas: 'PP: busto 80-84 cm | P: busto 84-88 cm | M: busto 88-92 cm | G: busto 92-96 cm | GG: busto 96-100 cm',
    ),
    _produto(
      nome: 'Cinto de Couro Legítimo',
      descricao: 'Cinto de couro legítimo com fivela metálica dourada. '
          'Disponível em tamanho único ajustável de 80 a 105 cm.',
      composicao: '100% Couro Bovino',
      categoria: 'Acessórios',
      genero: 'Unissex',
      publico: 'Adulto',
      preco: 59.90,
      estoque: {'M': 15},
      imagemUrl: _img('1553062407-98eeb64c6a62'),
    ),
    _produto(
      nome: 'Boné Aba Reta',
      descricao: 'Boné unissex com aba reta em sarja e fecho traseiro ajustável. '
          'Bordado frontal discreto.',
      composicao: '100% Algodão',
      categoria: 'Acessórios',
      genero: 'Unissex',
      publico: 'Adulto',
      preco: 44.90,
      estoque: {'M': 20},
      imagemUrl: _img('1588850561407-ed78c282e89b'),
    ),
    _produto(
      nome: 'Vestido Midi Floral',
      descricao: 'Vestido midi com estampa floral, decote V e alças finas. '
          'Tecido fluido com leveza para qualquer ocasião.',
      composicao: '100% Viscose',
      categoria: 'Blusas',
      genero: 'Feminino',
      publico: 'Adulto',
      preco: 89.90,
      estoque: {'PP': 3, 'P': 6, 'M': 8, 'G': 5},
      imagemUrl: _img('1496747611176-843222e1e57c'),
      guiaMedidas: 'PP: busto 78-82 cm | P: busto 82-86 cm | M: busto 86-90 cm | G: busto 90-94 cm',
    ),
    _produto(
      nome: 'Regata Esportiva Feminina',
      descricao: 'Regata com tecido dry-fit de alta performance. '
          'Controle de umidade e proteção UV 50+.',
      composicao: '92% Poliéster, 8% Elastano',
      categoria: 'Blusas',
      genero: 'Feminino',
      publico: 'Adulto',
      preco: 34.90,
      estoque: {'PP': 5, 'P': 8, 'M': 10, 'G': 7, 'GG': 3},
      imagemUrl: _img('1503342217505-b0a15ec3261c'),
    ),
  ];

  final batch = _db.batch();
  for (final p in produtos) {
    batch.set(col.doc(), p);
  }
  await batch.commit();
}

Map<String, dynamic> _produto({
  required String nome,
  required String descricao,
  required String composicao,
  required String categoria,
  required String genero,
  required String publico,
  required double preco,
  required Map<String, int> estoque,
  required String imagemUrl,
  String guiaMedidas = '',
}) =>
    {
      'nome': nome,
      'descricao': descricao,
      'composicao': composicao,
      'guiaMedidas': guiaMedidas,
      'categoria': categoria,
      'genero': genero,
      'publico': publico,
      'preco': preco,
      'estoqueTamanhos': estoque,
      'imagemUrl': imagemUrl,
      'dataCadastro': FieldValue.serverTimestamp(),
    };

// ── Banners ───────────────────────────────────────────────────────────────────

Future<void> _seedBanners() async {
  final col = _db.collection('banners');
  if ((await col.limit(1).get()).docs.isNotEmpty) return;

  final banners = [
    {
      'tag': 'NOVIDADE',
      'headline': 'Nova Coleção\nOutono 2026',
      'tema': 'preto',
      'ordem': 0,
      'ativo': true,
    },
    {
      'tag': 'PROMOÇÃO',
      'headline': 'Até 40% OFF\nnos Selecionados',
      'tema': 'vermelho',
      'ordem': 1,
      'ativo': true,
    },
    {
      'tag': 'FRETE GRÁTIS',
      'headline': 'Compras acima\nde R\$ 150,00',
      'tema': 'azul',
      'ordem': 2,
      'ativo': true,
    },
    {
      'tag': 'EXCLUSIVO',
      'headline': 'Peças\nLimitadas',
      'tema': 'dourado',
      'ordem': 3,
      'ativo': true,
    },
    {
      'tag': 'SUSTENTÁVEL',
      'headline': 'Moda que\nRespeita o Planeta',
      'tema': 'verde',
      'ordem': 4,
      'ativo': true,
    },
  ];

  final batch = _db.batch();
  for (final b in banners) {
    batch.set(col.doc(), b);
  }
  await batch.commit();
}

// ── Cupons ────────────────────────────────────────────────────────────────────

Future<void> _seedCupons() async {
  final col = _db.collection('cupons');
  if ((await col.limit(1).get()).docs.isNotEmpty) return;

  final cupons = {
    'BEMVINDO10': {
      'codigo': 'BEMVINDO10',
      'desconto': 10.0,
      'descricao': 'Desconto de boas-vindas para novos clientes',
      'ativo': true,
      'dataCriacao': FieldValue.serverTimestamp(),
    },
    'VERAO20': {
      'codigo': 'VERAO20',
      'desconto': 20.0,
      'descricao': 'Promoção especial de verão',
      'ativo': true,
      'dataCriacao': FieldValue.serverTimestamp(),
    },
    'PROMO15': {
      'codigo': 'PROMO15',
      'desconto': 15.0,
      'descricao': 'Promoção relâmpago — válida por tempo limitado',
      'ativo': true,
      'dataCriacao': FieldValue.serverTimestamp(),
    },
    'VIP30': {
      'codigo': 'VIP30',
      'desconto': 30.0,
      'descricao': 'Desconto exclusivo para clientes VIP',
      'ativo': true,
      'dataCriacao': FieldValue.serverTimestamp(),
    },
  };

  final batch = _db.batch();
  for (final entry in cupons.entries) {
    batch.set(col.doc(entry.key), entry.value);
  }
  await batch.commit();
}
