import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/utils/catalog_paths.dart';
import 'package:vee/core/utils/db.dart';
import 'package:vee/core/utils/site_catalog_store.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('sites move out of preferences into the catalog file', () async {
    final root = await Directory.systemTemp.createTemp('nm_catalog');
    addTearDown(() async {
      CatalogPaths.debugRoot = null;
      if (await root.exists()) await root.delete(recursive: true);
    });
    CatalogPaths.debugRoot = root;

    const raw = {
      'key': 'demo',
      'name': '演示',
      'api': 'a',
      'url': 'b',
      'spare': 'c',
      'isUsing': 1,
      'catnml': <Map<String, String>>[],
      'catPrivate': <Map<String, String>>[],
      'skipAd': '',
      'playUrl': '',
      'spider': 'Cms',
      'private': false,
    };
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({
          'allSites': <String>[jsonEncode(raw)],
        });
    await DB().init();
    await SiteCatalogStore.instance.init();

    expect(SiteCatalogStore.instance.read().single.key, 'demo');
    expect(DB().get<List<String>>('allSites'), isNull);

    await SiteCatalogStore.instance.save([
      Site.fromJson(raw).copyWith(name: '改过'),
    ]);
    final saved = jsonDecode(
      await File('${root.path}/catalog/sites.json').readAsString(),
    );
    expect(saved['schema'], 1);
    expect(saved['sites'][0]['name'], '改过');
  });
}
