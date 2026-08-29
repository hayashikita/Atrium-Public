import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/himitsu/adguard/adguard_view.dart';
import 'package:fl_clash/features/himitsu/gallery/gallery_view.dart';
import 'package:fl_clash/features/himitsu/me/me_view.dart';
import 'package:fl_clash/features/himitsu/vpn/vpn_view.dart';
import 'package:fl_clash/models/models.dart';
import 'package:flutter/material.dart';

class Navigation {
  static Navigation? _instance;

  List<NavigationItem> getItems({
    bool openLogs = false,
    bool hasProxies = false,
  }) {
    return [
      NavigationItem(
        icon: const Icon(Icons.vpn_key_outlined),
        label: PageLabel.vpn,
        builder: (_) =>
            const HimitsuVpnView(key: GlobalObjectKey(PageLabel.vpn)),
      ),
      NavigationItem(
        icon: const Icon(Icons.shield_outlined),
        label: PageLabel.adguard,
        builder: (_) =>
            const HimitsuAdGuardView(key: GlobalObjectKey(PageLabel.adguard)),
      ),
      NavigationItem(
        icon: const Icon(Icons.grid_view_outlined),
        label: PageLabel.fq,
        builder: (_) => const GalleryView(key: GlobalObjectKey(PageLabel.fq)),
      ),
      NavigationItem(
        icon: const Icon(Icons.person_outline),
        label: PageLabel.me,
        builder: (_) => const HimitsuMeView(key: GlobalObjectKey(PageLabel.me)),
      ),
    ];
  }

  Navigation._internal();
  factory Navigation() {
    _instance ??= Navigation._internal();
    return _instance!;
  }
}

final navigation = Navigation();
