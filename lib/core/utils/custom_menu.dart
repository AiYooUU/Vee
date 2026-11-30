import 'package:flutter/material.dart';
import 'package:vee/core/models/site.dart';
import 'package:vee/core/models/video.dart';
import 'package:vee/core/utils/vee.dart';
import 'package:vee/route.dart';
import 'package:vee/shared/ui/v_toast.dart';

Future<void> showCustomMenu(
  BuildContext context,
  Site site,
  Video video, {
  bool? isFavorited,
}) async {
  if (site.key == 'douban') return;

  final host = context;
  await showModalBottomSheet<void>(
    context: context,
    builder: (sheetContext) {
      final scheme = Theme.of(sheetContext).colorScheme;
      return Material(
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isFavorited == null || !isFavorited)
                ListTile(
                  leading: Icon(Icons.favorite_rounded, color: scheme.error),
                  title: const Text('收藏'),
                  onTap: () {
                    Vee.addToFavorites(site, video);
                    Navigator.of(sheetContext).pop();
                    if (host.mounted) {
                      VToast.show(host, message: '已加入收藏');
                    }
                  },
                ),
              ListTile(
                leading: Icon(Icons.download_rounded, color: scheme.primary),
                title: const Text('下载'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  Navigator.of(host).pushNamed(
                    AppRoute.downloadSelect,
                    arguments: {'site': site, 'video': video},
                  );
                },
              ),
              ListTile(
                leading: Icon(
                  Icons.close_rounded,
                  color: scheme.onSurfaceVariant,
                ),
                title: const Text('取消'),
                onTap: () => Navigator.of(sheetContext).pop(),
              ),
            ],
          ),
        ),
      );
    },
  );
}
