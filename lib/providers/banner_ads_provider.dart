import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/banner_ad.dart';
import '../repositories/firebase_repository.dart';

final bannerAdsProvider = StreamProvider<List<BannerAd>>((ref) =>
    ref.watch(firebaseRepositoryProvider).getBannerAds());
