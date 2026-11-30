# Android / iOS 上的抓取和站源配置

只覆盖手机两端。桌面端如果以后要共用这套代码，WebView 池和目录位置不用再分叉。

## 抓取

服务端渲染的列表和搜索先走 HTTP。拿到 HTML 之后，用站点配置里的 CSS 或 XPath 在 Dart 里解析（`CssBase.parseListHtml`）。以 `/`、`./` 或 `xpath:` 开头的按 XPath，其余按 CSS。

WebView 不再生成一套 `querySelector` 脚本。页面需要执行脚本时，等节点出现，取出 `documentElement.outerHTML`，交给同一份解析。WebView 只留下三件事：

- `clickCard`：页面没有详情链接，要点分类、卡片和播放
- 拦截 `.m3u8` 或其他媒体地址
- 验证页。403 / 429 / 503 且正文像验证码或 Cloudflare 时，不把这一页当成空列表，改由 WebView 打开

选择器写错会抛出 `CssSelectorException`（首页能看到站名和选择器）。页面里确实没有卡片才是空列表。离开分类、搜索或播放页时用 `SpiderCancelToken` 取消还没开始的下一次抓取；已经打开的 WebView 会在当前步骤结束后停下来。

每个站源固定一个 User-Agent。这个 UA 在 WebView 里拿到的 Cookie 记在 `catalog/browser_profiles.json`，下次 HTTP 和 WebView 都带上。池子在换站时会清掉 WebView 里的 Cookie，再装回这一站自己的。

选择器和播放规则不按站名分支，差异来自站源 JSON。两处例外：`key` 为 `douban` 时分类是内置的；站源名称或 `key` 去掉空格和横线后包含 `avhub` 时，搜索会丢掉标题里没有关键词的条目。

## 配置

当前线路的站源（含启用、主页）在应用支持目录。主页另外按线路记下：切换后只恢复这一条线路自己的主页，不会沿用上一条线路的选择。启用状态仍按站源 `key` 合并。

`catalog/sites.json`

格式是 `{ "schema": 1, "sites": [ ... ] }`。启动时如果这个文件还不存在，会从旧的 SharedPreferences `allSites` 搬过来，然后删掉那条偏好。

自定义线路的索引在 `catalog/custom_lines.json`。本地 JSON 副本在 `catalog/lines/`。原来的 SharedPreferences 列表同样只搬一次。

写入是串行的。连续改启用状态或主页时，后一次保存不会被前一次的落盘盖掉。磁盘写入失败时，内存里仍保留刚才的修改，下一次保存会再写。

远程或本地线路 JSON：

- 整份文件的 `schema` 大于 1 时拒绝整份线路，提示更新 App
- 某一条站源的 `schema` 更大、`playlist.mode` 不认识，或 JSON 对不上 `Site` 时，跳过这一条，其余照常使用
- 全部站源都无法解析时，这一份线路视为无效

冷启动仍然先读本地文件。只有本地没有站源，或用户更新线路、到期自动更新时，才拉网络。

## 相关代码

- `lib/core/spiders/spiders/css_base.dart`
- `lib/core/spiders/headless_browser_pool.dart`
- `lib/core/spiders/site_browser_profile.dart`
- `lib/core/utils/site_catalog_store.dart`
- `lib/core/utils/resource_lines.dart`
- `lib/core/models/css_config.dart`
