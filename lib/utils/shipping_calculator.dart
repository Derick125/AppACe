/// Calcula o frete para entrega local baseado no bairro de destino.
/// Cobre apenas os bairros da cidade atendida pela loja.
class ShippingCalculator {
  static const List<String> bairrosPermitidos = [
    'Centro',
    'José Aurélio Câmara',
    'Monteiro de Morais',
    'Antônio Cisnando (inclui Vila União e Vila São Damiano)',
    'Vila São Damiano',
    'Vila União',
    'Conjunto Habitacional (Setor de expansão urbana)',
    'Bairro Maravilha',
    'Bairro Jardim Norte',
    'Bairro Planalto Sabonet',
  ];

  /// Retorna o valor do frete baseado no bairro selecionado.
  static double calcularFrete(String bairro) {
    switch (bairro) {
      case 'Centro':
        return 5.0;
      case 'José Aurélio Câmara':
        return 8.0;
      case 'Monteiro de Morais':
        return 12.0;
      case 'Antônio Cisnando (inclui Vila União e Vila São Damiano)':
        return 15.0;
      case 'Vila São Damiano':
        return 14.0;
      case 'Vila União':
        return 14.0;
      case 'Conjunto Habitacional (Setor de expansão urbana)':
        return 20.0;
      case 'Bairro Maravilha':
        return 10.0;
      case 'Bairro Jardim Norte':
        return 18.0;
      case 'Bairro Planalto Sabonet':
        return 25.0;
      default:
        return 15.0; // Bairro fora da lista — valor intermediário como fallback
    }
  }
}
