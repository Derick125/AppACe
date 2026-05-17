import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../repositories/firebase_repository.dart';

/// Estado imutável do cupom aplicado ao carrinho.
class CouponState {
  final String code;
  final double discountPercent;
  final bool isApplied;
  final bool isLoading;
  final String? error;

  const CouponState({
    this.code = '',
    this.discountPercent = 0,
    this.isApplied = false,
    this.isLoading = false,
    this.error,
  });

  /// Calcula o valor do desconto sobre [total]. Retorna 0 se nenhum cupom aplicado.
  double discountAmount(double total) =>
      isApplied ? total * (discountPercent / 100) : 0;

  CouponState copyWith({
    String? code,
    double? discountPercent,
    bool? isApplied,
    bool? isLoading,
    bool clearError = false,
    String? error,
  }) =>
      CouponState(
        code: code ?? this.code,
        discountPercent: discountPercent ?? this.discountPercent,
        isApplied: isApplied ?? this.isApplied,
        isLoading: isLoading ?? this.isLoading,
        error: clearError ? null : error ?? this.error,
      );
}

/// Gerencia a validação e aplicação de cupons de desconto.
class CouponNotifier extends Notifier<CouponState> {
  @override
  CouponState build() => const CouponState();

  /// Valida o [code] no Firestore e aplica o desconto se ativo.
  /// Normaliza para maiúsculas antes da consulta — os documentos de cupom
  /// são salvos em uppercase no Firestore.
  Future<void> apply(String code) async {
    final trimmed = code.trim().toUpperCase();
    if (trimmed.isEmpty) return;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final data =
          await ref.read(firebaseRepositoryProvider).getCupon(trimmed);
      if (data != null && (data['ativo'] as bool? ?? false)) {
        state = CouponState(
          code: trimmed,
          discountPercent: (data['desconto'] as num).toDouble(),
          isApplied: true,
        );
      } else {
        state = const CouponState(error: 'Cupom inválido ou expirado.');
      }
    } catch (_) {
      state = const CouponState(
          error: 'Erro ao validar cupom. Tente novamente.');
    }
  }

  void remove() => state = const CouponState();
}

final couponProvider =
    NotifierProvider<CouponNotifier, CouponState>(CouponNotifier.new);
