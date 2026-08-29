import 'package:flutter/material.dart';

enum HimitsuLanguage { zhHans, zhHant, en }

class HimitsuStrings {
  final HimitsuLanguage language;
  const HimitsuStrings(this.language);

  factory HimitsuStrings.of(BuildContext context) {
    final locale = Localizations.localeOf(context);
    if (locale.languageCode == 'zh') {
      final country = locale.countryCode?.toUpperCase();
      final script = locale.scriptCode;
      if (country == 'TW' ||
          country == 'HK' ||
          country == 'MO' ||
          script == 'Hant') {
        return const HimitsuStrings(HimitsuLanguage.zhHant);
      }
      return const HimitsuStrings(HimitsuLanguage.zhHans);
    }
    return const HimitsuStrings(HimitsuLanguage.en);
  }

  String pick(String zhHans, String zhHant, String en) => switch (language) {
    HimitsuLanguage.zhHans => zhHans,
    HimitsuLanguage.zhHant => zhHant,
    HimitsuLanguage.en => en,
  };

  String get vpn => pick('VPN', 'VPN', 'VPN');
  String get adGuard => 'AdGuard';
  String get gallery => 'Gallery';
  String get me => pick('我的', '我的', 'Me');
  String get connected => pick('已连接', '已連線', 'Connected');
  String get disconnected => pick('未连接', '未連線', 'Disconnected');
  String get proxyStatus => pick('连接状态', '連線狀態', 'Connection');
  String get nodes => pick('节点', '節點', 'Proxies');
  String get subscriptions =>
      pick('订阅与配置', '訂閱與設定檔', 'Subscriptions & profiles');
  String get subscriptionsDesc => pick(
    '添加、更新或导入自己的代理订阅',
    '新增、更新或匯入自己的代理訂閱',
    'Add, update or import your own proxy subscriptions',
  );
  String get appRouting => pick('应用分流', '應用分流', 'Per-app routing');
  String get appRoutingDesc => pick(
    '为每个应用选择直连、跟随规则或指定节点',
    '為每個 App 選擇直連、跟隨規則或指定節點',
    'Choose direct, normal routing, or a specified node for each app',
  );
  String get dns => 'DNS';
  String get dnsPreset => pick('DNS 预设', 'DNS 預設', 'DNS presets');
  String get dnsPresetDesc => pick(
    '一键使用常见 DoH 服务，也可进入高级设置',
    '一鍵使用常見 DoH 服務，也可進入進階設定',
    'One-tap presets for common DoH providers, with advanced settings available',
  );
  String get advanced => pick('高级设置', '進階設定', 'Advanced');
  String get dashboard => pick('详细状态', '詳細狀態', 'Detailed status');
  String get selectDns => pick('选择 DNS', '選擇 DNS', 'Choose DNS');
  String get mainlandHint => pick(
    '主要在中国大陆使用：阿里 DNS 或 DNSPod / DoHpub 通常延迟更低，国内 CDN 调度也更合适。',
    '主要在中國大陸使用：AliDNS 或 DNSPod / DoHpub 通常延遲更低，國內 CDN 調度也更合適。',
    'For use mainly in mainland China: Alibaba DNS or DNSPod / DoHpub usually have lower latency and better domestic CDN routing.',
  );
  String get globalHint => pick(
    '主要使用国际网络：Cloudflare 或 Google 通常更合适。',
    '主要使用國際網路：Cloudflare 或 Google 通常更合適。',
    'For international networks, Cloudflare or Google are usually more suitable.',
  );
  String get dnsDoesNotChooseProxy => pick(
    'DNS 不会替你选择 VPN 节点；代理规则仍由 VPN 配置决定。',
    'DNS 不會替你選擇 VPN 節點；代理規則仍由 VPN 設定決定。',
    'DNS does not choose VPN nodes for you; proxy rules are still determined by VPN configuration.',
  );
  String get apply => pick('应用', '套用', 'Apply');
  String get current => pick('当前', '目前', 'Current');
  String get custom => pick('自定义', '自訂', 'Custom');
  String get adguardServers => pick('服务器', '伺服器', 'Servers');
  String get addServer => pick('添加服务器', '新增伺服器', 'Add server');
  String get serverUrl => pick('服务器地址', '伺服器位址', 'Server URL');
  String get username => pick('用户名', '使用者名稱', 'Username');
  String get password => pick('密码', '密碼', 'Password');
  String get connect => pick('连接', '連線', 'Connect');
  String get refresh => pick('刷新', '重新整理', 'Refresh');
  String get protection => pick('保护', '防護', 'Protection');
  String get queries => pick('查询', '查詢', 'Queries');
  String get blocked => pick('已拦截', '已封鎖', 'Blocked');
  String get blockedPercent => pick('拦截率', '封鎖率', 'Blocked');
  String get queryLog => pick('查询日志', '查詢記錄', 'Query log');
  String get filters => pick('过滤规则', '過濾規則', 'Filters');
  String get clients => pick('客户端', '用戶端', 'Clients');
  String get rewrites => pick('DNS 重写', 'DNS 重寫', 'DNS rewrites');
  String get adguardSettings =>
      pick('AdGuard 设置', 'AdGuard 設定', 'AdGuard settings');
  String get notConfigured => pick('尚未配置', '尚未設定', 'Not configured');
  String get publicEdition => 'Atrium (Public)';
  String get selfHostedTools => pick('自托管工具', '自托管工具', 'Self-hosted tools');
  String get terminal => 'Terminal';
  String get terminalDesc => pick(
    '通过 SSH 连接和管理远程主机',
    '透過 SSH 連線與管理遠端主機',
    'Connect to and manage remote hosts over SSH',
  );
  String get alistDesc => pick(
    '连接自己的 AList 实例并管理文件',
    '連線自己的 AList 實例並管理檔案',
    'Connect to your AList instances and manage files',
  );
  String get comingSoon => pick('即将推出', '即將推出', 'Coming soon');
  String get publicEditionDesc => pick(
    '公开发行版，不包含私人服务器或预置账户。',
    '公開發行版，不包含私人伺服器或預設帳號。',
    'Public distribution without private servers or preconfigured accounts.',
  );
  String get online => pick('在线', '線上', 'Online');
  String get offline => pick('离线', '離線', 'Offline');
  String get account => pick('账户与偏好', '帳戶與偏好', 'Account & preferences');
  String get languageLabel => pick('语言', '語言', 'Language');
  String get theme => pick('主题', '主題', 'Theme');
  String get backup => pick('备份与恢复', '備份與還原', 'Backup & restore');
  String get developer => pick('高级工具', '進階工具', 'Advanced tools');
  String get about => pick('关于 Atrium', '關於 Atrium', 'About Atrium');
  String get sourceAcknowledgement => pick(
    'VPN 基于 FlClash / mihomo；AdGuard 模块参考 AdGuard Home Manager。',
    'VPN 基於 FlClash / mihomo；AdGuard 模組參考 AdGuard Home Manager。',
    'VPN is based on FlClash / mihomo; AdGuard module refers to AdGuard Home Manager.',
  );
}

extension HimitsuStringsContext on BuildContext {
  HimitsuStrings get himitsu => HimitsuStrings.of(this);
}
