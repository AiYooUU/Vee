import 'dart:async';
import 'dart:convert';
import 'package:vee/core/constants/cache_keys.dart';
import 'package:vee/core/models/favorite.dart';
import 'package:vee/core/utils/db.dart';
import 'package:vee/features/favorite/models/favorite_state.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'favorite_provider.g.dart';

@riverpod
class FavoriteNotifier extends _$FavoriteNotifier {
  @override
  Future<FavoriteState> build() async {
    try {
      final cacheFavorites = DB().get<List<String>>(CacheKeys.favorites) ?? [];
      if (cacheFavorites.isEmpty) {
        return const FavoriteState(favorites: [], cacheFavorites: []);
      }

      var favorites = cacheFavorites
          .map((favorite) {
            try {
              final encodeFavorite = DB().get<String>(favorite);
              if (encodeFavorite == null || encodeFavorite.isEmpty) return null;
              return Favorite.fromJson(jsonDecode(encodeFavorite));
            } catch (_) {
              return null;
            }
          })
          .whereType<Favorite>()
          .toList();

      return FavoriteState(
        favorites: favorites,
        cacheFavorites: cacheFavorites,
      );
    } catch (e) {
      return const FavoriteState(favorites: [], cacheFavorites: []);
    }
  }

  /// 删除选中历史记录（含封面缓存）
  Future<void> deleteFavorite(Favorite item) async {
    final currentState = state.value;
    if (currentState == null) return;

    try {
      final key = '${item.site.key}_${item.video.vodId}';

      final newFavorites = List<Favorite>.from(currentState.favorites)
        ..remove(item);

      final newCacheFavorites = List<String>.from(currentState.cacheFavorites)
        ..remove(key);

      state = AsyncValue.data(
        currentState.copyWith(
          favorites: newFavorites,
          cacheFavorites: newCacheFavorites,
        ),
      );

      unawaited(DB().remove(key));
      unawaited(DB().save(CacheKeys.favorites, newCacheFavorites));
    } catch (_) {}
  }

  Future<void> deleteFavorites(List<Favorite> items) async {
    final currentState = state.value;
    if (currentState == null || items.isEmpty) return;

    final newFavorites = List<Favorite>.from(currentState.favorites);
    final newCacheFavorites = List<String>.from(currentState.cacheFavorites);

    for (final item in items) {
      final key = '${item.site.key}_${item.video.vodId}';
      newFavorites.removeWhere(
        (favorite) => '${favorite.site.key}_${favorite.video.vodId}' == key,
      );
      newCacheFavorites.remove(key);
      unawaited(DB().remove(key));
    }

    state = AsyncValue.data(
      currentState.copyWith(
        favorites: newFavorites,
        cacheFavorites: newCacheFavorites,
      ),
    );

    unawaited(DB().save(CacheKeys.favorites, newCacheFavorites));
  }

  Future<void> deleteAllFavorites() async {
    final currentState = state.value;
    if (currentState == null) return;

    final newFavorites = <Favorite>[];
    final newCacheFavorites = List<String>.from(currentState.cacheFavorites);

    for (final item in currentState.favorites) {
      final key = '${item.site.key}_${item.video.vodId}';

      unawaited(DB().remove(key));
      newCacheFavorites.remove(key);
    }

    state = AsyncValue.data(
      currentState.copyWith(
        favorites: newFavorites,
        cacheFavorites: newCacheFavorites,
      ),
    );

    unawaited(DB().save(CacheKeys.favorites, newCacheFavorites));
  }
}
