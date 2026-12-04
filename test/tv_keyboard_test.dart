import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vee/features/tv/widgets/tv_keyboard.dart';

void main() {
  testWidgets('符号键盘在门禁页的矮区域内仍完整显示字形', (tester) async {
    final errors = <FlutterErrorDetails>[];
    final previous = FlutterError.onError;
    FlutterError.onError = errors.add;
    addTearDown(() => FlutterError.onError = previous);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 480,
              height: 190,
              child: TvSearchKeyboard(
                symbols: true,
                autofocusFirstKey: false,
                searchLabel: '确认',
                onChar: (_) {},
                onBackspace: () {},
                onClear: () {},
                onSpace: () {},
                onSearch: () {},
              ),
            ),
          ),
        ),
      ),
    );

    expect(errors, isEmpty);

    for (final label in ['Q', 'W', 'https://', '清空', '确认']) {
      final text = find.text(label);
      final fitted = tester.renderObject<RenderFittedBox>(
        find.ancestor(of: text, matching: find.byType(FittedBox)),
      );
      final clip = tester.renderObject<RenderClipRRect>(
        find.ancestor(of: text, matching: find.byType(ClipRRect)).first,
      );
      final fittedRect =
          fitted.localToGlobal(Offset.zero) & fitted.size;
      final clipRect = clip.localToGlobal(Offset.zero) & clip.size;
      expect(
        clipRect.contains(fittedRect.topLeft) &&
            clipRect.contains(fittedRect.bottomRight),
        isTrue,
        reason: '$label 被键帽裁切',
      );
    }
  });
}
