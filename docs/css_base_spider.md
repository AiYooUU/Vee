# Css Spider（sites.json 配置驱动）

同类网页站源统一使用 **`spider: "Css"`**，差异写在每个站源的 **`css`** 字段里。新增站源只改线路 JSON，不必为每个站写一个 Dart 类。

Android / iOS 上列表和线路在 Dart 里用同一份选择器解析，WebView 只负责渲染、点击和拦截媒体。结构说明见 [`android_ios_spider.md`](android_ios_spider.md)。

完整示例见 [`css_sites.sample.json`](css_sites.sample.json)，里面的站点都是虚构的，只用来演示每种配置形态。

> 名称是历史叫法。选择器默认是 **CSS**；以 `/`、`./`、`(` 或 `xpath:` 开头时按 **XPath** 解析。同一个站源里可以混用。

Vee 不内置任何线路或站源。线路由用户在「资源线路」里添加（远程 JSON 地址或本地 JSON 文件），内容由线路提供者负责。

---

## 用哪个 Spider

| 站源形态 | 用哪个 |
|----------|--------|
| 列表、详情都是普通 HTML | `Css` |
| 苹果 CMS `provide/vod` 接口，列表和播放地址都在 JSON 里 | `Cms` |
| 页面是按钮卡片、没有详情链接，要点分类再点卡片再点播放 | `Css`，`playAction` 设为 `clickCard` |
| 列表是 HTML，搜索是站点自己的 JSON 接口 | `Css` + `searchApi` |

---

## 站源字段

| 字段 | 说明 |
|------|------|
| `key` / `name` | 唯一键 / 显示名 |
| `api` / `url` / `spare` | base64，只编码 `|` 前面的第一段。Css 的 `{base}` 是解码后的站点根地址 |
| `catnml` | 普通分类，第一项是默认分类 |
| `catPrivate` | 私密/附加分类，与 `catnml` 同等对待；两者都有则拼接显示。**Cms 可省略两者**：都空时从 `?ac=list` 的 `class` 自动拉分类（`type_pid=0` 为一级，有子类时顶栏显示三角展开） |
| `private` | `true` 时该站源的观看历史和收藏进入私密页。站源本身仍在列表里，不隐藏 |
| `searchable` | 是否参与聚合搜索。省略时为 `false` |
| `allowProxy` | 直连失败时允许经自建后端转发（需要配置 `VEE_BACKEND_URL`）。省略时跟随 `private` |
| `wideCover` | 封面一行一张、按原始比例显示。省略时跟随 `private` |
| `coverReferer` | Cms 封面请求带源站 Referer。省略时跟随 `private` |
| `portal` | 发布页地址（base64 或明文）。当前域名失效时从发布页里找新域名，探测可用后写回本地 |
| `portalProbe` | 判断新域名可用的首页特征，字符串（逗号分隔）或数组。省略时只要求页面长度正常 |

`playUrl`：

| 值 | 何时用 |
|----|--------|
| `rule4` | Css。先抽线路，播放时再进页面拦 `.m3u8` |
| `rule2` | Cms，多线路用 `$$$` 分隔时取**第一组** |
| `rule0` | Cms，取**最后一组** |

---

## 选择器

页面级字段（`listItem`、`detailReady`、`playIframe`、`searchInput`）从整页查。卡片里的字段（`thumb`、`link`、`titleSelector`、`playlist.link`）从当前卡片或 panel 往下查。

| 写法 | 含义 |
|------|------|
| `.video-img-box`、`h3.title a` | CSS |
| `//div[contains(@class,"card")]` | XPath。写在卡片字段上时，只搜这张卡片里面 |
| `/html/body/div[2]/a` | 浏览器「复制 XPath」的绝对路径，只适合页面级字段 |
| `xpath://h3/a` | 显式标明是 XPath |

选择器要指向元素。不要以 `/@href` 或 `/text()` 结尾，链接和封面仍从元素属性上读。

## URL 模板

| 占位符 | 含义 |
|--------|------|
| `{base}` | 解码后的 api / spare，不带末尾斜杠 |
| `{id}` | 分类 id |
| `{page}` | 页码，从 1 开始 |
| `{-page}` | 第 1 页是空，第 2 页起是 `-2`、`-3` |
| `{/page}` | 第 1 页是空，第 2 页起是 `/2`、`/3` |
| `{wd}` | 搜索词（已编码） |

第 1 页和第 2 页路径不一样时，按这个顺序选模板：

1. 分类自己的 `url`（只用于第 1 页）、`pageUrl`（第 2 页及以后）
2. 分类 id 为 `/` 且页码为 1 时用 `homeUrl`
3. 站源的 `categoryFirstUrl`（只用于第 1 页）
4. 否则用 `categoryUrl`

第 2 页及以后如果模板里没有页码占位符，或者拼出来的地址和第 1 页相同，列表直接返回空，避免把第 1 页再显示一遍。

```json
{ "id": "new", "name": "新作", "url": "{base}/new", "pageUrl": "{base}/new/{page}" }
```

---

## 列表和封面

| 字段 | 说明 |
|------|------|
| `listItem` | 卡片根节点 |
| `searchListItem` | 搜索卡片；省略则用 `listItem` |
| `thumb` | 封面节点。可以和列表项是同一个节点 |
| `link` | 链接节点。省略则用 `thumb`。可以是列表项自己、子孙或最近的祖先 |
| `titleSelector` | 标题节点，取文本。省略时用链接 `title`、再用图片 `alt` |
| `picSelector` | 封面节点。省略则从链接上读 |
| `picAttr` | 优先读取的封面属性。写成 `/正则/` 时按属性名匹配，例如 `/^\w+-image-loader-url$/` |
| `picDecrypt` | 封面是 AES-CBC（无填充）加密的图片 |
| `picDecryptKey` / `picDecryptIv` | 解密用的 key（16/24/32 字节）和 iv（16 字节），UTF-8 文本。缺任一项时不解密 |
| `yearSelector` | 日期 / 年份节点，取文本 |
| `videoDefaults` | 展示字段缺省值：`typeName`、`vodArea`、`vodLang`、`vodScore`、`vodVendor`、`vodYear`。只填补空值、「不详」，以及评分 `0.0` |
| `keyAttr` | 卡片上的稳定键，例如 `data-media-key`（给 `clickCard` 用） |
| `rating` / `status` | 可选。没有 `rating`，或节点上读不到文字时，评分记为 `0.0` |
| `ratingFromThumb` | `true` 时评分相对链接节点 |

评分为空、`0` 或 `0.0` 时不展示：海报不显示评分角标（宽封面改显示站源名），播放页详情里这一项为「未知」。

封面取值顺序：`picAttr` → `data-original` → `data-src` → `z-image-loader-url` → `x-image-loader-url` → `src` → `style` 里的 `url(...)` → 卡片脚本里的 `loadBannerDirect('...')`。`blob:` 和 `data:` 会丢掉。

加密封面不阻塞列表：列表先返回，封面在卡片显示时才下载、在后台 isolate 解密并缓存到磁盘。下载到的本身已是图片时原样使用。

---

## 详情线路

| `playlist.mode` | 含义 |
|-----------------|------|
| `panelsWithHeading` | 每个 panel 里有标题和集数链接 |
| `tabsWithPanels` | tab 是线路名，panel 是集数 |
| `detailSelf` | 详情页就是播放页 |

| 字段 | 说明 |
|------|------|
| `panel` / `link` | 必填。`detailSelf` 可以填 `body` 和 `a` |
| `heading` | `panelsWithHeading` 的标题 |
| `tab` / `tabNameAttr` / `tabNameSelector` / `tabTargetAttr` | `tabsWithPanels` 的线路名与 panel 配对 |
| `detailReady` | 详情页就绪选择器 |
| `playIframe` | 播放器节点。页面上有这个节点，拦截会立刻开始 |
| `mediaHint` | 额外认的地址片段，例如 `/media/`。`.m3u8` 始终会认 |
| `playReferer` | 直链按 CDN 主机名选 Referer。`*` 匹配其余地址；值可写 `{origin}` / `{page}` / `{base}`；`-` 表示不带 |

详情页会先用 HTTP 直取，按顺序尝试：

1. `.series-episode-nav` 合集导航，每个链接是一集
2. 本页 `.dplayer` 的 `config` / `data-config`：读 `video.url` 和 `video.urls[]`，`urls[].name` 作为线路名，忽略 `pre_ads` / `post_ads`。`video.url` 若和 `urls[]` 里某一条是同一路径（忽略签名参数），不再额外显示成「播放」。其它来源里名为「播放」的线路，选集已被另一条具名线路覆盖时也会去掉
3. `detailFollowLinks`：本页没有播放器（合集、汇总页）时，跟进这些同域链接，把各页的 dplayer 合并成一个播放列表

| 字段 | 说明 |
|------|------|
| `detailFollowLinks` | 要跟进的链接选择器，例如 `.post-content a[href*="archives/"]` |
| `detailFollowPrefer` | 链接文本含该词的优先；有命中时忽略其它链接 |
| `detailFollowSkip` | 链接文本含该词的跳过 |

都没有结果时，再按 `playlist.mode` 在 WebView 里解析或嗅探。

---

## 搜索

### 页面搜索

| `searchPagination` | 需要 |
|--------------------|------|
| `linkHrefs` | `searchPageLinks`。不填则只取第一页 |
| `numberedPages` | `searchPageUrl`，建议再填 `searchLastPageLink`（末页链接或 `1/9` 文本） |

`searchMaxPages` 限制最多翻几页。找不到搜索地址时把 `searchable` 设为 `false`；`searchUrl` 仍要填，可以写 `{base}/`。

站源 `key` 或 `name` 去掉空格和横线后包含 `avhub` 时，聚合搜索只保留标题里包含关键词的条目（比较前会去掉空格和常见标点）。这一页一个都对不上时，不再翻该站的下一页。其它站源不做这层过滤；搜索页若把推荐和结果用同一套卡片吐出来，用 `searchListItem` 把结果区域圈出来。

### JSON 搜索接口（`searchApi`）

设置后搜索走站点的 JSON 接口，忽略上面的页面搜索字段。请求失败时依次换发布页刷新出的新域名、`spare` 再试。

| 字段 | 说明 |
|------|------|
| `url` | 接口地址：`{base}` `{wd}` `{page}` |
| `method` | `GET` 或 `POST`（默认） |
| `bodyType` | `form`（默认，x-www-form-urlencoded）、`multipart` 或 `json`。GET 时作为查询参数 |
| `body` | 请求字段，值里可用 `{wd}` `{page}` |
| `headers` | 额外请求头，值里可用 `{base}`。默认已带 `X-Requested-With`、`Origin`、`Referer` |
| `list` | 结果数组的路径，点号分隔，例如 `data.list` |
| `id` / `title` / `pic` / `year` / `content` | 每条结果里的字段路径。`pic` 可以是相对地址 |
| `totalPages` | 总页数路径；省略时只取第一页 |
| `detailUrl` | 详情页地址：`{base}` `{id}` |

### clickCard 站内搜索

| 字段 | 说明 |
|------|------|
| `searchInput` / `searchSubmit` | 输入框和提交按钮 |
| `searchListItem` | 只读搜索结果区域，避免混入推荐 |

---

## clickCard

没有详情链接的站点。列表阶段只读首页卡片，播放阶段把点击交给页面自己。

| 字段 | 说明 |
|------|------|
| `playAction` | `clickCard` |
| `homeUrl` | 打开的首页 |
| `categoryButton` | 分类按钮，`{id}` 会换成分类 id。id 为 `/` 或 `all` 时不点 |
| `pageButton` | 翻页按钮，文本必须等于页码 |
| `openTarget` | 卡片里真正能打开详情的节点 |
| `playButton` | 详情里的播放按钮；多步点击用 ` >> ` 分隔 |
| `keyAttr` | 用来在重新打开首页后找到同一张卡片 |
| `playlist.link` | 抽全集的分集按钮。没有分集时退回单条「播放」 |

---

## 相关代码

- `lib/core/models/site.dart` — 站源字段
- `lib/core/models/css_config.dart` — Css 配置和 URL 模板
- `lib/core/spiders/spiders/css_base.dart` — 列表、搜索、线路、播放
- `lib/core/models/video.dart` — 评分为 0 时不展示
- `lib/features/search/providers/result_provider.dart` — avhub 搜索结果按标题过滤
- `lib/core/spiders/headless_browser_pool.dart` — WebView 和媒体拦截
- `lib/core/spiders/spiders/cms.dart` — `provide/vod`
- `lib/core/utils/site_domain_resolver.dart` / `site_portal.dart` — 发布页与域名刷新
- `lib/core/utils/encrypted_cover.dart` — 加密封面
- `lib/core/utils/resource_lines.dart` — 线路读取与校验
- [`android_ios_spider.md`](android_ios_spider.md) — 解析流程和配置存放
