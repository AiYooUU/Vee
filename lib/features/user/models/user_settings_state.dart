import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:vee/core/enums/danmaku_area.dart';
import 'package:vee/core/enums/danmaku_speed.dart';
import 'package:vee/core/enums/video_decode_mode.dart';

part 'user_settings_state.freezed.dart';

@freezed
abstract class UserSettingsState with _$UserSettingsState {
  const factory UserSettingsState({
    @Default(true) bool useHistory,
    @Default(false) bool useImageResult,
    @Default(true) bool skipAd,
    @Default(true) bool autoPlay,
    @Default(true) bool picInPic,

    /// 首页封面瀑布流；关闭时按固定比例网格显示
    @Default(false) bool homeWaterfall,
    @Default(VideoDecodeMode.auto) VideoDecodeMode decodeMode,
    /// 资源线路 key：custom:id；未添加线路时为空
    @Default('') String resourceLine,

    /// 弹幕总开关
    @Default(false) bool danmakuEnabled,

    /// 弹幕 API 根地址（含 token）。空则使用应用默认地址
    @Default('') String danmakuApiUrl,

    /// 弹幕显示区域：25 / 50 / 75 / 100
    @Default(DanmakuArea.p50) DanmakuArea danmakuArea,

    /// 弹幕滚动速度
    @Default(DanmakuSpeed.standard) DanmakuSpeed danmakuSpeed,

    /// 弹幕字体大小（像素），介于 [danmakuFontSizeMin] 与 20 之间
    @Default(14) int danmakuFontSize,

    /// 弹幕字体最小值（像素），默认 10
    @Default(10) int danmakuFontSizeMin,

    /// 打开私密历史/收藏前是否要求指纹或锁屏验证
    @Default(false) bool protectPrivateLists,

    /// 移动端全局背景图 URL；空则回退主题底色
    @Default('') String wallpaperUrl,
  }) = _UserSettingsState;
}
