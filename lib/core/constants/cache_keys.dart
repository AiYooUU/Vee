class CacheKeys {
  /// 站源列表(全部)
  static const String allSites = 'allSites';

  /// 开启隐私模式后，在进入历史/收藏前是否需要设备验证（可选）
  static const String protectPrivateLists = 'protectPrivateLists';

  /// 品牌主题色 ARGB（int）
  static const String brandSeed = 'brandSeed';

  /// 移动端全局背景图网络地址；空则使用主题底色
  static const String wallpaperUrl = 'wallpaperUrl';

  /// 我的页头像：profile / profile1 / profile2
  static const String profileAvatar = 'profileAvatar';

  /// 图片大小
  static const String imgSize = 'imgSize';

  /// 首页封面是否瀑布流（默认固定网格）
  static const String homeWaterfall = 'homeWaterfall';

  /// 使用历史
  static const String useHistory = 'useHistory';

  /// 使用结果
  static const String useImageResult = 'imageSearchResult';

  /// 自动播放
  static const String autoPlay = 'autoPlay';

  /// 跳过广告
  static const String skipAd = 'skipAd';

  /// 观看历史
  static const String watchHistory = 'watchHisory';

  /// 画中画
  static const String picInPic = 'picInPic';

  /// 视频解码模式：auto / hardware / software
  static const String videoDecodeMode = 'videoDecodeMode';

  /// 下载任务列表
  static const String downloadTasks = 'download_tasks';

  /// 搜索历史
  static const String searchHistories = 'searchHistories';

  /// 收藏列表
  static const String favorites = 'favorites';

  /// 片头跳过时长（毫秒），完整 key = 前缀 + site.key + '_' + vodId
  static const String introSkipPrefix = 'introSkip_';

  /// 上次线路更新时间（毫秒时间戳）；用于每天自动拉取一次
  static const String lastSiteUpdateAt = 'lastSiteUpdateAt';

  /// 当前选用的资源线路 key：line / line1 / line2 / custom:id
  static const String resourceLine = 'resourceLine';

  /// 当前 `sites.json` 属于哪一条线路
  static const String catalogLine = 'catalogLine';

  /// 每条线路各自的主页站源 key，JSON 对象
  static const String homeSiteByLine = 'homeSiteByLine';

  /// 自定义资源线路列表（每项为一条 JSON）
  static const String customResourceLines = 'customResourceLines';

  /// 弹幕总开关
  static const String danmakuEnabled = 'danmakuEnabled';

  /// 弹幕 API 根地址（含 token）
  static const String danmakuApiUrl = 'danmakuApiUrl';

  /// 弹幕显示区域：p25 / p50 / p75 / p100（旧值 half / full 仍可读取）
  static const String danmakuArea = 'danmakuArea';

  /// 弹幕滚动速度：slow / standard / fast
  static const String danmakuSpeed = 'danmakuSpeed';

  /// 弹幕字体大小
  static const String danmakuFontSize = 'danmakuFontSize';

  /// 弹幕字体最小值
  static const String danmakuFontSizeMin = 'danmakuFontSizeMin';

  /// 已确认不再弹出的通知指纹（标题+内容）
  static const String noticeDismissedFingerprint = 'noticeDismissedFingerprint';

  /// 已经看过「私密记录」说明
  static const String privateListExplained = 'privateListExplained';

  /// 同步用设备 id。Android 优先使用 ANDROID_ID，重装后仍能对上云端记录。
  static const String deviceId = 'deviceId';

  /// 上次成功同步的本地时间（毫秒）
  static const String lastSyncAt = 'lastSyncAt';

  /// 是否已经有过一次成功同步。没有基线时只合并新增，避免第一次把单边删除扩散出去。
  static const String syncBaseline = 'syncBaseline';

  /// 上次成功上传后服务端返回的更新时间
  static const String syncBaseUpdatedAt = 'syncBaseUpdatedAt';

  /// 上次成功同步时的观看历史 key
  static const String syncHistoryKeys = 'syncHistoryKeys';

  /// 上次成功同步时的收藏 key
  static const String syncFavoriteKeys = 'syncFavoriteKeys';

  /// 界面模式：auto / tv / phone
  static const String uiMode = 'uiMode';

  /// 电视端毛玻璃效果，弱盒子可关闭
  static const String tvGlass = 'tvGlass';

  /// TMDB 剧照 / Logo 持久化缓存（按片名 + 年份）
  static const String tmdbArtworkCache = 'tmdbArtworkCache';
}
