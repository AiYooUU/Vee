import 'package:flutter/material.dart';
import 'package:vee/features/tv/tv_tokens.dart';
import 'package:vee/features/tv/widgets/tv_focus.dart';

/// 屏幕 QWERTY。方向键选键，确认输入。
/// 搜索页传 [onToggleLanguage] 后多一个「中/英」键，[chineseMode] 时字母进拼音。
class TvSearchKeyboard extends StatelessWidget {
  const TvSearchKeyboard({
    super.key,
    required this.onChar,
    required this.onBackspace,
    required this.onClear,
    required this.onSpace,
    required this.onSearch,
    this.searchLabel = '搜索',
    this.autofocusFirstKey = true,
    this.symbols = false,
    this.chineseMode = false,
    this.onToggleLanguage,
    this.onSettings,
    this.settingsLabel = '站源',
  });

  final ValueChanged<String> onChar;
  final VoidCallback onBackspace;
  final VoidCallback onClear;
  final VoidCallback onSpace;
  final VoidCallback onSearch;
  final String searchLabel;
  final bool autofocusFirstKey;

  /// 线路地址需要 `:` `/` `.` 这类符号。搜索键盘默认不显示。
  final bool symbols;

  final bool chineseMode;
  final VoidCallback? onToggleLanguage;

  /// 搜索页用来选站源。
  final VoidCallback? onSettings;
  final String settingsLabel;

  static const _rows = <List<String>>[
    ['Q', 'W', 'E', 'R', 'T', 'Y', 'U', 'I', 'O', 'P'],
    ['A', 'S', 'D', 'F', 'G', 'H', 'J', 'K', 'L'],
    ['Z', 'X', 'C', 'V', 'B', 'N', 'M'],
    ['1', '2', '3', '4', '5', '6', '7', '8', '9', '0'],
  ];

  static const _symbolRows = <List<String>>[
    [':', '/', '.', '-', '_', '?', '=', '&', '%', '@'],
    ['#', '+', '~', ',', ';', '(', ')', '[', ']', '*'],
  ];

  @override
  Widget build(BuildContext context) {
    final rows = symbols ? [..._rows, ..._symbolRows] : _rows;
    return Column(
      children: [
        for (var r = 0; r < rows.length; r++)
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var c = 0; c < rows[r].length; c++)
                  Expanded(
                    child: _KeyCap(
                      label: rows[r][c],
                      autofocus: autofocusFirstKey && r == 0 && c == 0,
                      onPressed: () {
                        final label = rows[r][c];
                        final letter = RegExp(r'^[A-Za-z]$').hasMatch(label);
                        onChar(letter ? label.toLowerCase() : label);
                      },
                    ),
                  ),
              ],
            ),
          ),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (symbols)
                Expanded(
                  flex: 2,
                  child: _KeyCap(
                    label: 'https://',
                    onPressed: () => onChar('https://'),
                  ),
                ),
              if (onToggleLanguage != null)
                Expanded(
                  child: _KeyCap(
                    label: chineseMode ? '中' : '英',
                    onPressed: onToggleLanguage!,
                  ),
                ),
              if (onSettings != null)
                Expanded(
                  child: _KeyCap(label: settingsLabel, onPressed: onSettings!),
                ),
              Expanded(child: _KeyCap(label: '清空', onPressed: onClear)),
              Expanded(
                flex: 2,
                child: _KeyCap(
                  label: chineseMode ? '空格/上屏' : '空格',
                  onPressed: onSpace,
                ),
              ),
              Expanded(child: _KeyCap(label: '删除', onPressed: onBackspace)),
              Expanded(
                flex: 2,
                child: _KeyCap(
                  label: searchLabel,
                  emphasized: true,
                  onPressed: onSearch,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _KeyCap extends StatelessWidget {
  const _KeyCap({
    required this.label,
    required this.onPressed,
    this.autofocus = false,
    this.emphasized = false,
  });

  final String label;
  final VoidCallback onPressed;
  final bool autofocus;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(8);
    return Padding(
      padding: const EdgeInsets.all(3),
      child: TvFocusable(
        autofocus: autofocus,
        onPressed: onPressed,
        borderRadius: radius,
        glow: false,
        scrollAlignment: null,
        child: ColoredBox(
          color: emphasized
              ? TvTokens.accent
              : Colors.white.withValues(alpha: 0.08),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            child: Center(
              // 键高经常小于字体行高，压进行高再缩放，避免字形上半截被裁掉
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    height: 1,
                    fontSize: label.length > 1 ? 14 : 17,
                    fontWeight: FontWeight.w700,
                    color: emphasized
                        ? TvTokens.textPrimary
                        : TvTokens.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
