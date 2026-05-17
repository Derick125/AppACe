import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/banner_model.dart';
import '../repositories/firebase_repository.dart';

final bannersProvider = StreamProvider<List<BannerPromo>>((ref) {
  return ref.watch(firebaseRepositoryProvider).getBanners();
});
