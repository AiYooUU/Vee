import 'package:flutter/material.dart';
import 'package:vee/core/models/play_url.dart';
import 'package:vee/features/app/screens/app_page.dart';
import 'package:vee/features/cast/screens/cast_page.dart';
import 'package:vee/features/download/screens/download_manager_page.dart';
import 'package:vee/features/download/screens/download_select_page.dart';
import 'package:vee/features/favorite/screens/favorite_page.dart';
import 'package:vee/features/history/screens/history_page.dart';
import 'package:vee/features/history/screens/private_history_page.dart';
import 'package:vee/features/play/screens/play_page.dart';
import 'package:vee/features/search/screens/result_page.dart';
import 'package:vee/features/user/screens/resource_line_page.dart';
import 'package:vee/features/user/screens/settings_page.dart';
import 'package:vee/features/user/screens/site_manage_page.dart';

/// 路由
class AppRoute {
  static const String app = '/';
  static const String setting = '/setting';
  static const String resourceLine = '/resourceLine';
  static const String siteManage = '/siteManage';
  static const String play = '/play';
  static const String history = '/history';
  static const String privateHistory = '/privateHistory';
  static const String result = '/result';
  static const String cast = '/cast';
  static const String downloadSelect = '/downloadSelect';
  static const String downloadManager = '/downloadManager';
  static const String favorite = '/favorite';
  static const String privateFavorite = '/privateFavorite';

  static Map<String, WidgetBuilder> get routes => {
    app: (context) => const AppPage(),
    setting: (context) => const SettingPage(),
    resourceLine: (context) => const ResourceLinePage(),
    siteManage: (context) => const SiteManagePage(),
    play: (context) {
      final map = ModalRoute.of(context)!.settings.arguments as Map;
      return PlayPage(
        site: map['site'],
        video: map['video'],
        videoIndex: map['videoIndex'],
        vendorName: map['vendorName'] as String?,
        vendorIndex: map['vendorIndex'] as int?,
        position: map['position'],
        fromHistory: map['fromHistory'],
        playUrlList: map['playUrlList'],
        playUrlMap: map['playUrlMap'],
      );
    },
    history: (context) => const HistoryPage(),
    privateHistory: (context) => const PrivateHistoryPage(),
    result: (context) {
      final map = ModalRoute.of(context)!.settings.arguments as Map;
      return ResultPage(sites: map['sites'], content: map['content']);
    },
    cast: (context) {
      final map = ModalRoute.of(context)!.settings.arguments as Map;
      return CastPage(
        site: map['site'],
        video: map['video'],
        playUrlList: map['playUrlList'],
        currentIndex: map['currentIndex'] as int? ?? 0,
        initialPosition: map['position'] as Duration?,
        playUrlMap: map['playUrlMap'] as Map<String, List<PlayUrl>>?,
      );
    },
    downloadSelect: (context) {
      final map = ModalRoute.of(context)!.settings.arguments as Map;
      return DownloadSelectPage(site: map['site'], video: map['video']);
    },
    downloadManager: (context) => const DownloadManagerPage(),
    favorite: (context) => const FavoritePage(),
    privateFavorite: (context) => const FavoritePage(isPrivate: true),
  };
}
