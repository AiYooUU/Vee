import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:vee/core/models/category.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/models/css_config.dart';
import 'package:vee/core/spiders/dom_selector.dart';
import 'package:vee/core/spiders/spiders/css_base.dart';

void main() {
  test('category and search urls drop a trailing slash on the base', () {
    final config = _config();
    const base = 'https://example.test/';
    final category = const Category(
      id: 'new',
      name: 'new',
      url: '{base}/new',
      pageUrl: '{base}/new/{page}',
    );

    expect(
      config.buildCategoryUrl(baseUrl: base, category: category, page: '1'),
      'https://example.test/new',
    );
    expect(
      config.buildCategoryUrl(baseUrl: base, category: category, page: '2'),
      'https://example.test/new/2',
    );
    expect(
      config.buildSearchUrl(baseUrl: base, keyword: 'ab'),
      'https://example.test/search/ab',
    );
    expect(
      config.buildSearchPageUrl(baseUrl: base, keyword: 'ab', page: 3),
      'https://example.test/search/ab/3',
    );
  });

  test('root-relative play links do not gain a double slash', () {
    expect(
      CssBase.pageUrl('https://example.test/', '/videos/9'),
      'https://example.test/videos/9',
    );
  });

  test('server-rendered cards keep the encrypted cover and skip ads', () {
    final videos = CssBase(
      _site(),
      _config(),
    ).videosFromHtml(_html, baseUrl: 'https://example.test/', forSearch: false);

    expect(videos, isNotNull);
    expect(videos, hasLength(1));
    final video = videos!.single;
    expect(video.vodName, 'Sample');
    expect(video.vodPic, 'https://cdn.example/a.jpg');
    expect(video.vodPlayUrl, 'https://example.test/videos/12345');
    expect(video.vodRemarks, '12:00');
    expect(video.vodId, 12345);
  });

  test('quoted loader urls and the renamed attribute still resolve', () {
    const html = '''
<div class="video-img-box">
  <a href="/videos/7"><img class="zximg" x-image-loader-url="`https://cdn.example/b.jpg`" src="/seo/default/b.jpg"></a>
  <h3 class="title"><a href="/videos/7">Quoted</a></h3>
</div>
''';
    final videos = CssBase(
      _site(),
      _config(),
    ).videosFromHtml(html, baseUrl: 'https://example.test', forSearch: false);
    expect(videos, isNotNull);
    expect(videos!.single.vodPic, 'https://cdn.example/b.jpg');
  });

  test('search keywords in a path are percent-encoded', () {
    expect(
      _config().buildSearchUrl(
        baseUrl: 'https://example.test/',
        keyword: 'AI 剧',
      ),
      'https://example.test/search/AI%20%E5%89%A7',
    );
  });

  test('picAttr as /regex/ matches loader attribute names', () {
    const html = '''
<a class="card" href="/archives/42/">
  <img q-image-loader-url="https://cdn.example/q.jpg" src="/placeholder.png">
  <h3>Regex</h3>
  <div class="date">2024-01-02</div>
</a>
''';
    final videos = CssBase(
      _site(),
      _config().copyWith(
        listItem: 'a.card',
        thumb: 'img',
        link: 'a.card',
        titleSelector: 'h3',
        picSelector: 'img',
        picAttr: r'/^\w+-image-loader-url$/',
        yearSelector: '.date',
        videoDefaults: const {'typeName': '短片', 'vodArea': '未知地区'},
      ),
    ).videosFromHtml(html, baseUrl: 'https://example.test/', forSearch: false);

    expect(videos, isNotNull);
    final video = videos!.single;
    expect(video.vodPic, 'https://cdn.example/q.jpg');
    expect(video.vodId, 42);
    expect(video.vodYear, '2024-01-02');
    expect(video.typeName, '短片');
    expect(video.vodArea, '未知地区');
    expect(video.vodLang, '不详');
  });

  test('dplayer urls[] names become line names', () {
    const html = '''
<div class="dplayer" config='{"video":{"urls":[{"name":"A","url":"https://v.example/1.m3u8"},{"name":"B","url":"https://v.example/2.m3u8"},{"name":"A","url":"https://v.example/3.m3u8"}]}}'></div>
''';
    final spider = CssBase(_site(), _config());
    expect(
      spider.playlistFromHtml(html, pageUrl: 'https://example.test/p/1/'),
      'A#https://v.example/1.m3u8'
      r'$$$'
      'A#https://v.example/3.m3u8'
      '|||'
      'B#https://v.example/2.m3u8',
    );
  });

  test('detailFollowLinks keeps same-host links and honours prefer/skip', () {
    const html = '''
<div class="content">
  <a href="/p/2/">第二篇</a>
  <a href="/p/3/">点击查看完整内容</a>
  <a href="https://other.example/p/4/">外站</a>
  <a href="/p/5/">转载请注明</a>
  <a href="/p/1/">自身</a>
</div>
''';
    final spider = CssBase(
      _site(),
      _config().copyWith(
        detailFollowLinks: '.content a[href]',
        detailFollowPrefer: '查看',
        detailFollowSkip: '转载',
      ),
    );
    expect(spider.followLinks(html, 'https://example.test/p/1/'), [
      'https://example.test/p/3/',
    ]);

    final noPrefer = CssBase(
      _site(),
      _config().copyWith(detailFollowLinks: '.content a[href]'),
    );
    expect(noPrefer.followLinks(html, 'https://example.test/p/1/'), [
      'https://example.test/p/2/',
      'https://example.test/p/3/',
      'https://example.test/p/5/',
    ]);
  });

  test('jsonPath walks maps and list indexes', () {
    final root = {
      'data': {
        'list': [
          {'title': 'x'},
        ],
        'total_page': 3,
      },
    };
    expect(CssBase.jsonPath(root, 'data.list.0.title'), 'x');
    expect(CssBase.jsonPath(root, 'data.total_page'), 3);
    expect(CssBase.jsonPath(root, 'data.missing.0'), isNull);
  });

  test('searchApi config parses from json', () {
    final base =
        jsonDecode(jsonEncode(_config().toJson())) as Map<String, dynamic>;
    final config = CssConfig.fromJson({
      ...base,
      'searchApi': {
        'url': '{base}/api/search',
        'bodyType': 'multipart',
        'body': {'word': '{wd}', 'page': '{page}'},
        'list': 'data.list',
        'pic': 'thumb',
        'totalPages': 'data.total_page',
        'detailUrl': '{base}/p/{id}/',
      },
    });
    expect(config.searchApi?.method, 'POST');
    expect(config.searchApi?.bodyType, 'multipart');
    expect(config.searchApi?.body, {'word': '{wd}', 'page': '{page}'});
  });

  test('a shorter landing path is not treated as the search page', () {
    final target = Uri.parse('https://example.test/search/AI');
    expect(
      CssBase.uriMatchesSearch(
        target,
        Uri.parse('https://example.test/search/AI'),
      ),
      isTrue,
    );
    expect(
      CssBase.uriMatchesSearch(
        target,
        Uri.parse('https://example.test/search/AI/2'),
      ),
      isTrue,
    );
    expect(
      CssBase.uriMatchesSearch(
        target,
        Uri.parse('https://other.test/search/AI'),
      ),
      isTrue,
    );
    expect(
      CssBase.uriMatchesSearch(
        target,
        Uri.parse('https://example.test/search'),
      ),
      isFalse,
    );
    expect(
      CssBase.uriMatchesSearch(target, Uri.parse('https://example.test/')),
      isFalse,
    );
  });

  test('detail playlists are read from html', () {
    final spider = CssBase(
      _site(),
      _config().copyWith(
        playlist: const PlaylistConfig(
          mode: PlaylistMode.panelsWithHeading,
          panel: '.panel',
          heading: 'h3',
          link: 'a',
        ),
      ),
    );

    expect(
      spider.playlistFromHtml(
        '<div class="panel"><h3>线路A</h3><a href="/play/1">1</a></div>',
        pageUrl: 'https://example.test/detail/9',
      ),
      '线路A#https://example.test/play/1',
    );
  });

  test('dplayer detailSelf playlist uses video.url not post_ads', () {
    const realA = 'https://op.example/videos5/realA/realA.m3u8?auth_key=1';
    const realB = 'https://op.example/videos5/realB/realB.m3u8?auth_key=2';
    const ad = 'https://op.example/videos5/adAd/adAd.m3u8?auth_key=9';
    final html =
        '''
<div class="dplayer" data-config='{"pre_ads":[],"post_ads":[{"type":"video","url":"$ad"}],"video":{"url":"$realA","type":"hls"}}'></div>
<div class="dplayer" data-config="{&quot;post_ads&quot;:[{&quot;url&quot;:&quot;$ad&quot;}],&quot;video&quot;:{&quot;url&quot;:&quot;$realB&quot;,&quot;type&quot;:&quot;hls&quot;}}"></div>
''';
    final spider = CssBase(
      _site(),
      _config().copyWith(
        playlist: const PlaylistConfig(
          mode: PlaylistMode.detailSelf,
          panel: 'body',
          link: 'a',
        ),
      ),
    );

    expect(
      spider.playlistFromHtml(html, pageUrl: 'https://cat.example/archives/1/'),
      '播放#$realA\$\$\$播放#$realB',
    );
  });

  test('series-episode-nav prefers full archive playlist over dplayer', () {
    const real = 'https://op.example/videos5/real/real.m3u8?auth_key=1';
    final html =
        '''
<section class="series-episode-nav">
  <a href="/archives/100/">EP01</a>
  <a href="/archives/101/">EP02</a>
  <a href="https://cat.example/archives/102/">EP03</a>
</section>
<div class="dplayer" data-config='{"video":{"url":"$real","type":"hls"}}'></div>
''';
    final spider = CssBase(
      _site(),
      _config().copyWith(
        playlist: const PlaylistConfig(
          mode: PlaylistMode.detailSelf,
          panel: 'body',
          link: 'a',
        ),
      ),
    );

    expect(
      spider.playlistFromHtml(
        html,
        pageUrl: 'https://cat.example/archives/199856/',
      ),
      'EP01#https://cat.example/archives/100/'
      r'$$$'
      'EP02#https://cat.example/archives/101/'
      r'$$$'
      'EP03#https://cat.example/archives/102/'
      r'$$$'
      '本集#https://cat.example/archives/199856/',
    );
  });

  test('search titles drop the 封面图片 alt suffix', () {
    const html = '''
<div class="search-item">
  <a href="/detail/128314.html" class="search-item-poster">
    <img src="https://cdn.example/a.jpg" alt="热血警探封面图片">
  </a>
  <div class="search-item-info">
    <a href="/detail/128314.html" class="search-item-title">热血警探</a>
  </div>
</div>
''';
    final videos = CssBase(
      _site(),
      _config().copyWith(
        listItem: '.vod-card',
        searchListItem: '.search-item',
        thumb: '.vod-cover, .search-item-poster',
        link: 'a[href*="/detail/"]',
        titleSelector: '.vod-title, .search-item-title',
        picSelector: 'img',
        picAttr: 'src',
      ),
    ).videosFromHtml(html, baseUrl: 'https://vod.example/', forSearch: true);

    expect(videos, isNotNull);
    expect(videos!.single.vodName, '热血警探');
    expect(videos.single.vodPic, 'https://cdn.example/a.jpg');
    expect(videos.single.vodPlayUrl, 'https://vod.example/detail/128314.html');
  });

  test('img alt fallback still strips trailing 封面图片', () {
    const html = '''
<div class="search-item">
  <a href="/detail/1.html" class="search-item-poster">
    <img src="https://cdn.example/b.jpg" alt="热血青春封面图片">
  </a>
</div>
''';
    final videos = CssBase(
      _site(),
      _config().copyWith(
        searchListItem: '.search-item',
        listItem: '.vod-card',
        thumb: '.search-item-poster',
        link: 'a[href*="/detail/"]',
        titleSelector: '.missing-title',
        picSelector: 'img',
        picAttr: 'src',
      ),
    ).videosFromHtml(html, baseUrl: 'https://vod.example/', forSearch: true);

    expect(videos, isNotNull);
    expect(videos!.single.vodName, '热血青春');
  });

  test('list covers come from loadBannerDirect', () {
    const html = '''
<article>
  <a href="/archives/199490/">
    <script>loadBannerDirect('https://pic.example/cover.jpeg', 'center');</script>
  </a>
  <h2 class="post-card-title">Sample Post</h2>
</article>
''';
    final videos = CssBase(
      _site(),
      _config().copyWith(
        listItem: 'article',
        thumb: 'a[href*="/archives/"]',
        link: 'a[href*="/archives/"]',
        titleSelector: '.post-card-title',
      ),
    ).videosFromHtml(html, baseUrl: 'https://blog.example/', forSearch: false);

    expect(videos, isNotNull);
    expect(videos!.single.vodName, 'Sample Post');
    expect(videos.single.vodPic, 'https://pic.example/cover.jpeg');
    expect(videos.single.vodPlayUrl, 'https://blog.example/archives/199490/');
  });

  test('xpath selectors stay inside each card', () {
    const html = '''
<div class="card"><a href="/videos/1">Alpha</a></div>
<div class="card"><a href="/videos/2">Beta</a></div>
''';
    final videos = CssBase(
      _site(),
      _config().copyWith(
        listItem: '//div[@class="card"]',
        thumb: '//a',
        link: 'xpath://a',
        titleSelector: '//a',
        picSelector: '',
        status: '',
      ),
    ).videosFromHtml(html, baseUrl: 'https://example.test/', forSearch: false);

    expect(videos, isNotNull);
    expect(videos!.map((v) => v.vodName), ['Alpha', 'Beta']);
    expect(videos.map((v) => v.vodPlayUrl), [
      'https://example.test/videos/1',
      'https://example.test/videos/2',
    ]);
  });

  test('an absolute xpath matches the copied browser path', () {
    const html = '''
<div class="card"><a href="/videos/9">Copied</a></div>
''';
    final videos = CssBase(
      _site(),
      _config().copyWith(
        listItem: '/html/body/div[@class="card"]',
        thumb: '//a',
        link: '//a',
        titleSelector: '//a',
        picSelector: '',
        status: '',
      ),
    ).videosFromHtml(html, baseUrl: 'https://example.test/', forSearch: false);

    expect(videos, isNotNull);
    expect(videos!.single.vodName, 'Copied');
    expect(videos.single.vodPlayUrl, 'https://example.test/videos/9');
  });

  test('xpath playlist and follow links use the same rules', () {
    final spider = CssBase(
      _site(),
      _config().copyWith(
        detailFollowLinks: '//a[contains(@href,"/archives/")]',
        playlist: const PlaylistConfig(
          mode: PlaylistMode.panelsWithHeading,
          panel: '//div[@class="panel"]',
          heading: '//h3',
          link: '//a',
        ),
      ),
    );

    expect(
      spider.playlistFromHtml('''
<div class="panel">
  <h3>线路A</h3>
  <a href="/play/1">1</a>
</div>
''', pageUrl: 'https://example.test/v'),
      '线路A#https://example.test/play/1',
    );
    expect(
      spider.followLinks('''
<a href="/archives/9">keep</a>
<a href="https://other.example/archives/1">drop</a>
''', 'https://blog.example/archives/1'),
      ['https://blog.example/archives/9'],
    );
  });

  test('a broken xpath is not an empty page', () {
    final parsed = CssBase(_site(), _config().copyWith(listItem: '//div['))
        .parseListHtml(
          '<div></div>',
          baseUrl: 'https://example.test',
          forSearch: false,
        );

    expect(parsed.status, CssListStatus.invalidSelector);
  });

  test('xpath is detected without treating css as xpath', () {
    expect(DomSelector.isXPath('//a'), isTrue);
    expect(DomSelector.isXPath('xpath:h3/a'), isTrue);
    expect(DomSelector.isXPath('h3.title a'), isFalse);
    expect(DomSelector.isXPath('a[href*="/videos/"]'), isFalse);
    final relative = DomSelector.jsAll('//a', root: 'card');
    expect(relative, contains('"//a"'));
    expect(relative, contains("'.' + p"));
    expect(DomSelector.jsAll('.card a'), contains('querySelectorAll'));
  });

  test('a broken list selector is not an empty page', () {
    final parsed = CssBase(_site(), _config().copyWith(listItem: 'div['))
        .parseListHtml(
          '<div></div>',
          baseUrl: 'https://example.test',
          forSearch: false,
        );

    expect(parsed.status, CssListStatus.invalidSelector);
  });

  test('challenge responses stay out of the list parser', () {
    expect(
      CssBase.looksLikeBrowserChallenge(403, '<html>Just a moment'),
      isTrue,
    );
    expect(CssBase.looksLikeBrowserChallenge(404, '<html>missing'), isFalse);
    expect(CssBase.looksLikeBrowserChallenge(200, 'captcha'), isFalse);
  });
}

CssConfig _config() {
  return const CssConfig(
    categoryUrl: '{base}/new',
    searchUrl: '{base}/search/{wd}',
    searchPageUrl: '{base}/search/{wd}/{page}',
    searchPagination: SearchPaginationMode.numberedPages,
    listItem: '.video-img-box',
    thumb: 'a[href*="/videos/"]',
    link: 'a[href*="/videos/"]',
    titleSelector: 'h3.title a',
    picSelector: 'img.zximg',
    picAttr: 'z-image-loader-url',
    picDecrypt: true,
    status: '.absolute-bottom-right .label',
    detailReady: 'video',
    playlist: PlaylistConfig(
      mode: PlaylistMode.detailSelf,
      panel: 'body',
      link: 'a',
    ),
  );
}

Site _site() {
  return Site(
    key: 'demo',
    name: 'demo',
    api: 'a',
    url: 'b',
    spare: 'c',
    isUsing: 1,
    catnml: const [],
    skipAd: '',
    playUrl: '',
    spider: 'Css',
    isPrivate: true,
    css: _config(),
  );
}

const _html = '''
<div class="video-img-box">
  <a href="/videos/12345">
    <img class="zximg" src="/seo/default/a.jpg" z-image-loader-url="https://cdn.example/a.jpg">
  </a>
  <h3 class="title"><a href="/videos/12345">Sample</a></h3>
  <div class="absolute-bottom-right"><span class="label">12:00</span></div>
</div>
<div class="video-img-box">
  <a href="https://ads.example/go">
    <img class="zximg" z-image-loader-url="https://cdn.example/ad.jpg">
  </a>
  <h3 class="title"><a href="https://ads.example/go">Ad</a></h3>
</div>
''';
