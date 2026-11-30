import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:vee/core/utils/vee.dart';

void main() {
  test('decodeSiteUrl reads base64 and keeps only the first pipe segment', () {
    final encoded = base64.encode(utf8.encode('https://vod.example'));
    expect(Vee.decodeSiteUrl(encoded), 'https://vod.example');
    expect(Vee.decodeSiteUrl('$encoded|ignored'), 'https://vod.example');
    expect(Vee.decodeSiteUrl(''), isEmpty);
    expect(Vee.decodeSiteUrl(null), isEmpty);
  });

  test('encodeSiteUrl round-trips a plain url', () {
    const url = 'https://vod.example/path';
    expect(Vee.decodeSiteUrl(Vee.encodeSiteUrl(url)), url);
  });
}
