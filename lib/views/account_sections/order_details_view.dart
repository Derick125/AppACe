import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../controllers/auth_controller.dart';
import '../../models/pedido.dart';
import '../../repositories/firebase_repository.dart';

class OrderDetailsView extends ConsumerWidget {
  final Pedido pedido;
  const OrderDetailsView({super.key, required this.pedido});

  Color _getStatusColor(String status) {
    switch (status) {
      case 'confirmado': return const Color(0xFF1565C0);
      case 'em_preparo': return const Color(0xFFE65100);
      case 'enviado': return const Color(0xFF4527A0);
      case 'entregue': return const Color(0xFF2E7D32);
      case 'cancelado': return const Color(0xFFC62828);
      default: return const Color(0xFF5F6368);
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'confirmado': return LucideIcons.checkCircle;
      case 'em_preparo': return LucideIcons.scissors;
      case 'enviado': return LucideIcons.truck;
      case 'entregue': return LucideIcons.packageCheck;
      case 'cancelado': return LucideIcons.xCircle;
      default: return LucideIcons.clock;
    }
  }

  void _mostrarSeletorDeStatus(BuildContext context, WidgetRef ref, Pedido p) {
    final statuses = [
      ('pendente', 'Aguardando', LucideIcons.clock, const Color(0xFF5F6368)),
      ('confirmado', 'Confirmado', LucideIcons.checkCircle, const Color(0xFF1565C0)),
      ('em_preparo', 'Em Preparo', LucideIcons.scissors, const Color(0xFFE65100)),
      ('enviado', 'Enviado', LucideIcons.truck, const Color(0xFF4527A0)),
      ('entregue', 'Entregue', LucideIcons.packageCheck, const Color(0xFF2E7D32)),
      ('cancelado', 'Cancelado', LucideIcons.xCircle, const Color(0xFFC62828)),
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Alterar Status do Pedido',
              style: TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              'Pedido #${p.id.substring(0, 5).toUpperCase()}',
              style: const TextStyle(fontFamily: 'Inter', fontSize: 13, color: Color(0xFF5F6368)),
            ),
            const SizedBox(height: 16),
            ...statuses.map((s) {
              final (value, label, icon, color) = s;
              final isSelected = p.status == value;
              return ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 0, vertical: 2),
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: color, size: 18),
                ),
                title: Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    color: isSelected ? color : const Color(0xFF1A1A1A),
                    fontSize: 14,
                  ),
                ),
                trailing: isSelected
                    ? Icon(LucideIcons.check, color: color, size: 18)
                    : null,
                onTap: () async {
                  Navigator.pop(ctx);
                  await ref.read(firebaseRepositoryProvider).atualizarStatusPedido(p.id, value);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Status atualizado para: $label'),
                        behavior: SnackBarBehavior.floating,
                        backgroundColor: color,
                      ),
                    );
                  }
                },
              );
            }),
          ],
        ),
      ),
    ),
  );
}

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAdmin = ref.watch(currentUserProvider).value?.isAdmin ?? false;
    final statusColor = _getStatusColor(pedido.status);
    final statusIcon = _getStatusIcon(pedido.status);
    final dataFormatada = DateFormat('dd/MM/yyyy · HH:mm').format(pedido.dataCriacao);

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
          'Pedido #${pedido.id.substring(0, 5).toUpperCase()}',
          style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black),
        ),
        actions: [
          if (isAdmin)
            IconButton(
              icon: const Icon(LucideIcons.refreshCw, color: Colors.black),
              tooltip: 'Alterar Status',
              onPressed: () => _mostrarSeletorDeStatus(context, ref, pedido),
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Card de Status
                GestureDetector(
                  onTap: isAdmin ? () => _mostrarSeletorDeStatus(context, ref, pedido) : null,
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: statusColor.withValues(alpha: 0.2)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle),
                          child: Icon(statusIcon, color: Colors.white, size: 24),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                pedido.statusLabel,
                                style: TextStyle(fontFamily: 'Inter', fontSize: 18, fontWeight: FontWeight.bold, color: statusColor),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Criado em $dataFormatada',
                                style: TextStyle(fontFamily: 'Inter', fontSize: 13, color: statusColor.withValues(alpha: 0.8)),
                              ),
                            ],
                          ),
                        ),
                        if (isAdmin)
                          Icon(LucideIcons.chevronRight, color: statusColor.withValues(alpha: 0.6), size: 20),
                      ],
                    ),
                  ),
                ),

                // Informação do Cliente (apenas admin)
                if (isAdmin) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(LucideIcons.user, size: 18, color: Color(0xFF5F6368)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                pedido.userNome.isNotEmpty ? pedido.userNome : 'Cliente',
                                style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                              Text(
                                pedido.userEmail,
                                style: const TextStyle(fontFamily: 'Inter', fontSize: 12, color: Color(0xFF5F6368)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 32),

                // Itens do Pedido
                const Text(
                  'ITENS DO PEDIDO',
                  style: TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF5F6368), letterSpacing: 1.1),
                ),
                const SizedBox(height: 16),
                ...pedido.itens.map((item) => _buildItemTile(item)),

                const Divider(height: 40),

                // Resumo de Valores
                const Text(
                  'RESUMO',
                  style: TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF5F6368), letterSpacing: 1.1),
                ),
                const SizedBox(height: 16),
                _buildPriceRow('Subtotal', pedido.total),
                _buildPriceRow('Entrega', 0.0, isFree: true),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total', style: TextStyle(fontFamily: 'Inter', fontSize: 20, fontWeight: FontWeight.bold)),
                    Text(
                      'R\$ ${pedido.total.toStringAsFixed(2).replaceAll('.', ',')}',
                      style: const TextStyle(fontFamily: 'Inter', fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1A1A1A)),
                    ),
                  ],
                ),

                if (pedido.observacoes.isNotEmpty) ...[
                  const Divider(height: 40),
                  const Text(
                    'OBSERVAÇÕES',
                    style: TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF5F6368), letterSpacing: 1.1),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    pedido.observacoes,
                    style: const TextStyle(fontFamily: 'Inter', fontSize: 14, color: Color(0xFF1A1A1A)),
                  ),
                ],

                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),

      // Botão flutuante de alterar status (admin)
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: () => _mostrarSeletorDeStatus(context, ref, pedido),
              backgroundColor: Colors.black,
              icon: const Icon(LucideIcons.refreshCw, color: Colors.white, size: 18),
              label: const Text(
                'Alterar Status',
                style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.bold, color: Colors.white),
              ),
            )
          : null,
    );
  }

  Widget _buildItemTile(PedidoItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 80,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(8),
            ),
            child: item.imagemUrl.isNotEmpty
                ? CachedNetworkImage(imageUrl: item.imagemUrl, fit: BoxFit.cover)
                : const Icon(LucideIcons.image, color: Colors.grey),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.produtoNome,
                  style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.bold, fontSize: 14),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  'Tamanho: ${item.tamanho}  ·  Qtd: ${item.quantidade}',
                  style: const TextStyle(fontFamily: 'Inter', fontSize: 12, color: Color(0xFF5F6368)),
                ),
                const SizedBox(height: 4),
                Text(
                  'R\$ ${item.precoUnitario.toStringAsFixed(2).replaceAll('.', ',')} cada',
                  style: const TextStyle(fontFamily: 'Inter', fontSize: 12, color: Color(0xFF5F6368)),
                ),
              ],
            ),
          ),
          Text(
            'R\$ ${item.subtotal.toStringAsFixed(2).replaceAll('.', ',')}',
            style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.bold, fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _buildPriceRow(String label, double value, {bool isFree = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontFamily: 'Inter', fontSize: 14, color: Color(0xFF5F6368))),
          Text(
            isFree ? 'Grátis' : 'R\$ ${value.toStringAsFixed(2).replaceAll('.', ',')}',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              fontWeight: isFree ? FontWeight.bold : FontWeight.normal,
              color: isFree ? const Color(0xFF2E7D32) : const Color(0xFF1A1A1A),
            ),
          ),
        ],
      ),
    );
  }
}
