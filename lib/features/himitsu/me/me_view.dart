import 'package:fl_clash/features/himitsu/me/third_party_view.dart';
import 'package:fl_clash/features/himitsu/strings.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/views/about.dart';
import 'package:fl_clash/views/application_setting.dart';
import 'package:fl_clash/views/backup_and_restore.dart';
import 'package:fl_clash/views/developer.dart';
import 'package:fl_clash/views/theme.dart';
import 'package:fl_clash/views/tools.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class HimitsuMeView extends ConsumerWidget {
  const HimitsuMeView({super.key});

  String _languageLabel(BuildContext context, String? value) {
    return switch (value) {
      'zh_CN' => '简体中文',
      'zh_TW' => '繁體中文',
      'en' => 'English',
      _ => context.himitsu.pick('跟随系统', '跟隨系統', 'System default'),
    };
  }

  Future<void> _chooseLanguage(BuildContext context, WidgetRef ref) async {
    final current = ref.read(appSettingProvider).locale;
    final result = await showDialog<String?>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(context.himitsu.languageLabel),
        children: [
          RadioListTile<String?>(
            value: null,
            groupValue: current,
            title: Text(context.himitsu.pick('跟随系统', '跟隨系統', 'System default')),
            onChanged: (v) => Navigator.pop(context, '__SYSTEM__'),
          ),
          RadioListTile<String?>(
            value: 'zh_CN',
            groupValue: current,
            title: const Text('简体中文'),
            onChanged: (v) => Navigator.pop(context, 'zh_CN'),
          ),
          RadioListTile<String?>(
            value: 'zh_TW',
            groupValue: current,
            title: const Text('繁體中文'),
            onChanged: (v) => Navigator.pop(context, 'zh_TW'),
          ),
          RadioListTile<String?>(
            value: 'en',
            groupValue: current,
            title: const Text('English'),
            onChanged: (v) => Navigator.pop(context, 'en'),
          ),
        ],
      ),
    );
    if (result == null) return;
    ref
        .read(appSettingProvider.notifier)
        .update(
          (state) =>
              state.copyWith(locale: result == '__SYSTEM__' ? null : result),
        );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.himitsu;
    return CommonScaffold(
      title: s.me,
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          ListHeader(title: s.account),
          ListTile(
            leading: const Icon(Icons.language_outlined),
            title: Text(s.languageLabel),
            subtitle: Text(
              _languageLabel(
                context,
                ref.watch(appSettingProvider.select((state) => state.locale)),
              ),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _chooseLanguage(context, ref),
          ),
          const Divider(height: 0),
          ListItem.open(
            leading: const Icon(Icons.style_outlined),
            title: Text(s.theme),
            widget: const ThemeView(),
          ),
          const Divider(height: 0),
          ListItem.open(
            leading: const Icon(Icons.cloud_sync_outlined),
            title: Text(s.backup),
            widget: const BackupAndRestore(),
          ),
          const Divider(height: 0),
          ListItem.open(
            leading: const Icon(Icons.settings_outlined),
            title: Text(s.pick('应用设置', 'App 設定', 'App settings')),
            widget: const ApplicationSettingView(),
          ),
          ListHeader(title: s.advanced),
          ListItem.open(
            leading: const Icon(Icons.construction_outlined),
            title: Text(
              s.pick(
                '完整 FlClash 工具箱',
                '完整 FlClash 工具箱',
                'Full FlClash toolbox',
              ),
            ),
            subtitle: Text(
              s.pick(
                '日志、连接、访问控制与其余高级选项',
                '日誌、連線、存取控制與其他進階選項',
                'Logs, connections, access control and other advanced options',
              ),
            ),
            widget: const ToolsView(),
          ),
          const Divider(height: 0),
          ListItem.open(
            leading: const Icon(Icons.developer_mode_outlined),
            title: Text(s.developer),
            widget: const DeveloperView(),
          ),
          ListHeader(title: s.about),
          ListItem.open(
            leading: const Icon(Icons.info_outline),
            title: Text(s.about),
            widget: const AboutView(),
          ),
          ListHeader(
            title: s.pick('第三方与开源许可', '第三方與開源授權', 'Third-party & open-source'),
          ),
          ListItem.open(
            leading: const Icon(Icons.code_outlined),
            title: Text(
              s.pick(
                '第三方项目与许可证',
                '第三方專案與授權條款',
                'Third-party projects and licenses',
              ),
            ),
            subtitle: Text(
              s.pick(
                '查看 Atrium 使用和改编的开源项目',
                '查看 Atrium 使用與改編的開源專案',
                'Open-source projects used and adapted by Atrium',
              ),
            ),
            widget: const ThirdPartyView(),
          ),
        ],
      ),
    );
  }
}
