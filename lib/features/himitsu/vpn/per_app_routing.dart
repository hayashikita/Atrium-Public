import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/himitsu/strings.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/plugins/app.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class PerAppRoutingView extends ConsumerStatefulWidget {
  const PerAppRoutingView({super.key});

  @override
  ConsumerState<PerAppRoutingView> createState() => _PerAppRoutingViewState();
}

class _PerAppRoutingViewState extends ConsumerState<PerAppRoutingView> {
  String _query = '';
  bool _loadingPackages = true;
  bool _selecting = false;
  final Set<String> _selectedPackages = {};

  @override
  void initState() {
    super.initState();
    unawaited(_loadPackages());
  }

  Future<void> _loadPackages() async {
    await ref.read(systemActionProvider.notifier).getPackages();
    if (mounted) setState(() => _loadingPackages = false);
  }

  List<String> _targets() {
    final groups = ref.read(currentGroupsStateProvider).value;
    final values = <String>['DIRECT', 'REJECT'];
    for (final group in groups) {
      if (group.name.isNotEmpty) values.add(group.name);
      for (final proxy in group.all) {
        if (proxy.name.isNotEmpty) values.add(proxy.name);
      }
    }
    return values.toSet().toList();
  }

  void _togglePackage(Package package) {
    setState(() {
      if (!_selectedPackages.add(package.packageName)) {
        _selectedPackages.remove(package.packageName);
      }
    });
  }

  void _leaveSelectionMode() {
    setState(() {
      _selecting = false;
      _selectedPackages.clear();
    });
  }

  Future<void> _chooseTarget(
    List<Package> packages,
    Map<String, Rule> existingRules,
  ) async {
    if (packages.isEmpty) return;
    final s = context.himitsu;
    final targets = _targets();
    final result = await showModalBottomSheet<String?>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .75,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text(
                  packages.length == 1
                      ? packages.first.label
                      : s.pick(
                          '为 ${packages.length} 个应用选择策略',
                          '為 ${packages.length} 個 App 選擇策略',
                          'Choose a route for ${packages.length} apps',
                        ),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                subtitle: packages.length == 1
                    ? Text(packages.first.packageName)
                    : Text(
                        s.pick(
                          '所选应用将统一使用同一个分流策略',
                          '所選 App 將統一使用相同的分流策略',
                          'All selected apps will use the same route',
                        ),
                      ),
              ),
              const Divider(height: 1),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    ListTile(
                      leading: const Icon(Icons.route_outlined),
                      title: Text(
                        s.pick('跟随配置', '跟隨設定', 'Follow configuration'),
                      ),
                      trailing:
                          packages.length == 1 &&
                              existingRules[packages.first.packageName] == null
                          ? const Icon(Icons.check)
                          : null,
                      onTap: () => Navigator.pop(context, '__FOLLOW__'),
                    ),
                    for (final target in targets)
                      ListTile(
                        leading: Icon(
                          target == 'DIRECT'
                              ? Icons.arrow_forward
                              : target == 'REJECT'
                              ? Icons.block
                              : Icons.language,
                        ),
                        title: Text(target),
                        trailing:
                            packages.length == 1 &&
                                existingRules[packages.first.packageName]
                                        ?.ruleTarget ==
                                    target
                            ? const Icon(Icons.check)
                            : null,
                        onTap: () => Navigator.pop(context, target),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (result == null) return;
    if (!mounted) return;
    final profileId = ref.read(currentProfileIdProvider);
    if (profileId == null) return;
    final affectedExisting = packages
        .map((package) => existingRules[package.packageName])
        .whereType<Rule>()
        .toList();
    if (packages.length > 1 && affectedExisting.isNotEmpty) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            s.pick('替换已有分流规则？', '取代現有分流規則？', 'Replace existing routes?'),
          ),
          content: Text(
            s.pick(
              '所选应用中有 ${affectedExisting.length} 个已经设置了独立规则。继续后，这些规则将被新选择替换。',
              '所選 App 中有 ${affectedExisting.length} 個已設定獨立規則。繼續後，這些規則將被新選擇取代。',
              '${affectedExisting.length} selected apps already have individual routes. Continuing will replace them.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(s.pick('继续应用', '繼續套用', 'Apply anyway')),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
      if (!mounted) return;
    }
    final notifier = ref.read(profileAddedRulesProvider(profileId).notifier);
    if (result == '__FOLLOW__') {
      notifier.delAll(affectedExisting.map((rule) => rule.id));
    } else {
      for (final package in packages) {
        final existing = existingRules[package.packageName];
        notifier.put(
          Rule(
            id: existing?.id ?? snowflake.id,
            ruleAction: RuleAction.PROCESS_NAME,
            content: package.packageName,
            ruleTarget: result,
            order: existing?.order,
          ),
        );
      }
    }
    if (!mounted) return;
    _leaveSelectionMode();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          s.pick(
            '已更新 ${packages.length} 个应用，重启 VPN 后生效',
            '已更新 ${packages.length} 個 App，重新啟動 VPN 後生效',
            '${packages.length} apps updated. Restart the VPN to apply changes.',
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.himitsu;
    final profileId = ref.watch(currentProfileIdProvider);
    final packages = ref.watch(packagesProvider);
    final rules = profileId == null
        ? const <Rule>[]
        : ref.watch(profileAddedRulesProvider(profileId)).value ??
              const <Rule>[];
    final processRules = <String, Rule>{
      for (final rule in rules)
        if (rule.ruleAction == RuleAction.PROCESS_NAME && rule.content != null)
          rule.content!: rule,
    };
    final filtered =
        packages
            .where((p) => p.internet)
            .where(
              (p) =>
                  _query.isEmpty ||
                  p.label.toLowerCase().contains(_query.toLowerCase()) ||
                  p.packageName.toLowerCase().contains(_query.toLowerCase()),
            )
            .toList()
          ..sort((a, b) {
            final ar = processRules.containsKey(a.packageName);
            final br = processRules.containsKey(b.packageName);
            if (ar != br) return ar ? -1 : 1;
            return a.label.toLowerCase().compareTo(b.label.toLowerCase());
          });
    final selected = packages
        .where((package) => _selectedPackages.contains(package.packageName))
        .toList();

    return CommonScaffold(
      title: s.appRouting,
      actions: profileId == null
          ? null
          : [
              TextButton(
                onPressed: () {
                  if (_selecting) {
                    _leaveSelectionMode();
                  } else {
                    setState(() => _selecting = true);
                  }
                },
                child: Text(
                  _selecting
                      ? MaterialLocalizations.of(context).cancelButtonLabel
                      : s.pick('多选', '多選', 'Select'),
                ),
              ),
            ],
      body: profileId == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  s.pick(
                    '请先在“订阅与配置”中添加并选择一个配置。',
                    '請先在「訂閱與設定檔」中新增並選擇一個設定檔。',
                    'Add and select a profile under Subscriptions & profiles first.',
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: SearchBar(
                    hintText: s.pick('搜索应用', '搜尋 App', 'Search apps'),
                    leading: const Icon(Icons.search),
                    onChanged: (value) => setState(() => _query = value),
                  ),
                ),
                if (_loadingPackages) const LinearProgressIndicator(),
                Expanded(
                  child: filtered.isEmpty && !_loadingPackages
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              s.pick(
                                '没有找到匹配的应用',
                                '找不到符合的 App',
                                'No matching apps',
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      : ListView.builder(
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            final package = filtered[index];
                            final rule = processRules[package.packageName];
                            final checked = _selectedPackages.contains(
                              package.packageName,
                            );
                            return ListTile(
                              selected: checked,
                              leading: _selecting
                                  ? Checkbox(
                                      value: checked,
                                      onChanged: (_) => _togglePackage(package),
                                    )
                                  : _PackageIcon(
                                      packageName: package.packageName,
                                    ),
                              title: Text(package.label),
                              subtitle: Text(
                                rule?.ruleTarget ??
                                    s.pick(
                                      '跟随配置',
                                      '跟隨設定',
                                      'Follow configuration',
                                    ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: _selecting
                                  ? _PackageIcon(
                                      packageName: package.packageName,
                                    )
                                  : const Icon(Icons.chevron_right),
                              onLongPress: _selecting
                                  ? null
                                  : () {
                                      setState(() => _selecting = true);
                                      _togglePackage(package);
                                    },
                              onTap: () {
                                if (_selecting) {
                                  _togglePackage(package);
                                } else {
                                  _chooseTarget([package], processRules);
                                }
                              },
                            );
                          },
                        ),
                ),
                if (_selecting)
                  SafeArea(
                    top: false,
                    child: Material(
                      elevation: 8,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                s.pick(
                                  '已选择 ${_selectedPackages.length} 个应用',
                                  '已選擇 ${_selectedPackages.length} 個 App',
                                  '${_selectedPackages.length} apps selected',
                                ),
                              ),
                            ),
                            FilledButton.icon(
                              onPressed: selected.isEmpty
                                  ? null
                                  : () => _chooseTarget(selected, processRules),
                              icon: const Icon(Icons.route_outlined),
                              label: Text(
                                s.pick('选择策略', '選擇策略', 'Choose route'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _PackageIcon extends StatelessWidget {
  final String packageName;
  const _PackageIcon({required this.packageName});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 40,
      height: 40,
      child: FutureBuilder<ImageProvider?>(
        future: app?.getPackageIcon(packageName),
        builder: (context, snapshot) {
          final image = snapshot.data;
          if (image == null) return const Icon(Icons.apps);
          return ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image(image: image, fit: BoxFit.cover),
          );
        },
      ),
    );
  }
}
