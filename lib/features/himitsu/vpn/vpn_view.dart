import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/himitsu/strings.dart';
import 'package:fl_clash/features/himitsu/vpn/dns_presets.dart';
import 'package:fl_clash/features/himitsu/vpn/per_app_routing.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/views/config/advanced.dart';
import 'package:fl_clash/views/dashboard/dashboard.dart';
import 'package:fl_clash/views/dashboard/widgets/start_button.dart';
import 'package:fl_clash/views/profiles/profiles.dart';
import 'package:fl_clash/views/proxies/proxies.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class HimitsuVpnView extends ConsumerWidget {
  const HimitsuVpnView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.himitsu;
    final isStart = ref.watch(isStartProvider);
    final profileId = ref.watch(currentProfileIdProvider);
    final profiles = ref.watch(profilesProvider);
    final selectedIndex = profileId == null
        ? -1
        : profiles.indexWhere((profile) => profile.id == profileId);
    final selectedProfile = selectedIndex == -1
        ? null
        : profiles[selectedIndex];
    final groups = ref.watch(currentGroupsStateProvider).value;
    final currentProxy = groups.isEmpty ? null : groups.first.now;

    return CommonScaffold(
      title: 'VPN',
      floatingActionButton: const StartButton(),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 96),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isStart
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context).colorScheme.outline,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          isStart ? s.connected : s.disconnected,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      selectedProfile?.label ??
                          s.pick('尚未选择配置', '尚未選擇設定檔', 'No profile selected'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    if (currentProxy != null && currentProxy.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        currentProxy,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          ListHeader(title: s.vpn),
          ListItem.open(
            leading: const Icon(Icons.public),
            title: Text(s.nodes),
            subtitle: Text(
              s.pick(
                '选择策略组与具体节点',
                '選擇策略群組與具體節點',
                'Choose proxy groups and nodes',
              ),
            ),
            widget: const ProxiesView(),
          ),
          const Divider(height: 0),
          ListItem.open(
            leading: const Icon(Icons.folder_outlined),
            title: Text(s.subscriptions),
            subtitle: Text(s.subscriptionsDesc),
            widget: const ProfilesView(),
          ),
          const Divider(height: 0),
          ListItem.open(
            leading: const Icon(Icons.apps_outlined),
            title: Text(s.appRouting),
            subtitle: Text(s.appRoutingDesc),
            widget: const PerAppRoutingView(),
          ),
          const Divider(height: 0),
          ListItem.open(
            leading: const Icon(Icons.dns_outlined),
            title: Text(s.dnsPreset),
            subtitle: Text(s.dnsPresetDesc),
            widget: const DnsPresetsView(),
          ),
          ListHeader(title: s.advanced),
          ListItem.open(
            leading: const Icon(Icons.space_dashboard_outlined),
            title: Text(s.dashboard),
            subtitle: Text(
              s.pick(
                '流量、运行时间与内核状态',
                '流量、執行時間與核心狀態',
                'Traffic, runtime and core status',
              ),
            ),
            widget: const DashboardView(),
          ),
          const Divider(height: 0),
          ListItem.open(
            leading: const Icon(Icons.tune),
            title: Text(s.advanced),
            subtitle: Text(
              s.pick(
                'TUN、规则、DNS、脚本与其他高级选项',
                'TUN、規則、DNS、腳本與其他進階選項',
                'TUN, rules, DNS, scripts and other expert options',
              ),
            ),
            widget: const AdvancedConfigView(),
          ),
        ],
      ),
    );
  }
}
