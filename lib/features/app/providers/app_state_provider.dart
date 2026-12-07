import 'dart:async';
import 'dart:convert';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../../core/constants/cache_keys.dart';
import '../../../core/models/site.dart';
import '../../../core/utils/db.dart';
import '../../../core/utils/vee.dart';
import '../models/app_state.dart';

part 'app_state_provider.g.dart';

@riverpod
class AppStateNotifier extends _$AppStateNotifier {
  @override
  Future<AppState> build() async {
    final imageSize = DB().get<int>(CacheKeys.imgSize) ?? 3;
    var sites = Vee.cachedSites();
    var catalogWallpaper = Vee.catalogWallpaperUrl();

    if (sites.isEmpty) {
      // 未添加线路时进入空状态，由根级门禁引导用户去「资源线路」。
      if (!Vee.hasSelectedLine) {
        return AppState(
          siteList: const [],
          snackBarMessage: '',
          imageSize: imageSize,
        );
      }
      final catalog = await Vee.loadSelectedLineCatalog();
      sites = catalog.sites;
      catalogWallpaper = catalog.wallpaperUrl;
      if (sites.isEmpty) throw Exception('线路中没有可用站源');

      sites = [
        sites.first.copyWith(isHomeSite: true, enabled: true),
        ...sites.skip(1).map((s) => s.copyWith(enabled: true)),
      ];
      await Vee.saveSites(
        CacheKeys.allSites,
        sites,
        wallpaperUrl: catalogWallpaper,
      );
      await _bindCatalogLine(sites);
      unawaited(
        DB().save<int>(
          CacheKeys.lastSiteUpdateAt,
          DateTime.now().millisecondsSinceEpoch,
        ),
      );
    }

    sites = _ensureHomeSite(sites);

    return AppState(
      siteList: _visibleSites(sites),
      snackBarMessage: '',
      imageSize: imageSize,
      catalogWallpaperUrl: catalogWallpaper,
    );
  }

  /// 管理页：缓存中全部站源（含 JSON 标记为 private 的站源）
  List<Site> managedSites() => Vee.cachedSites();

  /// 更改主页站源
  void changeHomeSite(Site newSite) {
    final currentState = state.value;
    if (currentState == null) return;

    final cached = Vee.cachedSites();
    if (cached.isEmpty) return;

    var allSites = cached
        .map((site) => site.copyWith(isHomeSite: site.key == newSite.key))
        .toList();

    // 设为主页时强制启用
    allSites = allSites
        .map((s) => s.key == newSite.key ? s.copyWith(enabled: true) : s)
        .toList();

    Vee.saveSites(CacheKeys.allSites, allSites);
    _rememberResolvedHome(allSites);
    state = AsyncValue.data(
      currentState.copyWith(siteList: _visibleSites(allSites)),
    );
  }

  /// 切换线路前调用，把当前缓存里的主页记到这条线路上。
  Future<void> rememberHomeForLine(String lineKey) async {
    if (lineKey.isEmpty) return;
    final home = Vee.cachedSites().where((site) => site.isHomeSite).firstOrNull;
    if (home != null) await _rememberHome(lineKey, home.key);
    await DB().save<String>(CacheKeys.catalogLine, lineKey);
  }

  /// 切换站源启用状态
  void setSiteEnabled(String key, bool enabled) {
    final currentState = state.value;
    if (currentState == null) return;

    final cached = Vee.cachedSites();
    if (cached.isEmpty) return;

    var allSites = List<Site>.of(cached);
    allSites = allSites
        .map((s) => s.key == key ? s.copyWith(enabled: enabled) : s)
        .toList();

    // 关掉主页站源时，把主页落到下一个已启用站源
    final home = allSites.where((s) => s.isHomeSite).firstOrNull;
    if (home != null && !home.enabled) {
      final next = allSites.where((s) => s.enabled).firstOrNull;
      if (next != null) {
        allSites = allSites
            .map((s) => s.copyWith(isHomeSite: s.key == next.key))
            .toList();
      }
    }

    // 至少保留一个启用站源
    if (!allSites.any((s) => s.enabled)) {
      allSites = [
        allSites.first.copyWith(enabled: true, isHomeSite: true),
        ...allSites.skip(1).map((s) => s.copyWith(isHomeSite: false)),
      ];
    }

    Vee.saveSites(CacheKeys.allSites, allSites);
    _rememberResolvedHome(allSites);
    state = AsyncValue.data(
      currentState.copyWith(siteList: _visibleSites(allSites)),
    );
  }

  /// 设置封面大小
  void setImgSize(int size) {
    state = AsyncValue.data(state.value!.copyWith(imageSize: size));
    DB().save<int>(CacheKeys.imgSize, size);
  }

  /// 拉取当前线路。启用状态按站源 key 保留，主页只恢复这一条线路自己的选择。
  Future<void> saveNewSiteList() async {
    // 门禁页未 watch 本 provider 时，首次选线路会撞上 AsyncLoading，需等 build 完成。
    final currentState = state.asData?.value ?? await future;

    if (!Vee.hasSelectedLine) {
      await Vee.saveSites(CacheKeys.allSites, const [], wallpaperUrl: '');
      state = AsyncValue.data(
        currentState.copyWith(
          siteList: const [],
          catalogWallpaperUrl: '',
        ),
      );
      return;
    }

    final catalog = await Vee.loadSelectedLineCatalog();
    final sitesNew = catalog.sites;
    if (sitesNew.isEmpty) {
      throw Exception('线路中没有可用站源');
    }

    final targetLine = DB().get<String>(CacheKeys.resourceLine) ?? '';
    final catalogLine = DB().get<String>(CacheKeys.catalogLine) ?? '';
    final cached = Vee.cachedSites();
    final sameLine = catalogLine.isEmpty || catalogLine == targetLine;
    if (catalogLine.isNotEmpty && catalogLine != targetLine) {
      final previousHome = cached.where((site) => site.isHomeSite).firstOrNull;
      if (previousHome != null) {
        await _rememberHome(catalogLine, previousHome.key);
      }
    }

    final oldByKey = {for (final site in cached) site.key: site};

    var merged = sitesNew.map((site) {
      final old = oldByKey[site.key];
      if (old == null) {
        return site.copyWith(enabled: true, isHomeSite: false);
      }
      return site.copyWith(enabled: old.enabled, isHomeSite: false);
    }).toList();

    var homeKey = _rememberedHome(targetLine);
    if ((homeKey == null || homeKey.isEmpty) && sameLine) {
      homeKey = cached.where((site) => site.isHomeSite).firstOrNull?.key;
    }
    if (homeKey != null && merged.any((site) => site.key == homeKey)) {
      merged = merged
          .map(
            (site) => site.copyWith(
              isHomeSite: site.key == homeKey,
              enabled: site.key == homeKey ? true : site.enabled,
            ),
          )
          .toList();
    }

    merged = _ensureHomeSite(merged);

    await Vee.saveSites(
      CacheKeys.allSites,
      merged,
      wallpaperUrl: catalog.wallpaperUrl,
    );
    await _bindCatalogLine(merged);
    unawaited(
      DB().save<int>(
        CacheKeys.lastSiteUpdateAt,
        DateTime.now().millisecondsSinceEpoch,
      ),
    );

    state = AsyncValue.data(
      currentState.copyWith(
        siteList: _visibleSites(merged),
        catalogWallpaperUrl: catalog.wallpaperUrl,
      ),
    );
  }

  /// 每天首次打开时静默更新线路；当天内已更新过则跳过。
  Future<bool> maybeAutoUpdateSites() async {
    if (!Vee.hasSelectedLine) return false;

    final last = DB().get<int>(CacheKeys.lastSiteUpdateAt) ?? 0;
    if (last > 0) {
      final lastAt = DateTime.fromMillisecondsSinceEpoch(last);
      final now = DateTime.now();
      if (lastAt.year == now.year &&
          lastAt.month == now.month &&
          lastAt.day == now.day) {
        return false;
      }
    }

    await saveNewSiteList();
    return true;
  }

  Future<void> _bindCatalogLine(List<Site> sites) async {
    final line = DB().get<String>(CacheKeys.resourceLine) ?? '';
    if (line.isEmpty) return;
    await DB().save<String>(CacheKeys.catalogLine, line);
    final home = sites.where((site) => site.isHomeSite).firstOrNull;
    if (home != null) await _rememberHome(line, home.key);
  }

  void _rememberResolvedHome(List<Site> sites) {
    final line = DB().get<String>(CacheKeys.resourceLine) ?? '';
    final home = sites.where((site) => site.isHomeSite).firstOrNull;
    if (line.isEmpty || home == null) return;
    unawaited(_rememberHome(line, home.key));
    unawaited(DB().save<String>(CacheKeys.catalogLine, line));
  }

  Map<String, String> _homeMap() {
    final raw = DB().get<String>(CacheKeys.homeSiteByLine);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      return {
        for (final entry in decoded.entries)
          if (entry.value != null) '${entry.key}': '${entry.value}',
      };
    } catch (_) {
      return {};
    }
  }

  String? _rememberedHome(String lineKey) {
    if (lineKey.isEmpty) return null;
    return _homeMap()[lineKey];
  }

  Future<void> _rememberHome(String lineKey, String siteKey) async {
    if (lineKey.isEmpty || siteKey.isEmpty) return;
    final map = _homeMap();
    if (map[lineKey] == siteKey) return;
    map[lineKey] = siteKey;
    await DB().save<String>(CacheKeys.homeSiteByLine, jsonEncode(map));
  }

  List<Site> _visibleSites(List<Site> all) {
    if (all.isEmpty) return all;
    final filtered = all.where((s) => s.enabled).toList();
    if (filtered.isEmpty) {
      return [all.first.copyWith(enabled: true, isHomeSite: true)];
    }
    return _ensureHomeSite(filtered);
  }

  List<Site> _ensureHomeSite(List<Site> sites) {
    if (sites.isEmpty) return sites;
    final enabled = sites.where((s) => s.enabled).toList();
    final pool = enabled.isNotEmpty ? enabled : sites;
    final home = pool.where((s) => s.isHomeSite).firstOrNull;
    if (home != null) {
      return sites
          .map((s) => s.copyWith(isHomeSite: s.key == home.key))
          .toList();
    }
    final firstKey = pool.first.key;
    return sites.map((s) => s.copyWith(isHomeSite: s.key == firstKey)).toList();
  }
}
