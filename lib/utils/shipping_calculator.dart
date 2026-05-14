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
    // TODO: Ajustar os valores de frete corretos para cada bairro
    // No momento, todos estão com um valor padrão de R$ 10.00
    if (bairro == 'Centro') return 10.0;
    
    // Qualquer bairro da lista que não tenha regra específica
    return 10.0;
  }
}
