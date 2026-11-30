import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:vee/core/models/favorite.dart';

part 'favorite_state.freezed.dart';

@freezed
abstract class FavoriteState with _$FavoriteState {
  const factory FavoriteState({
    @Default([]) List<Favorite> favorites,
    @Default([]) List<String> cacheFavorites,
  }) = _FavoriteState;
}
