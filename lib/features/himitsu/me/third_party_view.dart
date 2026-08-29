import 'package:fl_clash/features/himitsu/strings.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class ThirdPartyView extends StatelessWidget {
  const ThirdPartyView({super.key});

  Future<void> _open(String url) async {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.himitsu;
    final projects = <_ThirdPartyProject>[
      const _ThirdPartyProject(
        name: 'FlClash',
        author: 'chen08209 and contributors',
        description: 'Atrium VPN foundation and Flutter client architecture.',
        license: 'GPL-3.0',
        sourceUrl: 'https://github.com/chen08209/FlClash',
        licenseUrl: 'https://github.com/chen08209/FlClash/blob/master/LICENSE',
      ),
      const _ThirdPartyProject(
        name: 'mihomo / Clash.Meta',
        author: 'MetaCubeX and FlClash contributors',
        description: 'Proxy core used by the VPN module.',
        license: 'GPL-3.0',
        sourceUrl: 'https://github.com/chen08209/Clash.Meta',
        licenseUrl: 'https://github.com/MetaCubeX/mihomo/blob/Meta/LICENSE',
      ),
      const _ThirdPartyProject(
        name: 'AdGuard Home Manager',
        author: 'Copyright 2022 JGeek00',
        description: 'AdGuard Home management flows, dashboard concepts, and UI components adapted for Atrium.',
        license: 'Apache-2.0',
        sourceUrl: 'https://github.com/JGeek00/adguard-home-manager',
        licenseUrl: 'https://github.com/JGeek00/adguard-home-manager/blob/master/LICENSE.md',
      ),
      const _ThirdPartyProject(
        name: 'AdGuard Home',
        author: 'AdGuard Software Limited and contributors',
        description: 'AdGuard Home HTTP API and server interface.',
        license: 'GPL-3.0',
        sourceUrl: 'https://github.com/AdguardTeam/AdGuardHome',
        licenseUrl: 'https://github.com/AdguardTeam/AdGuardHome/blob/master/LICENSE.txt',
      ),
      const _ThirdPartyProject(
        name: 'dartssh2',
        author: 'Terminal Studio and contributors',
        description: 'Pure Dart SSH and SFTP client used by Terminal.',
        license: 'MIT',
        sourceUrl: 'https://github.com/TerminalStudio/dartssh2',
        licenseUrl:
            'https://github.com/TerminalStudio/dartssh2/blob/master/LICENSE',
      ),
      const _ThirdPartyProject(
        name: 'xterm.dart',
        author: 'Terminal Studio and contributors',
        description:
            'Terminal emulator rendered by the Atrium Terminal module.',
        license: 'MIT',
        sourceUrl: 'https://github.com/TerminalStudio/xterm.dart',
        licenseUrl:
            'https://github.com/TerminalStudio/xterm.dart/blob/master/LICENSE',
      ),
      const _ThirdPartyProject(
        name: 'flutter_secure_storage',
        author: 'Mogol and contributors',
        description:
            'Platform-protected credential storage for Gallery connections.',
        license: 'BSD-3-Clause',
        sourceUrl: 'https://github.com/mogol/flutter_secure_storage',
        licenseUrl: 'https://github.com/mogol/flutter_secure_storage/blob/develop/LICENSE',
      ),
    ];
    return CommonScaffold(
      title: s.pick('第三方与开源许可', '第三方與開源授權', 'Third-party & open-source'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Text(
            s.pick(
              'Atrium 感谢以下开源项目与贡献者。点击项目可查看源码，点击许可证标签可查看完整条款。',
              'Atrium 感謝以下開源專案與貢獻者。點擊專案可查看原始碼，點擊授權標籤可查看完整條款。',
              'Atrium thanks these open-source projects and contributors. Open a project to view its source or tap its license to read the full terms.',
            ),
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 14),
          for (final project in projects)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.code_outlined),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                project.name,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                project.author,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        ActionChip(
                          label: Text(project.license),
                          avatar: const Icon(
                            Icons.description_outlined,
                            size: 17,
                          ),
                          onPressed: () => _open(project.licenseUrl),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(project.description),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () => _open(project.sourceUrl),
                      icon: const Icon(Icons.open_in_new, size: 18),
                      label: Text(
                        s.pick('查看项目源码', '查看專案原始碼', 'View source code'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => showLicensePage(
              context: context,
              applicationName: 'Atrium',
              applicationLegalese: 'Atrium is distributed under GPL-3.0.',
            ),
            icon: const Icon(Icons.library_books_outlined),
            label: Text(
              s.pick(
                '查看 Flutter 依赖许可证',
                '查看 Flutter 相依套件授權',
                'Flutter package licenses',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ThirdPartyProject {
  final String name;
  final String author;
  final String description;
  final String license;
  final String sourceUrl;
  final String licenseUrl;

  const _ThirdPartyProject({
    required this.name,
    required this.author,
    required this.description,
    required this.license,
    required this.sourceUrl,
    required this.licenseUrl,
  });
}
