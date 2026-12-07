# Vee·映

Vee·映 借鉴TVBOX理念，基于 Flutter 构建的跨端视频聚合播放器(TV/手机)。应用本身**不内置任何资源线路或站源**，只提供站源解析（CMS 接口、网页 CSS 选择器 / WebView 爬虫）与播放能力；看什么内容完全由用户自行添加的线路决定。功能不断完善中...

## 功能

- 用户自定义资源线路：来源可以是站源 JSON 地址或本机 JSON 文件，可添加多条、改名、删除并随时切换。
- 聚合站源首页、分类浏览和视频搜索，支持图文或文字搜索结果。
- 通过站源规则解析详情、播放线路和分集；网页站源使用通用 Css 引擎（CSS Selector + 可选 WebView），无需为单个网站编写代码。
- 播放器支持弹幕、播放控制、画中画、解码模式选择及 DLNA 投屏。
- 管理观看历史、收藏和下载任务。已下载的 HLS 可转为 MP4：优先原样封装，音轨无法直接封装时只重编码音频。批量转换在「已下载」页右上角，单集转换在每条任务上。
- 设置里可切换深浅模式。主题色可选预设，也可以用调色板自定义。
- 移动端沉浸背景：支持全局网络壁纸 + 毛玻璃面板（底栏、分类条、设置卡片、播放详情等风格统一）；电视端单独可控毛玻璃。
- 站源管理：调整启用状态与主页站源，可手动或定期更新线路。
- 私密分流：站源 JSON 标记 `private` 后，其观看历史与收藏自动进入私密页；可在设置中开启「私密列表保护」（进入前验证指纹或锁屏）。
- 可选：自建后端（请求中转、云同步、远程去广告）、弹幕服务、更新检查与远程通知，全部通过构建配置开启。

## 界面截图(部分)

- 手机

<img src="./assets/shot/mobile/home.jpg" alt="首页" width="200"/><img src="./assets/shot/mobile/play.jpg" alt="播放" width="200"/><img src="./assets/shot/mobile/favorite.jpg" alt="收藏" width="200"/><br>
<img src="./assets/shot/mobile/history.jpg" alt="历史" width="200"/><img src="./assets/shot/mobile/search.jpg" alt="搜索" width="200"/><img src="./assets/shot/mobile/user.jpg" alt="用户" width="200"/>

- TV

![首页](./assets/shot/tv/home.png)

![播放](./assets/shot/tv/detail.png)

![搜索](./assets/shot/tv/search.png)

![设置](./assets/shot/tv/setting.png)

## 环境要求

- Flutter SDK（Dart SDK 版本需符合 [`pubspec.yaml`](pubspec.yaml) 中的声明）。
- Android Studio / Android SDK；运行 iOS 工程需要 macOS 与 Xcode。

## 开始使用

```shell
flutter pub get
flutter run
```

不带任何配置也能运行，此时自建后端、云同步、默认弹幕源、更新检查、远程通知和豆瓣热榜都处于关闭状态。

### 构建配置

复制 [`config/vee.example.json`](config/vee.example.json) 为 `config/vee.json`（已被 `.gitignore` 忽略），填写需要的值，然后：

```shell
flutter run --dart-define-from-file=config/vee.json
flutter build apk --release --dart-define-from-file=config/vee.json
```

| 键 | 作用 |
| --- | --- |
| `VEE_BACKEND_URL` / `VEE_BACKEND_API_KEY` | 自建 Vee 后端，用于请求中转、云同步、远程去广告 |
| `VEE_DANMAKU_API_URL` | 默认 [danmu_api](docs/CentOS7部署danmu_api.md) 地址，用户可在设置中覆盖 |
| `VEE_APP_UPDATE_URL` | 版本更新 JSON |
| `VEE_NOTICE_URL` | 远程通知 JSON |
| `VEE_DOUBAN_API_KEY` | 豆瓣热榜接口 key |
| `VEE_GUIDE_URL` | 首次引导页和「资源线路」页的「设置教程」外链；留空则不显示该按钮 |

所有值均可留空，留空的功能自动关闭。

## 资源线路与站源

首次启动若尚未选择线路，会进入全屏引导页并前往「资源线路」添加。线路来源可以是 HTTP(S) 站源地址，或本机 JSON 文件（保存时会校验并在应用目录保留副本）。JSON 支持 `{ "sites": [...] }` 或站源数组。

选中线路后会立即拉取站源列表。切换或更新线路时，启用状态按站源 `key` 保留；主页按线路单独记住，不会把上一条线路的主页带到下一条。打开「定期更新线路」后会按间隔自动刷新当前线路。

线路 JSON 根级字段：

- `schema`：配置版本；高于客户端支持的版本时拒绝读取。
- `wallpaper`（可选，也兼容 `wallpaperUrl`）：该线路的默认全局背景图网络地址。留空或不写则不使用线路壁纸。图片加载失败时不显示背景。
- `sites`：站源数组。

移动端背景图优先级：**设置里的自定义背景图片 > 线路 JSON 的 `wallpaper` > 无背景（主题底色）**。在设置 → 外观 → 背景图片中填写网络地址即可覆盖线路默认；清空后回退到线路默认或主题底色。

站源常用字段：

- `spider`：`Cms`（苹果 CMS JSON 接口）或 `Css`（网页站源）。
- `private`：标记为私密站源（历史/收藏进入私密页，站源本身正常显示）；`catPrivate` 为附加私密分类列表。
- `portal` / `portalProbe`：域名发布页（Base64）与存活探测关键字，主域名失效时自动寻找新域名。

示例：

```json
{
  "schema": 1,
  "wallpaper": "https://example.com/bg.jpg",
  "sites": [ ]
}
```

### Css 站源

网页站源使用 `spider: "Css"`，由 `css` 配置提供 CSS 选择器、分类、搜索（含 JSON 搜索接口）、封面提取与解密、详情页跟随链接和播放规则。历史曾称 Xpath；选择器实际是 CSS Selector。

- [Css Spider 配置指南](docs/css_base_spider.md)
- [站源配置样例](docs/css_sites.sample.json)

## 项目结构

```text
lib/
  core/       配置、模型、网络、Spider 与基础工具
  features/   首页、搜索、播放、历史、收藏、投屏、下载和用户设置
  shared/     共享主题、状态及通用组件
packages/     随仓库维护的第三方包（含补丁说明）
docs/         Spider 文档、站源样例和部署说明
config/       构建配置样例
assets/       图片、图标和动画资源
```

## 开发说明

项目使用 Riverpod 管理状态，并以 Freezed、JSON Serializable 和 Riverpod Generator 生成部分代码。修改模型、注解或 provider 后运行：

```shell
dart run build_runner build
flutter analyze
flutter test
```

## 免责声明

本项目仅提供通用的视频解析与播放工具，不内置、不提供、不托管任何影视内容或资源线路。用户添加的线路及其内容由用户自行负责，请遵守所在地区的法律法规及相关网站的使用条款。

## 许可证

本项目基于 [GPL-3.0](LICENSE) 发布。

MP4 转封装使用 [ffmpeg_kit_flutter_new_min](https://pub.dev/packages/ffmpeg_kit_flutter_new_min)（LGPL-3.0）随应用提供的 FFmpeg；发布应用时请同时遵守其许可证要求。

## 待验证
因为没有ios设备，ios无法验证，暂不提供。🤜感兴趣的朋友可以自己修改。