/// Turns the grouped `css` object into the flat keys [CssConfig] already reads.
///
/// Old lines stay valid. A grouped document may also set the same flat key;
/// the grouped value wins.
///
/// ```json
/// {
///   "list": {
///     "categoryUrl": "{base}/vodshow/{id}--------{page}---/",
///     "item": "ul.vodlist li",
///     "thumb": "a.vodlist__thumb",
///     "year": ".year",
///     "score": ".score"
///   },
///   "search": { "url": "{base}/search/{wd}" },
///   "detail": {
///     "ready": ".playlist",
///     "content": ".sketch",
///     "actor": ".actor",
///     "year": ".year",
///     "playlist": { "mode": "panelsWithHeading", "panel": ".playlist", "link": "a" }
///   },
///   "play": { "iframe": "iframe", "mediaHint": "/media/" }
/// }
/// ```
Map<String, dynamic> flattenCssConfig(Map<String, dynamic> json) {
  final flat = Map<String, dynamic>.from(json);
  final list = _map(json['list']);
  final search = _map(json['search']);
  final detail = _map(json['detail']);
  final play = _map(json['play']);

  void take(Map<String, dynamic>? group, String from, String to) {
    if (group == null || !group.containsKey(from)) return;
    flat[to] = group[from];
  }

  take(list, 'categoryUrl', 'categoryUrl');
  take(list, 'categoryFirstUrl', 'categoryFirstUrl');
  take(list, 'homeUrl', 'homeUrl');
  take(list, 'item', 'listItem');
  take(list, 'thumb', 'thumb');
  take(list, 'link', 'link');
  take(list, 'title', 'titleSelector');
  take(list, 'pic', 'picSelector');
  take(list, 'picAttr', 'picAttr');
  take(list, 'picDecrypt', 'picDecrypt');
  take(list, 'picDecryptKey', 'picDecryptKey');
  take(list, 'picDecryptIv', 'picDecryptIv');
  take(list, 'year', 'yearSelector');
  take(list, 'defaults', 'videoDefaults');
  take(list, 'key', 'keyAttr');
  take(list, 'score', 'rating');
  take(list, 'scoreFromThumb', 'ratingFromThumb');
  take(list, 'status', 'status');

  take(search, 'url', 'searchUrl');
  take(search, 'pageUrl', 'searchPageUrl');
  take(search, 'item', 'searchListItem');
  take(search, 'pagination', 'searchPagination');
  take(search, 'pageLinks', 'searchPageLinks');
  take(search, 'lastPageLink', 'searchLastPageLink');
  take(search, 'maxPages', 'searchMaxPages');
  take(search, 'api', 'searchApi');
  take(search, 'input', 'searchInput');
  take(search, 'submit', 'searchSubmit');

  take(detail, 'ready', 'detailReady');
  take(detail, 'playlist', 'playlist');
  take(detail, 'iframe', 'playIframe');
  take(detail, 'followLinks', 'detailFollowLinks');
  take(detail, 'followPrefer', 'detailFollowPrefer');
  take(detail, 'followSkip', 'detailFollowSkip');

  take(play, 'action', 'playAction');
  take(play, 'referer', 'playReferer');
  take(play, 'mediaHint', 'mediaHint');
  take(play, 'iframe', 'playIframe');
  take(play, 'categoryButton', 'categoryButton');
  take(play, 'pageButton', 'pageButton');
  take(play, 'openTarget', 'openTarget');
  take(play, 'playButton', 'playButton');

  final meta = <String, dynamic>{
    ...?_map(flat['meta']),
  };
  void metaFrom(Map<String, dynamic>? group, String key) {
    if (group == null || group[key] == null) return;
    meta[key] = group[key];
  }

  metaFrom(detail, 'content');
  metaFrom(detail, 'actor');
  metaFrom(detail, 'director');
  metaFrom(detail, 'year');
  metaFrom(detail, 'area');
  metaFrom(detail, 'score');
  if (meta.isNotEmpty) flat['meta'] = meta;

  flat.remove('list');
  flat.remove('search');
  flat.remove('detail');
  flat.remove('play');
  return flat;
}

Map<String, dynamic>? _map(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return Map<String, dynamic>.from(value);
  return null;
}
