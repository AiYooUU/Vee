import 'package:flutter/material.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:vee/core/constants/cache_keys.dart';
import 'package:vee/core/themes/brand.dart';
import 'package:vee/core/utils/db.dart';

part 'brand_seed_provider.g.dart';

@riverpod
class BrandSeed extends _$BrandSeed {
  @override
  Color build() {
    final raw = DB().get<int>(CacheKeys.brandSeed);
    return VeeBrand.seedFromArgb(raw);
  }

  Future<void> setSeed(Color color) async {
    state = color;
    await DB().save<int>(CacheKeys.brandSeed, color.toARGB32());
  }
}
