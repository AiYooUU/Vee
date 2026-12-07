import 'dart:convert';
import 'dart:typed_data';

import 'package:encrypt/encrypt.dart' as enc;
import 'package:flutter_test/flutter_test.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/utils/encrypted_cover.dart';

void main() {
  test('legacy xpath site json loads as a Css site', () {
    final site = Site.fromJson({
      'key': 'avhub',
      'name': 'AVHUB',
      'api': 'a',
      'url': 'b',
      'spare': 'c',
      'isUsing': 1,
      'catnml': <Map<String, String>>[],
      'cato18': [
        {
          'id': 58,
          'name': 'AI短剧',
          'url': '{base}/theme/detail/58',
          'pageUrl': '{base}/theme/detail/58/update/{page}',
        },
      ],
      'skipAd': '',
      'playUrl': 'rule4',
      'spider': 'Xpath',
      'minion': true,
      'xpath': {
        'categoryUrl': '{base}/new',
        'searchUrl': '{base}/search/{wd}',
        'listItem': '.video-img-box',
        'thumb': 'a',
        'detailReady': 'video',
        'picDecrypt': true,
        'picAttr': 'z-image-loader-url',
        'playlist': {'mode': 'detailSelf', 'panel': 'body', 'link': 'a'},
      },
    });

    expect(site.spider, 'Css');
    expect(site.isPrivate, isTrue);
    expect(site.wideCover, isTrue);
    expect(site.catPrivate.single.id, '58');
    expect(site.catPrivate.single.url, '{base}/theme/detail/58');
    expect(site.css?.picDecrypt, isTrue);
    expect(site.css?.picAttr, 'z-image-loader-url');
  });

  test('no-padding AES cover decrypts back to an image', () {
    final key = enc.Key.fromUtf8('f5d965df75336270');
    final iv = enc.IV.fromUtf8('97b60394abc2fbe1');
    final plain = Uint8List(16);
    plain[0] = 0xff;
    plain[1] = 0xd8;
    plain[2] = 0xff;
    final encrypted = enc.Encrypter(
      enc.AES(key, mode: enc.AESMode.cbc, padding: null),
    ).encryptBytes(plain, iv: iv);

    final out = decryptCoverBytes(
      Uint8List.fromList(encrypted.bytes),
      key: Uint8List.fromList(utf8.encode('f5d965df75336270')),
      iv: Uint8List.fromList(utf8.encode('97b60394abc2fbe1')),
    );

    expect(out, isNotNull);
    expect(out!.first, 0xff);
    expect(out[1], 0xd8);
  });
}
