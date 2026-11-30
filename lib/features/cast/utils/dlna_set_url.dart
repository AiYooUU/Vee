import 'dart:convert';

import 'package:dlna_dart/dlna.dart';

/// 兼容严格解析 SOAP 的 DLNA 设备（如当贝投屏）。
///
/// `dlna_dart` 默认把 DIDL-Lite 作为子节点塞进 `CurrentURIMetaData`，
/// 部分设备会报 XmlPullParserException / UPnPError 501。
/// 规范要求元数据为转义后的 XML 文本。
Future<String> dlnaSetUrl(
  DLNADevice device,
  String url, {
  String title = '',
}) {
  final safeUrl = htmlEncode(url);
  final safeTitle = htmlEncode(title.isEmpty ? url : title);
  final didl =
      '<DIDL-Lite xmlns="urn:schemas-upnp-org:metadata-1-0/DIDL-Lite/" '
      'xmlns:dc="http://purl.org/dc/elements/1.1/" '
      'xmlns:upnp="urn:schemas-upnp-org:metadata-1-0/upnp/">'
      '<item id="0" parentID="-1" restricted="1">'
      '<dc:title>$safeTitle</dc:title>'
      '<upnp:class>object.item.videoItem</upnp:class>'
      '<res protocolInfo="http-get:*:*:*">$safeUrl</res>'
      '</item></DIDL-Lite>';
  final meta = htmlEncode(didl);
  final soap =
      '<?xml version="1.0" encoding="utf-8" standalone="yes"?>'
      '<s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/" '
      's:encodingStyle="http://schemas.xmlsoap.org/soap/encoding/">'
      '<s:Body>'
      '<u:SetAVTransportURI xmlns:u="urn:schemas-upnp-org:service:AVTransport:1">'
      '<InstanceID>0</InstanceID>'
      '<CurrentURI>$safeUrl</CurrentURI>'
      '<CurrentURIMetaData>$meta</CurrentURIMetaData>'
      '</u:SetAVTransportURI>'
      '</s:Body>'
      '</s:Envelope>';
  return device.request('SetAVTransportURI', utf8.encode(soap));
}
