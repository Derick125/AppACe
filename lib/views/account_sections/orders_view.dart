import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/order_controller.dart';
import '../../models/pedido.dart';

import 'order_details_view.dart';

class OrdersView extends ConsumerWidget {
  const OrdersView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentUserProvider);
    final isAdmin = userAsync.value?.isAdmin ?? false;
    
    final pedidosAsync = ref.watch(isAdmin ? todosPedidosProvider : userPedidosProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF7FAFD),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          isAdmin ? 'Gestão de Pedidos' : 'Meus Pedidos',
          style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.bold, fontSize: 20, color: Colors.black),
        ),
      ),
      body: pedidosAsync.when(
        data: (pedidos) {
          if (pedidos.isEmpty) return _buildEmpty(context, isAdmin);
          
          // Ordena por data (mais recente primeiro)
          final sortedPedidos = [...pedidos]..sort((a, b) => b.dataCriacao.compareTo(a.dataCriacao));
          
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: ListView.builder(
                padding: const EdgeInsets.all(24),
                itemCount: sortedPedidos.length,
                itemBuilder: (_, i) => _PedidoCard(pedido: sortedPedidos[i], isAdmin: isAdmin),
              ),
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator(color: Colors.black)),
        error: (e, _) => Center(child: Text('Erro ao carregar pedidos: $e')),
      ),
    );
  }

  Widget _buildEmpty(BuildContext context, bool isAdmin) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100, height: 100,
              decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: Colors.grey.shade200, width: 2)),
              child: Icon(isAdmin ? LucideIcons.clipboardList : LucideIcons.packageOpen, size: 48, color: Colors.grey),
            ),
            const SizedBox(height: 24),
            Text(
              isAdmin ? 'Nenhum pedido recebido' : 'Nenhum pedido ainda', 
              style: const TextStyle(fontFamily: 'Inter', fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF1A1A1A))
            ),
            const SizedBox(height: 8),
            Text(
              isAdmin 
                ? 'Os pedidos realizados pelos clientes aparecerão aqui assim que houver vendas.'
                : 'Você ainda não fez nenhuma compra. Explore o catálogo para ver as novidades.', 
              textAlign: TextAlign.center, 
              style: const TextStyle(fontFamily: 'Inter', fontSize: 15, color: Color(0xFF5F6368), height: 1.5)
            ),
            const SizedBox(height: 32),
            if (!isAdmin)
              OutlinedButton(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(foregroundColor: Colors.black, side: const BorderSide(color: Colors.black), padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                child: const Text('Ir ao Catálogo', style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w600)),
              ),
          ],
        ),
      ),
    );
  }

}

class _PedidoCard extends StatelessWidget {
  final Pedido pedido;
  final bool isAdmin;
  const _PedidoCard({required this.pedido, required this.isAdmin});

  Color get _statusColor {
    switch (pedido.status) {
      case 'confirmado': return const Color(0xFF1565C0);
      case 'em_preparo': return const Color(0xFFE65100);
      case 'enviado': return const Color(0xFF4527A0);
      case 'entregue': return const Color(0xFF2E7D32);
      case 'cancelado': return const Color(0xFFC62828);
      default: return const Color(0xFF5F6368);
    }
  }

  IconData get _statusIcon {
    switch (pedido.status) {
      case 'confirmado': return LucideIcons.checkCircle;
      case 'em_preparo': return LucideIcons.scissors;
      case 'enviado': return LucideIcons.truck;
      case 'entregue': return LucideIcons.packageCheck;
      case 'cancelado': return LucideIcons.xCircle;
      default: return LucideIcons.clock;
    }
  }

  @override
  Widget build(BuildContext context) {
    final dataFormatada = DateFormat('dd/MM/yyyy · HH:mm').format(pedido.dataCriacao);

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => OrderDetailsView(pedido: pedido)),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: Status + Data
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: BoxDecoration(
                color: _statusColor.withValues(alpha: 0.06),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(_statusIcon, size: 18, color: _statusColor),
                      const SizedBox(width: 8),
                      Text(pedido.statusLabel, style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.bold, color: _statusColor, fontSize: 13)),
                    ],
                  ),
                  Text(dataFormatada, style: const TextStyle(fontFamily: 'Inter', fontSize: 11, color: Color(0xFF5F6368))),
                ],
              ),
            ),
            
            // Informação do Cliente (Somente Admin)
            if (isAdmin)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Row(
                  children: [
                    const Icon(LucideIcons.user, size: 14, color: Color(0xFF5F6368)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Cliente: ${pedido.userNome.isNotEmpty ? pedido.userNome : 'Desconhecido'}',
                        style: const TextStyle(fontFamily: 'Inter', fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A)),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),

            // Itens resumidos
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ...pedido.itens.take(2).map((item) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        Container(
                          width: 48, height: 60,
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8)),
                          child: item.imagemUrl.isNotEmpty
                              ? CachedNetworkImage(imageUrl: item.imagemUrl, fit: BoxFit.cover)
                              : const Icon(LucideIcons.image, color: Colors.grey, size: 18),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item.produtoNome, style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w600, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
                              const SizedBox(height: 2),
                              Text('Tam: ${item.tamanho}  ·  Qtd: ${item.quantidade}', style: const TextStyle(fontFamily: 'Inter', fontSize: 12, color: Color(0xFF5F6368))),
                            ],
                          ),
                        ),
                      ],
                    ),
                  )),
                  if (pedido.itens.length > 2)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        '+ ${pedido.itens.length - 2} ${pedido.itens.length - 2 == 1 ? 'outro item' : 'outros itens'}',
                        style: const TextStyle(fontFamily: 'Inter', fontSize: 12, color: Color(0xFF5F6368), fontStyle: FontStyle.italic),
                      ),
                    ),
                  const Divider(height: 1),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total do Pedido', style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.bold, fontSize: 14)),
                      Text('R\$ ${pedido.total.toStringAsFixed(2).replaceAll('.', ',')}', style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF1A1A1A))),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

