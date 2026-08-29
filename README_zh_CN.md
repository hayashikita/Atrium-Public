# Atrium

Atrium 是一个面向 Android 与桌面平台的开源网络及自托管工具控制台。公开发行版只会在应用详情中标记正式名称 **Atrium (Public)**，README、首页、Me 页面和其他日常界面统一使用 Atrium 品牌。

## 功能

- 基于 FlClash 与 mihomo 的 VPN 客户端。
- 支持多选批量设置的应用分流。
- AdGuard Home 仪表盘、查询日志、过滤规则、客户端和 DNS 重写。
- Gallery 自托管工具入口，首批模块为 Terminal 与 AList。
- Material 风格的自适应多语言界面。
- 不包含私人服务器、预置账户、凭据或个人服务配置。

## Gallery 路线

- Terminal：保存 SSH 连接并打开交互式远程终端。
- AList：保存多个账户档案并管理用户自己的 AList 文件。
- 其他自托管工具会以独立 Gallery 模块继续加入。

## 应用身份

- 产品名称：Atrium
- 发行版名称：Atrium (Public)
- Android 包名：`tech.himitsuincident.atrium`
- 首个公开版本：`1.0.0+1`

## 从源码构建

1. 安装 Flutter 3.44.4、Java 17、Go 1.26.4 和 Android NDK r28c。
2. 按目标平台需要初始化核心源码。
3. 安装 Flutter 依赖。
4. 使用 `setup.dart` 或仓库中的 GitHub Actions 工作流构建。

## 开源基础

Atrium 基于 FlClash、mihomo 及应用“第三方项目”页面列出的其他开源项目构建，各项目原有许可证和声明继续适用。

## 许可证

Atrium 使用 GPL-3.0 发行，详见 [LICENSE](LICENSE)。
