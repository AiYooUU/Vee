import 'dart:convert';
import 'package:html/dom.dart';
import 'package:xpath_selector_html_parser/xpath_selector_html_parser.dart';

/// CSS 与 XPath 共用的查询。
///
/// 以 `/`、`./`、`(` 或 `xpath:` 开头的字符串按 XPath 解析，其余按 CSS。
/// 从某个节点往下查时，`//a` 表示这个节点的后代（和 CSS 的 `a` 一样），
/// 不是从整页根节点再搜一遍。浏览器里右键复制的 `/html/body/...` 只适合
/// 页面级字段（`listItem`、`detailReady`、`playIframe`）。
abstract final class DomSelector {
  static bool isXPath(String selector) {
    final s = selector.trim();
    if (s.startsWith('xpath:')) return true;
    return s.startsWith('/') || s.startsWith('./') || s.startsWith('(');
  }

  static String xpathExpr(String selector) {
    final s = selector.trim();
    if (s.startsWith('xpath:')) return s.substring('xpath:'.length).trim();
    return s;
  }

  static List<Element> queryAll(Node root, String selector) {
    if (selector.isEmpty) return const [];
    if (!isXPath(selector)) {
      if (root is Document) return root.querySelectorAll(selector);
      if (root is Element) return root.querySelectorAll(selector);
      return const [];
    }
    final expr = xpathExpr(selector);
    _checkXPath(expr);
    final nodes = HtmlXPath.node(root).query(expr).nodes;
    return [
      for (final node in nodes)
        if (node.node is Element) node.node as Element,
    ];
  }

  static Element? query(Node root, String selector) {
    if (selector.isEmpty) return null;
    final found = queryAll(root, selector);
    return found.isEmpty ? null : found.first;
  }

  /// 求值结果是元素数组。 [root] 是 JS 表达式，例如 `document` 或 `card`。
  static String jsAll(String selector, {String root = 'document'}) {
    if (!isXPath(selector)) {
      return 'Array.from($root.querySelectorAll(${jsonEncode(selector)}))';
    }
    return '''(() => {
  const root = $root;
  const doc = root.nodeType === 9 ? root : (root.ownerDocument || document);
  const xp = ${jsonEncode(xpathExpr(selector))}.split('|').map((part) => {
    const p = part.trim();
    if (root.nodeType === 9 || !p || p.startsWith('./') || p.startsWith('(')) return p;
    if (p.startsWith('//') || p.startsWith('/')) return '.' + p;
    return p;
  }).join('|');
  const snap = doc.evaluate(xp, root, null, XPathResult.ORDERED_NODE_SNAPSHOT_TYPE, null);
  const out = [];
  for (let i = 0; i < snap.snapshotLength; i++) {
    const n = snap.snapshotItem(i);
    if (n && n.nodeType === 1) out.push(n);
  }
  return out;
})()''';
  }

  /// 求值结果是第一个元素，没有时是 null。
  static String jsFirst(String selector, {String root = 'document'}) {
    if (!isXPath(selector)) {
      return '$root.querySelector(${jsonEncode(selector)})';
    }
    return '(${jsAll(selector, root: root)}[0] || null)';
  }

  /// 求值结果是布尔值：文档里是否存在该节点。
  static String jsExists(String selector) => '(${jsAll(selector)}.length > 0)';

  /// 这个库会把没闭合的 `[` 悄悄丢掉。配平失败时直接当无效选择器。
  static void _checkXPath(String expr) {
    if (expr.isEmpty ||
        !(expr.startsWith('/') ||
            expr.startsWith('./') ||
            expr.startsWith('('))) {
      throw FormatException(expr);
    }
    var square = 0;
    var paren = 0;
    var quote = '';
    for (var i = 0; i < expr.length; i++) {
      final ch = expr[i];
      if (quote.isNotEmpty) {
        if (ch == quote) quote = '';
        continue;
      }
      if (ch == '"' || ch == "'") {
        quote = ch;
        continue;
      }
      if (ch == '[') square++;
      if (ch == ']') {
        square--;
        if (square < 0) throw FormatException(expr);
      }
      if (ch == '(') paren++;
      if (ch == ')') {
        paren--;
        if (paren < 0) throw FormatException(expr);
      }
    }
    if (quote.isNotEmpty || square != 0 || paren != 0) {
      throw FormatException(expr);
    }
  }
}
