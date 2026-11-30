/// 投屏设备类型
enum CastProtocol { chromecast, dlna }

class CastDeviceItem {
  const CastDeviceItem({
    required this.id,
    required this.displayName,
    required this.host,
    required this.port,
    required this.protocol,
  });

  final String id;
  final String displayName;
  final String host;
  final int port;
  final CastProtocol protocol;
}

class CastState {
  const CastState({
    this.devices = const [],
    this.connectedDevice,
    this.isSearching = false,
    this.isPlaying = false,
    this.exception = '',
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.currentIndex = 0,
    this.videoTitle = '',
  });

  final List<CastDeviceItem> devices;
  final CastDeviceItem? connectedDevice;
  final bool isSearching;
  final bool isPlaying;
  final String exception;
  final Duration position;
  final Duration duration;
  final int currentIndex;
  final String videoTitle;

  CastState copyWith({
    List<CastDeviceItem>? devices,
    CastDeviceItem? connectedDevice,
    bool clearConnected = false,
    bool? isSearching,
    bool? isPlaying,
    String? exception,
    Duration? position,
    Duration? duration,
    int? currentIndex,
    String? videoTitle,
  }) {
    return CastState(
      devices: devices ?? this.devices,
      connectedDevice: clearConnected
          ? null
          : (connectedDevice ?? this.connectedDevice),
      isSearching: isSearching ?? this.isSearching,
      isPlaying: isPlaying ?? this.isPlaying,
      exception: exception ?? this.exception,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      currentIndex: currentIndex ?? this.currentIndex,
      videoTitle: videoTitle ?? this.videoTitle,
    );
  }
}
