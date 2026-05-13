import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/produto.dart';

/// Tela de Detalhes do Produto.
/// 
/// Mostra informações expandidas de uma peça de roupa (tamanho, preço, foto ampliada).
/// Inclui a lógica para redirecionar o cliente para o WhatsApp com uma mensagem
/// pré-formatada demonstrando interesse no produto atual.
class ProductDetailsView extends StatelessWidget {
  final Produto produto;

  const ProductDetailsView({super.key, required this.produto});

  Future<void> _abrirWhatsApp(BuildContext context, Produto produto) async {
    final String mensagem = 'Olá, tenho interesse na peça ${produto.nome}.';
    // Coloque o número do WhatsApp da loja abaixo. Ex: https://wa.me/5599999999999?text=
    final Uri url = Uri.parse('https://wa.me/?text=${Uri.encodeComponent(mensagem)}');

    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Aplicativo WhatsApp não encontrado neste dispositivo.')),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Aplicativo WhatsApp não encontrado neste dispositivo.')),
        );
      }
    }
  }

  Widget _buildSizeChip(String label, bool isActive) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isActive ? Colors.black : Colors.grey.shade300,
          width: isActive ? 2.0 : 1.0,
        ),
        color: isActive ? Colors.black : Colors.white,
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 14,
          fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
          color: isActive ? Colors.white : Colors.black87,
        ),
      ),
    );
  }

  Widget _buildFeatureCard(IconData icon, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFF7FAFD),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Column(
          children: [
            Icon(icon, size: 28, color: Colors.black87),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7FAFD),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'William Modas',
          style: TextStyle(
            fontFamily: 'Inter',
            fontWeight: FontWeight.bold,
            fontSize: 22,
            color: Colors.black,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.shoppingBag, color: Colors.black),
            onPressed: () {},
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 24.0),
              child: AspectRatio(
                aspectRatio: 3 / 4,
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: const BoxDecoration(
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(32),
                      bottomRight: Radius.circular(32),
                    ),
                  ),
                  child: Hero(
                    tag: 'product_image_${produto.id}',
                    child: produto.imagemUrl.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: produto.imagemUrl,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(
                              color: Colors.grey.shade200,
                              child: const Center(child: CircularProgressIndicator()),
                            ),
                            errorWidget: (context, url, error) => Container(
                              color: Colors.grey.shade200,
                              child: const Icon(Icons.image_not_supported, size: 50, color: Colors.grey),
                            ),
                          )
                        : Container(
                            color: Colors.grey.shade300,
                            child: const Icon(Icons.image, size: 100, color: Colors.grey),
                          ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text(
                        'NEW ARRIVAL',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF5F6368),
                          letterSpacing: 1.2,
                        ),
                      ),
                      Text(
                        'R\$ ${produto.preco.toStringAsFixed(2).replaceAll('.', ',')}',
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    produto.nome,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).primaryColor,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    produto.descricao,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 16,
                      height: 1.5,
                      color: Color(0xFF5F6368),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'SELECT SIZE',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A1A1A),
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Renderizando o tamanho que está cadastrado no produto como o ativo
                  Wrap(
                    spacing: 12,
                    children: [
                      _buildSizeChip(produto.tamanho, true),
                      // Abaixo alguns exemplos de tamanhos inativos caso aplicável no futuro
                      // _buildSizeChip('M', false),
                      // _buildSizeChip('G', false),
                    ],
                  ),
                  const SizedBox(height: 32),
                  Row(
                    children: [
                      _buildFeatureCard(LucideIcons.truck, 'FREE SHIPPING\n3-5 Business Days'),
                      const SizedBox(width: 12),
                      _buildFeatureCard(LucideIcons.award, 'PREMIUM QUALITY\n100% Quality'),
                    ],
                  ),
                  const SizedBox(height: 80),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF7FAFD),
              border: Border(top: BorderSide(color: Colors.grey.shade200)),
            ),
            child: SafeArea(
              bottom: false,
              child: ElevatedButton.icon(
                onPressed: () => _abrirWhatsApp(context, produto),
                icon: const Icon(LucideIcons.messageSquare, color: Colors.white, size: 20),
                label: const Text(
                  'Comprar via WhatsApp',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF25D366),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ),
          // Fake bottom bar to match the layout
          BottomNavigationBar(
            currentIndex: 0,
            onTap: (index) => Navigator.pop(context),
            backgroundColor: const Color(0xFFF7FAFD),
            elevation: 0,
            selectedItemColor: const Color(0xFF5F6368),
            unselectedItemColor: const Color(0xFF5F6368),
            selectedLabelStyle: const TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.w500),
            unselectedLabelStyle: const TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.w500),
            type: BottomNavigationBarType.fixed,
            items: const [
              BottomNavigationBarItem(icon: Padding(padding: EdgeInsets.only(bottom: 4.0), child: Icon(LucideIcons.layoutGrid)), label: 'Catalog'),
              BottomNavigationBarItem(icon: Padding(padding: EdgeInsets.only(bottom: 4.0), child: Icon(LucideIcons.user)), label: 'Account'),
              BottomNavigationBarItem(icon: Padding(padding: EdgeInsets.only(bottom: 4.0), child: Icon(LucideIcons.settings)), label: 'Admin'),
            ],
          ),
        ],
      ),
    );
  }
}
