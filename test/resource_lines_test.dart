import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vee/core/models/custom_resource_line.dart';
import 'package:vee/core/utils/resource_lines.dart';

void main() {
  const site = {
    'key': 'demo',
    'name': '演示',
    'api': 'a',
    'url': 'b',
    'spare': 'c',
    'isUsing': 1,
    'catnml': [
      {'id': '1', 'name': '电影'},
    ],
    'catPrivate': <Map<String, String>>[],
    'skipAd': '',
    'playUrl': '',
    'spider': 'Css',
    'private': false,
  };

  test('decodes a sites object and skips disabled sites', () {
    final disabled = Map<String, Object>.from(site);
    disabled['key'] = 'off';
    disabled['isUsing'] = 0;
    final sites = ResourceLines.decodeSites({
      'sites': [site, disabled],
    });

    expect(sites.map((item) => item.key), ['demo']);
  });

  test('reads optional wallpaper from catalog root', () {
    final catalog = ResourceLines.decodeCatalog({
      'schema': 1,
      'wallpaper': ' https://cdn.example.com/bg.jpg ',
      'sites': [site],
    });
    expect(catalog.wallpaperUrl, 'https://cdn.example.com/bg.jpg');
    expect(catalog.sites.single.key, 'demo');

    final empty = ResourceLines.decodeCatalog({
      'sites': [site],
    });
    expect(empty.wallpaperUrl, isEmpty);
  });

  test('decodes a raw site array from text', () {
    final sites = ResourceLines.decodeSites(jsonEncode([site]));

    expect(sites.single.name, '演示');
  });

  test('skips one broken site and rejects a newer schema', () {
    final broken = Map<String, Object>.from(site);
    broken['key'] = 'broken';
    broken['css'] = {
      'categoryUrl': '{base}',
      'searchUrl': '{base}',
      'listItem': 'li',
      'thumb': 'a',
      'detailReady': 'body',
      'playlist': {'mode': 'not-a-mode', 'panel': 'div', 'link': 'a'},
    };
    final newer = Map<String, Object>.from(site);
    newer['key'] = 'future';
    newer['schema'] = 99;

    final sites = ResourceLines.decodeSites({
      'sites': [site, broken, newer],
    });
    expect(sites.map((item) => item.key), ['demo']);

    expect(
      () => ResourceLines.decodeSites({
        'schema': 2,
        'sites': [site],
      }),
      throwsA(isA<ResourceLineException>()),
    );
  });

  test('rejects json that is not a site list', () {
    expect(
      () => ResourceLines.decodeSites('{'),
      throwsA(isA<ResourceLineException>()),
    );
    expect(ResourceLines.decodeSites({'hello': 1}), isEmpty);
  });

  test('reads a local json file and falls back to the saved copy', () async {
    final dir = await Directory.systemTemp.createTemp('nm_line');
    addTearDown(() => dir.delete(recursive: true));

    final file = File('${dir.path}/sites.json');
    await file.writeAsString(
      jsonEncode({
        'sites': [site],
      }),
    );
    final direct = await ResourceLines.readSites(
      CustomResourceLine(
        id: '1',
        name: '本地',
        location: file.path,
        kind: CustomLineKind.local,
      ),
    );
    expect(direct.single.key, 'demo');

    final snapshot = File('${dir.path}/snap.json');
    await snapshot.writeAsString(
      jsonEncode({
        'sites': [site],
      }),
    );
    final fallback = await ResourceLines.readSites(
      CustomResourceLine(
        id: '1',
        name: '本地',
        location: '${dir.path}/missing.json',
        kind: CustomLineKind.local,
        snapshotPath: snapshot.path,
      ),
    );
    expect(fallback.single.key, 'demo');

    expect(
      () => ResourceLines.readSites(
        const CustomResourceLine(
          id: '1',
          name: '本地',
          location: 'Z:/missing-nevermore.json',
          kind: CustomLineKind.local,
        ),
      ),
      throwsA(isA<ResourceLineException>()),
    );
  });

  test('docs sample line decodes every site', () {
    final raw = File('docs/css_sites.sample.json').readAsStringSync();
    final sites = ResourceLines.decodeSites(raw);

    expect(sites, hasLength(5));
    final private = sites.singleWhere((s) => s.key == 'demo_private');
    expect(private.isPrivate, isTrue);
    expect(private.allowProxy, isTrue);
    expect(private.portalProbe, ['archives', 'post-card']);
    expect(private.css?.searchApi?.bodyType, 'multipart');
    expect(private.css?.detailFollowLinks, isNotEmpty);
  });

  test('accepts http urls and has no built-in lines', () {
    expect(ResourceLines.isHttpUrl('https://example.com/sites.json'), isTrue);
    expect(ResourceLines.isHttpUrl('ftp://example.com/sites.json'), isFalse);
    expect(ResourceLines.label('line'), '未选择线路');
    expect(ResourceLines.label(null), '未选择线路');
    expect(ResourceLines.normalizeKey('line'), '');
    expect(ResourceLines.isCustom('custom:12'), isTrue);
    expect(ResourceLines.isCustom('line'), isFalse);
    expect(
      () => ResourceLines.readSelected(null),
      throwsA(isA<ResourceLineException>()),
    );
  });
}
