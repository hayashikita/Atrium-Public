import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/himitsu/strings.dart';
import 'package:fl_clash/providers/config.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:fl_clash/views/config/dns.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class DnsPreset {
  final String id;
  final String name;
  final String url;
  final String subtitle;
  final IconData icon;
  const DnsPreset({
    required this.id,
    required this.name,
    required this.url,
    required this.subtitle,
    required this.icon,
  });
}

const dnsPresets = <DnsPreset>[
  DnsPreset(
    id: 'cloudflare',
    name: 'Cloudflare',
    url: 'https://cloudflare-dns.com/dns-query',
    subtitle: '1.1.1.1 · DoH',
    icon: Icons.public,
  ),
  DnsPreset(
    id: 'google',
    name: 'Google',
    url: 'https://dns.google/dns-query',
    subtitle: 'Google Public DNS · DoH',
    icon: Icons.language,
  ),
  DnsPreset(
    id: 'alidns',
    name: 'AliDNS',
    url: 'https://dns.alidns.com/dns-query',
    subtitle: 'Alibaba Public DNS · DoH',
    icon: Icons.cloud_outlined,
  ),
  DnsPreset(
    id: 'dohpub',
    name: 'DNSPod / DoHpub',
    url: 'https://doh.pub/dns-query',
    subtitle: 'Tencent Public DNS · DoH',
    icon: Icons.dns_outlined,
  ),
];

class DnsPresetsView extends ConsumerWidget {
  const DnsPresetsView({super.key});

  Future<void> _apply(
    BuildContext context,
    WidgetRef ref,
    DnsPreset preset,
  ) async {
    ref
        .read(patchClashConfigProvider.notifier)
        .update(
          (state) => state.copyWith.dns(
            enable: true,
            nameserver: [preset.url],
            proxyServerNameserver: [preset.url],
          ),
        );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${context.himitsu.current}: ${preset.name}')),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(
      patchClashConfigProvider.select((state) => state.dns.nameserver),
    );
    final currentUrl = current.length == 1 ? current.first : null;
    final s = context.himitsu;
    return CommonScaffold(
      title: s.dnsPreset,
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.info_outline),
                        const SizedBox(width: 10),
                        Expanded(child: Text(s.mainlandHint)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(Icons.travel_explore_outlined),
                        const SizedBox(width: 10),
                        Expanded(child: Text(s.globalHint)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      s.dnsDoesNotChooseProxy,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          for (final preset in dnsPresets)
            ListTile(
              leading: Icon(preset.icon),
              title: Text(preset.name),
              subtitle: Text(preset.subtitle),
              trailing: currentUrl == preset.url
                  ? Icon(
                      Icons.check_circle,
                      color: Theme.of(context).colorScheme.primary,
                    )
                  : const Icon(Icons.chevron_right),
              onTap: () => _apply(context, ref, preset),
            ),
          const Divider(height: 1),
          ListItem.open(
            leading: const Icon(Icons.tune),
            title: Text(s.advanced),
            subtitle: Text(s.dnsPresetDesc),
            widget: BaseScaffold(title: 'DNS', body: const DnsListView()),
          ),
        ],
      ),
    );
  }
}
