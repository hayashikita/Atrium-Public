import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:fl_clash/features/himitsu/strings.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _AdGuardConfig {
  final String baseUrl;
  final String username;
  final String password;
  const _AdGuardConfig({
    required this.baseUrl,
    required this.username,
    required this.password,
  });

  String get normalizedBase {
    var value = baseUrl.trim();
    while (value.endsWith('/')) value = value.substring(0, value.length - 1);
    if (value.endsWith('/control'))
      value = value.substring(0, value.length - '/control'.length);
    return value;
  }
}

class _AdGuardApi {
  final _AdGuardConfig config;
  late final Dio dio;
  _AdGuardApi(this.config) {
    dio = Dio(
      BaseOptions(
        baseUrl: '${config.normalizedBase}/control',
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 15),
        headers: config.username.isEmpty
            ? null
            : {
                'Authorization':
                    'Basic ${base64Encode(utf8.encode('${config.username}:${config.password}'))}',
              },
      ),
    );
  }

  Future<dynamic> getData(String path, {Map<String, dynamic>? query}) async {
    final response = await dio.get(path, queryParameters: query);
    return response.data;
  }

  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, dynamic>? query,
  }) async {
    final data = await getData(path, query: query);
    if (data is! Map) throw const FormatException('Expected a JSON object');
    return Map<String, dynamic>.from(data);
  }

  Future<void> post(String path, [Object? data]) async {
    await dio.post(path, data: data);
  }
}

class HimitsuAdGuardView extends StatefulWidget {
  const HimitsuAdGuardView({super.key});
  @override
  State<HimitsuAdGuardView> createState() => _HimitsuAdGuardViewState();
}

class _HimitsuAdGuardViewState extends State<HimitsuAdGuardView> {
  _AdGuardConfig _config = const _AdGuardConfig(
    baseUrl: '',
    username: '',
    password: '',
  );
  Map<String, dynamic>? _status;
  Map<String, dynamic>? _stats;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    final prefs = await SharedPreferences.getInstance();
    _config = _AdGuardConfig(
      baseUrl: prefs.getString('himitsu_adguard_url') ?? _config.baseUrl,
      username: prefs.getString('himitsu_adguard_user') ?? '',
      // Deliberately session-only: do not persist the password in SharedPreferences.
      password: '',
    );
    await _refresh();
  }

  Future<void> _refresh() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = _AdGuardApi(_config);
      final results = await Future.wait([
        api.getJson('/status'),
        api.getJson('/stats'),
      ]);
      if (!mounted) return;
      setState(() {
        _status = results[0];
        _stats = results[1];
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _editServer() async {
    final result = await showDialog<_AdGuardConfig>(
      context: context,
      builder: (_) => _AdGuardServerDialog(initial: _config),
    );
    if (result == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('himitsu_adguard_url', result.baseUrl);
    await prefs.setString('himitsu_adguard_user', result.username);
    setState(() => _config = result);
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.himitsu;
    final protection = _status?['protection_enabled'] == true;
    final queries = (_stats?['num_dns_queries'] as num?)?.toInt();
    final blocked = (_stats?['num_blocked_filtering'] as num?)?.toInt();
    final blockedPct = queries != null && queries > 0 && blocked != null
        ? (blocked / queries * 100)
        : null;

    return CommonScaffold(
      title: 'AdGuard Home',
      actions: [
        IconButton(
          onPressed: _refresh,
          icon: const Icon(Icons.refresh),
          tooltip: s.refresh,
        ),
        IconButton(
          onPressed: _editServer,
          icon: const Icon(Icons.dns_outlined),
          tooltip: s.adguardServers,
        ),
      ],
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            if (_loading) const LinearProgressIndicator(),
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
                          Icon(
                            _error == null
                                ? Icons.shield_outlined
                                : Icons.cloud_off_outlined,
                            size: 30,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _error == null && _status != null
                                      ? s.online
                                      : s.offline,
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                                Text(
                                  _config.normalizedBase,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _error!,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                      if (_status != null) ...[
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _Metric(
                                label: s.protection,
                                value: protection ? 'ON' : 'OFF',
                              ),
                            ),
                            Expanded(
                              child: _Metric(
                                label: s.queries,
                                value: queries?.toString() ?? '—',
                              ),
                            ),
                            Expanded(
                              child: _Metric(
                                label: s.blocked,
                                value: blockedPct == null
                                    ? '—'
                                    : '${blockedPct.toStringAsFixed(1)}%',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            if (_stats != null) _AdGuardDashboard(stats: _stats!),
            ListHeader(title: 'AdGuard'),
            ListItem.open(
              leading: const Icon(Icons.receipt_long_outlined),
              title: Text(s.queryLog),
              subtitle: Text(
                s.pick(
                  '查看最近 DNS 请求与拦截结果',
                  '查看最近 DNS 請求與封鎖結果',
                  'Recent DNS requests and filtering results',
                ),
              ),
              widget: AdGuardJsonListPage(
                config: _config,
                kind: _AdGuardPageKind.logs,
              ),
            ),
            const Divider(height: 0),
            ListItem.open(
              leading: const Icon(Icons.shield_outlined),
              title: Text(s.filters),
              subtitle: Text(
                s.pick(
                  '订阅过滤列表、自定义规则与状态',
                  '訂閱過濾清單、自訂規則與狀態',
                  'Filter lists, custom rules and status',
                ),
              ),
              widget: AdGuardJsonListPage(
                config: _config,
                kind: _AdGuardPageKind.filters,
              ),
            ),
            const Divider(height: 0),
            ListItem.open(
              leading: const Icon(Icons.devices_outlined),
              title: Text(s.clients),
              subtitle: Text(
                s.pick(
                  '查看 AdGuard Home 客户端',
                  '查看 AdGuard Home 用戶端',
                  'View AdGuard Home clients',
                ),
              ),
              widget: AdGuardJsonListPage(
                config: _config,
                kind: _AdGuardPageKind.clients,
              ),
            ),
            const Divider(height: 0),
            ListItem.open(
              leading: const Icon(Icons.alt_route_outlined),
              title: Text(s.rewrites),
              subtitle: Text(
                s.pick(
                  '管理域名到地址的 DNS 重写',
                  '管理網域到位址的 DNS 重寫',
                  'Manage DNS rewrite rules',
                ),
              ),
              widget: AdGuardJsonListPage(
                config: _config,
                kind: _AdGuardPageKind.rewrites,
              ),
            ),
            const Divider(height: 0),
            ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: Text(s.adguardSettings),
              subtitle: Text(
                s.pick(
                  '服务器连接与远程保护开关',
                  '伺服器連線與遠端防護開關',
                  'Server connection and remote protection',
                ),
              ),
              trailing: Switch(
                value: protection,
                onChanged: _status == null
                    ? null
                    : (value) async {
                        try {
                          await _AdGuardApi(_config).post('/protection', {
                            'enabled': value,
                            'duration': 0,
                          });
                          await _refresh();
                        } catch (e) {
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(
                            context,
                          ).showSnackBar(SnackBar(content: Text(e.toString())));
                        }
                      },
              ),
              onTap: _editServer,
            ),
          ],
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  final String label;
  final String value;
  const _Metric({required this.label, required this.value});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(value, style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 2),
      Text(label, style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}

class _AdGuardDashboard extends StatelessWidget {
  final Map<String, dynamic> stats;
  const _AdGuardDashboard({required this.stats});

  List<double> _series(String key) => (stats[key] as List? ?? const [])
      .whereType<num>()
      .map((value) => value.toDouble())
      .toList();

  List<MapEntry<String, num>> _ranking(List<String> keys) {
    dynamic value;
    for (final key in keys) {
      if (stats[key] != null) {
        value = stats[key];
        break;
      }
    }
    if (value is! List) return const [];
    final rows = <MapEntry<String, num>>[];
    for (final item in value) {
      if (item is Map) {
        for (final entry in item.entries) {
          if (entry.value is num) {
            rows.add(MapEntry(entry.key.toString(), entry.value as num));
          }
        }
      }
    }
    return rows.take(5).toList();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.himitsu;
    final queries = _series('dns_queries');
    final blocked = _series('blocked_filtering');
    final rankings =
        <({String title, Color color, List<MapEntry<String, num>> rows})>[
          (
            title: s.pick('热门查询域名', '熱門查詢網域', 'Top queried domains'),
            color: Colors.blue,
            rows: _ranking(const ['top_queried_domains']),
          ),
          (
            title: s.pick('热门拦截域名', '熱門封鎖網域', 'Top blocked domains'),
            color: Colors.red,
            rows: _ranking(const ['top_blocked_domains']),
          ),
          (
            title: s.pick('热门客户端', '熱門用戶端', 'Top clients'),
            color: Colors.teal,
            rows: _ranking(const ['top_clients']),
          ),
          (
            title: s.pick('热门上游', '熱門上游', 'Top upstreams'),
            color: Colors.deepPurple,
            rows: _ranking(const ['top_upstreams', 'top_upstreams_responses']),
          ),
        ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.pick('DNS 活动趋势', 'DNS 活動趨勢', 'DNS activity'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      _LegendDot(color: Colors.blue, label: s.queries),
                      const SizedBox(width: 16),
                      _LegendDot(color: Colors.red, label: s.blocked),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 130,
                    child: queries.isEmpty
                        ? Center(
                            child: Text(
                              s.pick(
                                '服务器暂未提供趋势数据',
                                '伺服器暫未提供趨勢資料',
                                'No trend data from this server',
                              ),
                            ),
                          )
                        : CustomPaint(
                            painter: _TrendPainter(
                              queries: queries,
                              blocked: blocked,
                            ),
                            size: Size.infinite,
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
        for (final ranking in rankings)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: _RankingCard(
              title: ranking.title,
              color: ranking.color,
              rows: ranking.rows,
            ),
          ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 9,
        height: 9,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 6),
      Text(label, style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}

class _RankingCard extends StatelessWidget {
  final String title;
  final Color color;
  final List<MapEntry<String, num>> rows;
  const _RankingCard({
    required this.title,
    required this.color,
    required this.rows,
  });

  @override
  Widget build(BuildContext context) {
    final maxValue = rows.isEmpty
        ? 1.0
        : rows
              .map((row) => row.value.toDouble())
              .reduce((a, b) => a > b ? a : b);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            if (rows.isEmpty)
              Text(
                context.himitsu.pick('暂无统计数据', '暫無統計資料', 'No statistics yet'),
                style: Theme.of(context).textTheme.bodySmall,
              )
            else
              for (final row in rows) ...[
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        row.key,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(row.value.toString()),
                  ],
                ),
                const SizedBox(height: 5),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: row.value.toDouble() / maxValue,
                    minHeight: 7,
                    color: color,
                    backgroundColor: color.withValues(alpha: .12),
                  ),
                ),
                const SizedBox(height: 11),
              ],
          ],
        ),
      ),
    );
  }
}

class _TrendPainter extends CustomPainter {
  final List<double> queries;
  final List<double> blocked;
  const _TrendPainter({required this.queries, required this.blocked});

  @override
  void paint(Canvas canvas, Size size) {
    final all = [...queries, ...blocked];
    final maxValue = all.isEmpty ? 1.0 : all.reduce((a, b) => a > b ? a : b);
    _drawSeries(canvas, size, queries, maxValue, Colors.blue);
    _drawSeries(canvas, size, blocked, maxValue, Colors.red);
  }

  void _drawSeries(
    Canvas canvas,
    Size size,
    List<double> values,
    double maxValue,
    Color color,
  ) {
    if (values.isEmpty) return;
    final path = Path();
    for (var index = 0; index < values.length; index++) {
      final x = values.length == 1
          ? 0.0
          : index / (values.length - 1) * size.width;
      final y =
          size.height -
          (values[index] / (maxValue == 0 ? 1 : maxValue) * size.height);
      if (index == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _TrendPainter oldDelegate) =>
      oldDelegate.queries != queries || oldDelegate.blocked != blocked;
}

class _AdGuardServerDialog extends StatefulWidget {
  final _AdGuardConfig initial;
  const _AdGuardServerDialog({required this.initial});
  @override
  State<_AdGuardServerDialog> createState() => _AdGuardServerDialogState();
}

class _AdGuardServerDialogState extends State<_AdGuardServerDialog> {
  late final TextEditingController url;
  late final TextEditingController user;
  late final TextEditingController password;
  bool obscure = true;
  @override
  void initState() {
    super.initState();
    url = TextEditingController(text: widget.initial.baseUrl);
    user = TextEditingController(text: widget.initial.username);
    password = TextEditingController(text: widget.initial.password);
  }

  @override
  void dispose() {
    url.dispose();
    user.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.himitsu;
    return AlertDialog(
      title: Text(s.adguardServers),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: url,
              decoration: InputDecoration(
                labelText: s.serverUrl,
                hintText: 'https://adguard.example.com',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: user,
              decoration: InputDecoration(labelText: s.username),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: password,
              obscureText: obscure,
              decoration: InputDecoration(
                labelText: s.password,
                helperText: s.pick(
                  '密码只保留到本次 App 运行结束，不写入普通配置。',
                  '密碼僅保留到本次 App 執行結束，不寫入一般設定。',
                  'Password is kept for this app session only and is not written to regular preferences.',
                ),
                suffixIcon: IconButton(
                  onPressed: () => setState(() => obscure = !obscure),
                  icon: Icon(obscure ? Icons.visibility : Icons.visibility_off),
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            _AdGuardConfig(
              baseUrl: url.text,
              username: user.text,
              password: password.text,
            ),
          ),
          child: Text(s.connect),
        ),
      ],
    );
  }
}

enum _AdGuardPageKind { logs, filters, clients, rewrites }

class AdGuardJsonListPage extends StatefulWidget {
  final _AdGuardConfig config;
  final _AdGuardPageKind kind;
  const AdGuardJsonListPage({
    super.key,
    required this.config,
    required this.kind,
  });
  @override
  State<AdGuardJsonListPage> createState() => _AdGuardJsonListPageState();
}

class _AdGuardJsonListPageState extends State<AdGuardJsonListPage> {
  bool loading = true;
  String? error;
  List<Map<String, dynamic>> rows = [];
  String query = '';
  String logFilter = 'all';

  @override
  void initState() {
    super.initState();
    _load();
  }

  String get _title => switch (widget.kind) {
    _AdGuardPageKind.logs => context.himitsu.queryLog,
    _AdGuardPageKind.filters => context.himitsu.filters,
    _AdGuardPageKind.clients => context.himitsu.clients,
    _AdGuardPageKind.rewrites => context.himitsu.rewrites,
  };

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final api = _AdGuardApi(widget.config);
      final data = switch (widget.kind) {
        _AdGuardPageKind.logs => await api.getJson(
          '/querylog',
          query: {'limit': 100},
        ),
        _AdGuardPageKind.filters => await api.getJson('/filtering/status'),
        _AdGuardPageKind.clients => await api.getJson('/clients'),
        _AdGuardPageKind.rewrites => await api.getData('/rewrite/list'),
      };
      rows = _normalize(data);
    } catch (e) {
      error = e.toString();
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  List<Map<String, dynamic>> _normalize(dynamic data) {
    dynamic value;
    switch (widget.kind) {
      case _AdGuardPageKind.logs:
        value = data is Map ? data['data'] : null;
        break;
      case _AdGuardPageKind.clients:
        value = data is Map ? data['clients'] : null;
        break;
      case _AdGuardPageKind.rewrites:
        value = data;
        break;
      case _AdGuardPageKind.filters:
        final map = data is Map ? data : const <String, dynamic>{};
        final filters = map['filters'] as List? ?? const [];
        final whitelist = map['whitelist_filters'] as List? ?? const [];
        final userRules = map['user_rules'] as List? ?? const [];
        value = [
          ...filters.map(
            (e) => e is Map
                ? {...e, '_kind': 'filter'}
                : {'value': e, '_kind': 'filter'},
          ),
          ...whitelist.map(
            (e) => e is Map
                ? {...e, '_kind': 'allowlist'}
                : {'value': e, '_kind': 'allowlist'},
          ),
          ...userRules.map((e) => {'rule': e, '_kind': 'custom'}),
        ];
        break;
    }
    if (value is Map) {
      return value.entries
          .map((e) => {'key': e.key, 'value': e.value})
          .toList();
    }
    if (value is List) {
      return value
          .map((e) => e is Map ? Map<String, dynamic>.from(e) : {'value': e})
          .toList();
    }
    return data is Map
        ? [Map<String, dynamic>.from(data)]
        : [
            {'value': data},
          ];
  }

  String _primary(Map<String, dynamic> row) {
    for (final key in const [
      'question',
      'name',
      'domain',
      'client',
      'url',
      'rule',
      'key',
    ]) {
      final value = row[key];
      if (value != null && value.toString().isNotEmpty) {
        if (value is Map && value['name'] != null)
          return value['name'].toString();
        return value.toString();
      }
    }
    return row.values.isEmpty ? '—' : row.values.first.toString();
  }

  String _text(dynamic value, [String fallback = '—']) {
    if (value == null || value.toString().trim().isEmpty) return fallback;
    if (value is List) return value.map((item) => item.toString()).join(', ');
    return value.toString();
  }

  String _questionName(Map<String, dynamic> row) {
    final question = row['question'];
    if (question is Map) {
      return _text(question['name'] ?? question['Name']);
    }
    return _text(question);
  }

  ({Color color, IconData icon, String label}) _logStatus(
    Map<String, dynamic> row,
  ) {
    final result = row['result'];
    final map = result is Map ? result : const <String, dynamic>{};
    final reason = _text(
      row['reason'] ?? map['reason'] ?? map['Reason'],
      '',
    ).toLowerCase();
    final status = _text(row['status'], '').toLowerCase();
    final filtered =
        map['is_filtered'] == true ||
        map['IsFiltered'] == true ||
        reason.startsWith('filtered') ||
        reason.contains('block') ||
        status.contains('filtered');
    final rewritten = reason.contains('rewrite') || status.contains('rewrite');
    if (rewritten) {
      return (
        color: Colors.blue,
        icon: Icons.alt_route_outlined,
        label: context.himitsu.pick('已重写', '已重寫', 'Rewritten'),
      );
    }
    if (filtered) {
      return (
        color: Colors.red,
        icon: Icons.block_outlined,
        label: context.himitsu.pick('已拦截', '已封鎖', 'Blocked'),
      );
    }
    return (
      color: const Color(0xff19b477),
      icon: Icons.check_circle_outline,
      label: context.himitsu.pick('已允许', '已允許', 'Allowed'),
    );
  }

  Widget _chip(String label, Color color, {IconData? icon}) => Chip(
    avatar: icon == null ? null : Icon(icon, size: 16, color: color),
    label: Text(label),
    visualDensity: VisualDensity.compact,
    side: BorderSide(color: color.withValues(alpha: .35)),
    backgroundColor: color.withValues(alpha: .1),
  );

  Widget _rowTile(Map<String, dynamic> row) {
    switch (widget.kind) {
      case _AdGuardPageKind.logs:
        final status = _logStatus(row);
        final question = row['question'];
        final type = question is Map
            ? _text(question['type'] ?? question['Type'], '')
            : '';
        final clientInfo = row['client_info'];
        final clientName = clientInfo is Map
            ? _text(clientInfo['name'], '')
            : '';
        final client = clientName.isNotEmpty
            ? clientName
            : _text(
                row['client'],
                context.himitsu.pick('未知客户端', '未知用戶端', 'Unknown client'),
              );
        final elapsed = row['elapsedMs'] ?? row['elapsed_ms'] ?? row['elapsed'];
        return ListTile(
          leading: CircleAvatar(
            backgroundColor: status.color.withValues(alpha: .12),
            foregroundColor: status.color,
            child: Icon(status.icon),
          ),
          title: Text(
            _questionName(row),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            [
              client,
              if (type.isNotEmpty) type,
              if (elapsed != null) '$elapsed ms',
            ].join(' · '),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: _chip(status.label, status.color),
          onTap: () => _showDetails(row),
        );
      case _AdGuardPageKind.filters:
        final kind = _text(row['_kind'], 'filter');
        final enabled = row['enabled'] != false;
        final isAllow =
            kind == 'allowlist' || _text(row['rule'], '').startsWith('@@');
        final isCustom = kind == 'custom';
        final color = !enabled
            ? Colors.grey
            : isAllow
            ? Colors.green
            : isCustom
            ? Colors.orange
            : Colors.red;
        final label = !enabled
            ? context.himitsu.pick('已停用', '已停用', 'Disabled')
            : isAllow
            ? context.himitsu.pick('允许', '允許', 'Allow')
            : isCustom
            ? context.himitsu.pick('自定义', '自訂', 'Custom')
            : context.himitsu.pick('拦截', '封鎖', 'Block');
        return ListTile(
          leading: CircleAvatar(
            backgroundColor: color.withValues(alpha: .12),
            foregroundColor: color,
            child: Icon(isAllow ? Icons.check_outlined : Icons.shield_outlined),
          ),
          title: Text(_text(row['name'] ?? row['rule'] ?? row['url'])),
          subtitle: Text(
            row['rules_count'] == null
                ? _text(
                    row['url'],
                    context.himitsu.pick(
                      '自定义过滤规则',
                      '自訂過濾規則',
                      'Custom filtering rule',
                    ),
                  )
                : context.himitsu.pick(
                    '${row['rules_count']} 条规则',
                    '${row['rules_count']} 條規則',
                    '${row['rules_count']} rules',
                  ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: _chip(label, color),
          onTap: () => _showDetails(row),
        );
      case _AdGuardPageKind.clients:
        final name = _text(
          row['name'],
          context.himitsu.pick('未命名客户端', '未命名用戶端', 'Unnamed client'),
        );
        return ListTile(
          leading: const CircleAvatar(child: Icon(Icons.devices_outlined)),
          title: Text(name),
          subtitle: Text(_text(row['ids'] ?? row['ip'] ?? row['client'])),
          trailing: row['use_global_settings'] == false
              ? _chip(
                  context.himitsu.pick('自定义', '自訂', 'Custom'),
                  Colors.deepPurple,
                )
              : null,
          onTap: () => _showDetails(row),
        );
      case _AdGuardPageKind.rewrites:
        return ListTile(
          leading: const CircleAvatar(child: Icon(Icons.alt_route_outlined)),
          title: Text(_text(row['domain'])),
          subtitle: Text(_text(row['answer'])),
          trailing: IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _deleteRewrite(row),
          ),
          onTap: () => _showDetails(row),
        );
    }
  }

  Future<void> _showDetails(Map<String, dynamic> row) async {
    final fields = <MapEntry<String, String>>[];
    switch (widget.kind) {
      case _AdGuardPageKind.logs:
        final result = row['result'];
        final resultMap = result is Map ? result : const <String, dynamic>{};
        fields.addAll([
          MapEntry(
            context.himitsu.pick('域名', '網域', 'Domain'),
            _questionName(row),
          ),
          MapEntry(
            context.himitsu.pick('客户端', '用戶端', 'Client'),
            _text(row['client']),
          ),
          MapEntry(
            context.himitsu.pick('时间', '時間', 'Time'),
            _text(row['time'] ?? row['T']),
          ),
          MapEntry(
            context.himitsu.pick('上游服务器', '上游伺服器', 'Upstream'),
            _text(row['upstream'] ?? row['Upstream']),
          ),
          MapEntry(
            context.himitsu.pick('处理时间', '處理時間', 'Elapsed'),
            '${_text(row['elapsedMs'] ?? row['elapsed_ms'] ?? row['elapsed'])} ms',
          ),
          MapEntry(
            context.himitsu.pick('处理原因', '處理原因', 'Reason'),
            _text(row['reason'] ?? resultMap['reason'] ?? resultMap['Reason']),
          ),
          MapEntry(
            context.himitsu.pick('命中规则', '命中規則', 'Matched rule'),
            _text(row['rule'] ?? resultMap['rule'] ?? resultMap['Rule']),
          ),
        ]);
        break;
      case _AdGuardPageKind.filters:
        fields.addAll([
          MapEntry(
            context.himitsu.pick('名称 / 规则', '名稱 / 規則', 'Name / rule'),
            _text(row['name'] ?? row['rule']),
          ),
          const MapEntry('URL', ''),
          MapEntry(
            context.himitsu.pick('规则数量', '規則數量', 'Rules'),
            _text(row['rules_count']),
          ),
          MapEntry(
            context.himitsu.pick('更新时间', '更新時間', 'Updated'),
            _text(row['last_updated']),
          ),
        ]);
        fields[1] = MapEntry('URL', _text(row['url']));
        break;
      case _AdGuardPageKind.clients:
        fields.addAll([
          MapEntry(
            context.himitsu.pick('名称', '名稱', 'Name'),
            _text(row['name']),
          ),
          MapEntry(
            context.himitsu.pick('标识', '識別碼', 'Identifiers'),
            _text(row['ids']),
          ),
          MapEntry(
            context.himitsu.pick('标签', '標籤', 'Tags'),
            _text(row['tags']),
          ),
          MapEntry(
            context.himitsu.pick('上游服务器', '上游伺服器', 'Upstreams'),
            _text(row['upstreams']),
          ),
        ]);
        break;
      case _AdGuardPageKind.rewrites:
        fields.addAll([
          MapEntry(
            context.himitsu.pick('域名', '網域', 'Domain'),
            _text(row['domain']),
          ),
          MapEntry(
            context.himitsu.pick('目标地址', '目標位址', 'Answer'),
            _text(row['answer']),
          ),
        ]);
        break;
    }
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_primary(row)),
        content: SingleChildScrollView(
          child: SizedBox(
            width: 480,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final field in fields)
                  if (field.value != '—' && field.value.isNotEmpty)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        field.key,
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                      subtitle: SelectableText(field.value),
                    ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(MaterialLocalizations.of(context).closeButtonLabel),
          ),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> get _visibleRows {
    if (widget.kind != _AdGuardPageKind.logs) return rows;
    final normalizedQuery = query.trim().toLowerCase();
    return rows.where((row) {
      final status = _logStatus(row).label;
      final matchesFilter = switch (logFilter) {
        'blocked' => status == context.himitsu.pick('已拦截', '已封鎖', 'Blocked'),
        'rewritten' =>
          status == context.himitsu.pick('已重写', '已重寫', 'Rewritten'),
        'allowed' => status == context.himitsu.pick('已允许', '已允許', 'Allowed'),
        _ => true,
      };
      if (!matchesFilter) return false;
      if (normalizedQuery.isEmpty) return true;
      final clientInfo = row['client_info'];
      final clientName = clientInfo is Map ? _text(clientInfo['name'], '') : '';
      return _questionName(row).toLowerCase().contains(normalizedQuery) ||
          _text(row['client'], '').toLowerCase().contains(normalizedQuery) ||
          clientName.toLowerCase().contains(normalizedQuery);
    }).toList();
  }

  Widget _loadedBody() {
    final visibleRows = _visibleRows;
    final list = visibleRows.isEmpty
        ? Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                rows.isEmpty
                    ? context.himitsu.pick(
                        '这里还没有数据',
                        '這裡還沒有資料',
                        'Nothing here yet',
                      )
                    : context.himitsu.pick(
                        '没有符合筛选条件的记录',
                        '沒有符合篩選條件的記錄',
                        'No matching records',
                      ),
                textAlign: TextAlign.center,
              ),
            ),
          )
        : RefreshIndicator(
            onRefresh: _load,
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: visibleRows.length,
              separatorBuilder: (_, __) => const Divider(height: 0),
              itemBuilder: (_, index) => _rowTile(visibleRows[index]),
            ),
          );
    if (widget.kind != _AdGuardPageKind.logs) return list;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: SearchBar(
            leading: const Icon(Icons.search),
            hintText: context.himitsu.pick(
              '搜索域名或客户端',
              '搜尋網域或用戶端',
              'Search domain or client',
            ),
            onChanged: (value) => setState(() => query = value),
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            children: [
              for (final option in <({String value, String label})>[
                (value: 'all', label: context.himitsu.pick('全部', '全部', 'All')),
                (
                  value: 'allowed',
                  label: context.himitsu.pick('已允许', '已允許', 'Allowed'),
                ),
                (
                  value: 'blocked',
                  label: context.himitsu.pick('已拦截', '已封鎖', 'Blocked'),
                ),
                (
                  value: 'rewritten',
                  label: context.himitsu.pick('已重写', '已重寫', 'Rewritten'),
                ),
              ]) ...[
                FilterChip(
                  label: Text(option.label),
                  selected: logFilter == option.value,
                  onSelected: (_) => setState(() => logFilter = option.value),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        Expanded(child: list),
      ],
    );
  }

  Future<void> _editCustomRules() async {
    final api = _AdGuardApi(widget.config);
    final data = await api.getJson('/filtering/status');
    if (!mounted) return;
    final rules = (data['user_rules'] as List? ?? const [])
        .map((e) => e.toString())
        .join('\n');
    final controller = TextEditingController(text: rules);
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          context.himitsu.pick('自定义过滤规则', '自訂過濾規則', 'Custom filtering rules'),
        ),
        content: SizedBox(
          width: 560,
          child: TextField(
            controller: controller,
            minLines: 12,
            maxLines: 22,
            decoration: InputDecoration(
              hintText: '||example.com^\n@@||allowed.example^',
              helperText: context.himitsu.pick(
                '每行一条 AdGuard 过滤规则。保存后会替换服务器上的自定义规则。',
                '每行一條 AdGuard 過濾規則。儲存後會取代伺服器上的自訂規則。',
                'One AdGuard rule per line. Saving replaces the server custom-rule list.',
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: Text(context.himitsu.pick('保存', '儲存', 'Save')),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result == null) return;
    final next = result
        .split(RegExp(r'\r?\n'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    await api.post('/filtering/set_rules', {'rules': next});
    await _load();
  }

  Future<void> _addFilterList() async {
    final name = TextEditingController();
    final url = TextEditingController();
    bool allowlist = false;
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            context.himitsu.pick('添加过滤订阅', '新增過濾訂閱', 'Add filter list'),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: InputDecoration(
                  labelText: context.himitsu.pick('名称', '名稱', 'Name'),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: url,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'URL',
                  hintText: 'https://example.com/filter.txt',
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: allowlist,
                onChanged: (value) => setDialogState(() => allowlist = value),
                title: Text(
                  context.himitsu.pick('作为允许列表', '作為允許清單', 'Use as allowlist'),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
            ),
            FilledButton(
              onPressed: () {
                final nextName = name.text.trim();
                final nextUrl = url.text.trim();
                final uri = Uri.tryParse(nextUrl);
                if (nextName.isEmpty || uri == null || !uri.hasAbsolutePath)
                  return;
                Navigator.pop(context, {
                  'name': nextName,
                  'url': nextUrl,
                  'whitelist': allowlist,
                });
              },
              child: Text(context.himitsu.pick('添加', '新增', 'Add')),
            ),
          ],
        ),
      ),
    );
    name.dispose();
    url.dispose();
    if (result == null) return;
    try {
      await _AdGuardApi(widget.config).post('/filtering/add_url', result);
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.himitsu.pick('过滤订阅已添加', '過濾訂閱已新增', 'Filter list added'),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _refreshFilterLists() async {
    try {
      final api = _AdGuardApi(widget.config);
      await Future.wait([
        api.post('/filtering/refresh', {'whitelist': false}),
        api.post('/filtering/refresh', {'whitelist': true}),
      ]);
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.himitsu.pick('过滤订阅已更新', '過濾訂閱已更新', 'Filter lists updated'),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _addRewrite() async {
    final domain = TextEditingController();
    final answer = TextEditingController();
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          context.himitsu.pick('添加 DNS 重写', '新增 DNS 重寫', 'Add DNS rewrite'),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: domain,
              decoration: InputDecoration(
                labelText: context.himitsu.pick('域名', '網域', 'Domain'),
                hintText: 'example.com',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: answer,
              decoration: InputDecoration(
                labelText: context.himitsu.pick('目标地址', '目標位址', 'Answer'),
                hintText: '192.0.2.1',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () {
              if (domain.text.trim().isEmpty || answer.text.trim().isEmpty)
                return;
              Navigator.pop(context, {
                'domain': domain.text.trim(),
                'answer': answer.text.trim(),
              });
            },
            child: Text(context.himitsu.pick('添加', '新增', 'Add')),
          ),
        ],
      ),
    );
    domain.dispose();
    answer.dispose();
    if (result == null) return;
    await _AdGuardApi(widget.config).post('/rewrite/add', result);
    await _load();
  }

  Future<void> _deleteRewrite(Map<String, dynamic> row) async {
    final domain = row['domain']?.toString();
    final answer = row['answer']?.toString();
    if (domain == null || answer == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          context.himitsu.pick(
            '删除 DNS 重写？',
            '刪除 DNS 重寫？',
            'Delete DNS rewrite?',
          ),
        ),
        content: Text('$domain → $answer'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.himitsu.pick('删除', '刪除', 'Delete')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _AdGuardApi(widget.config)
        .post('/rewrite/delete', {'domain': domain, 'answer': answer});
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return CommonScaffold(
      title: _title,
      actions: [
        if (widget.kind == _AdGuardPageKind.filters)
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'add') _addFilterList();
              if (value == 'rules') _editCustomRules();
              if (value == 'refresh') _refreshFilterLists();
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'add',
                child: Text(
                  context.himitsu.pick('添加过滤订阅', '新增過濾訂閱', 'Add filter list'),
                ),
              ),
              PopupMenuItem(
                value: 'rules',
                child: Text(
                  context.himitsu.pick(
                    '编辑自定义规则',
                    '編輯自訂規則',
                    'Edit custom rules',
                  ),
                ),
              ),
              PopupMenuItem(
                value: 'refresh',
                child: Text(
                  context.himitsu.pick('更新所有订阅', '更新所有訂閱', 'Update all lists'),
                ),
              ),
            ],
          ),
        if (widget.kind == _AdGuardPageKind.rewrites)
          IconButton(
            onPressed: _addRewrite,
            icon: const Icon(Icons.add),
            tooltip: context.himitsu.pick('添加重写', '新增重寫', 'Add rewrite'),
          ),
        IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
      ],
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(error!, textAlign: TextAlign.center),
              ),
            )
          : _loadedBody(),
    );
  }
}
