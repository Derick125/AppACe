import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:carousel_slider_plus/carousel_slider_plus.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:shimmer/shimmer.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../controllers/product_controller.dart';
import '../../models/banner_ad.dart';
import '../../models/banner_model.dart';
import '../../models/produto.dart';
import '../../providers/banner_ads_provider.dart';
import '../../providers/banners_provider.dart';
import '../../providers/catalog_filter_provider.dart';
import '../../utils/app_theme.dart';
import '../product_details_view.dart';
import 'product_search_delegate.dart';

// ─────────────────────────────────────────────────────────────
//  Banners padrão (gradient) exibidos como fallback
// ─────────────────────────────────────────────────────────────

const _bannersDefault = [
  BannerPromo(id: '_1', tag: 'COLEÇÃO 2026', headline: 'Nova Coleção\nPrimavera / Verão', tema: 'preto', ordem: 0, ativo: true),
  BannerPromo(id: '_2', tag: 'PROMOÇÃO',     headline: 'Frete Grátis\nacima de R\$ 299',  tema: 'azul',  ordem: 1, ativo: true),
  BannerPromo(id: '_3', tag: 'CUPOM',        headline: '10% na 1ª compra\nCupom: PROMO10', tema: 'vermelho', ordem: 2, ativo: true),
];

// ─────────────────────────────────────────────────────────────
//  BannerCarousel — ponto de entrada
//  · Se houver BannerAds → carousel de imagens
//  · Caso contrário → carousel gradient (BannerPromo)
// ─────────────────────────────────────────────────────────────

class BannerCarousel extends ConsumerWidget {
  const BannerCarousel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final adsAsync = ref.watch(bannerAdsProvider);
    return adsAsync.when(
      loading: () => const _ShimmerBanner(),
      error: (_, _) => const _PromoTextCarousel(),
      data: (ads) => ads.isEmpty
          ? const _PromoTextCarousel()
          : _ImageBannerCarousel(banners: ads),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  Carousel de imagens (BannerAd)
// ─────────────────────────────────────────────────────────────

class _ImageBannerCarousel extends ConsumerStatefulWidget {
  final List<BannerAd> banners;
  const _ImageBannerCarousel({required this.banners});

  @override
  ConsumerState<_ImageBannerCarousel> createState() =>
      _ImageBannerCarouselState();
}

class _ImageBannerCarouselState extends ConsumerState<_ImageBannerCarousel> {
  int _current = 0;

  Future<void> _handleTap(BannerAd banner) async {
    switch (banner.actionType) {
      case 'categoria':
        ref.read(selectedCategoryProvider.notifier).state = banner.actionValue;

      case 'busca':
        if (!mounted) return;
        final produtos = ref.read(produtosProvider).valueOrNull ?? [];
        await showSearch(
          context: context,
          delegate: ProductSearchDelegate(produtos),
          query: banner.actionValue,
        );

      case 'produto':
        final lista = ref.read(produtosProvider).valueOrNull ?? [];
        Produto? produto;
        for (final p in lista) {
          if (p.id == banner.actionValue) {
            produto = p;
            break;
          }
        }
        if (produto != null && mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => ProductDetailsView(produto: produto!)),
          );
        }

      case 'url':
        final uri = Uri.tryParse(banner.actionValue);
        if (uri != null) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final banners = widget.banners;
    return Column(
      children: [
        CarouselSlider.builder(
          itemCount: banners.length,
          itemBuilder: (context, index, _) {
            final banner = banners[index];
            return GestureDetector(
              onTap: () => _handleTap(banner),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ClipRRect(
                  borderRadius: AppRadius.lgAll,
                  child: CachedNetworkImage(
                    imageUrl: banner.imageUrl,
                    fit: BoxFit.cover,
                    width: double.infinity,
                    placeholder: (_, _) => Shimmer.fromColors(
                      baseColor: Colors.grey.shade300,
                      highlightColor: Colors.grey.shade100,
                      child: Container(color: Colors.white),
                    ),
                    errorWidget: (_, _, _) => Container(
                      color: AppColors.surface,
                      child: const Center(
                        child: Icon(LucideIcons.imageOff,
                            size: 36, color: AppColors.textDisabled),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
          options: CarouselOptions(
            height: 150,
            autoPlay: true,
            autoPlayInterval: const Duration(seconds: 4),
            autoPlayAnimationDuration: const Duration(milliseconds: 600),
            autoPlayCurve: Curves.easeInOut,
            viewportFraction: 0.93,
            enlargeCenterPage: true,
            enlargeFactor: 0.06,
            onPageChanged: (index, _) => setState(() => _current = index),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            banners.length,
            (i) => AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: _current == i ? 20 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: _current == i ? AppColors.black : AppColors.border,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  Shimmer — exibido enquanto bannerAdsProvider carrega
// ─────────────────────────────────────────────────────────────

class _ShimmerBanner extends StatelessWidget {
  const _ShimmerBanner();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Shimmer.fromColors(
        baseColor: Colors.grey.shade300,
        highlightColor: Colors.grey.shade100,
        child: Container(
          height: 150,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: AppRadius.lgAll,
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  Carousel gradient (BannerPromo) — fallback quando sem imagens
// ─────────────────────────────────────────────────────────────

class _PromoTextCarousel extends ConsumerStatefulWidget {
  const _PromoTextCarousel();

  @override
  ConsumerState<_PromoTextCarousel> createState() =>
      _PromoTextCarouselState();
}

class _PromoTextCarouselState extends ConsumerState<_PromoTextCarousel> {
  late final PageController _controller;
  int _current = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _controller = PageController(viewportFraction: 0.92);
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted) return;
      final banners = ref.read(bannersProvider).valueOrNull;
      final count = (banners == null || banners.isEmpty)
          ? _bannersDefault.length
          : banners.length;
      if (count <= 1) return;
      final next = (_current + 1) % count;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bannersAsync = ref.watch(bannersProvider);
    final banners = bannersAsync.valueOrNull;
    final lista =
        (banners == null || banners.isEmpty) ? _bannersDefault : banners;

    return Column(
      children: [
        SizedBox(
          height: 130,
          child: ScrollConfiguration(
            behavior: ScrollConfiguration.of(context).copyWith(
              dragDevices: {
                PointerDeviceKind.touch,
                PointerDeviceKind.mouse,
              },
            ),
            child: PageView.builder(
              controller: _controller,
              itemCount: lista.length,
              physics: const PageScrollPhysics(),
              onPageChanged: (i) => setState(() => _current = i),
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: _GradientBannerCard(banner: lista[i]),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            lista.length,
            (i) => AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: _current == i ? 20 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: _current == i ? AppColors.black : AppColors.border,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _GradientBannerCard extends StatelessWidget {
  final BannerPromo banner;
  const _GradientBannerCard({required this.banner});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: banner.gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: AppRadius.lgAll,
      ),
      child: Stack(
        children: [
          Positioned(
            right: -24,
            bottom: -24,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
          ),
          Positioned(
            right: 32,
            top: -16,
            child: Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.04),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          banner.tag,
                          style: AppTextStyles.caption
                              .copyWith(color: Colors.white, letterSpacing: 1.4),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        banner.headline,
                        style: AppTextStyles.titleLarge
                            .copyWith(color: Colors.white, height: 1.3),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.base),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(banner.icone, color: Colors.white, size: 28),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
