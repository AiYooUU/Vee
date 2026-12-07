import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vee/core/constants/cache_keys.dart';
import 'package:vee/core/utils/db.dart';

class ProfileAvatar {
  const ProfileAvatar({
    required this.id,
    required this.asset,
    required this.accent,
  });

  final String id;
  final String asset;
  final Color accent;
}

const profileAvatars = <ProfileAvatar>[
  ProfileAvatar(
    id: 'profile',
    asset: 'assets/images/profile.png',
    accent: Color(0xFFFF6B6B),
  ),
  ProfileAvatar(
    id: 'profile1',
    asset: 'assets/images/profile1.png',
    accent: Color(0xFFF5A623),
  ),
  ProfileAvatar(
    id: 'profile2',
    asset: 'assets/images/profile2.png',
    accent: Color(0xFF2EC4B6),
  ),
];

ProfileAvatar profileAvatarById(String? id) {
  for (final avatar in profileAvatars) {
    if (avatar.id == id) return avatar;
  }
  return profileAvatars.first;
}

final profileAvatarProvider = NotifierProvider<ProfileAvatarNotifier, String>(
  ProfileAvatarNotifier.new,
);

class ProfileAvatarNotifier extends Notifier<String> {
  @override
  String build() {
    return profileAvatarById(DB().get<String>(CacheKeys.profileAvatar)).id;
  }

  void select(String id) {
    final next = profileAvatarById(id).id;
    if (next == state) return;
    state = next;
    unawaited(DB().save<String>(CacheKeys.profileAvatar, next));
  }
}
