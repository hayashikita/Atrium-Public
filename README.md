# Atrium

[中文版(Simplified Chinese)](README_zh_CN.md)


Atrium is an open-source network and self-hosted tools console for Android and desktop platforms. The public distribution is formally identified as **Atrium (Public)** in application details, while the product and interface use the shorter Atrium brand.

## Features

- VPN client powered by FlClash and mihomo.
- Per-app routing with multi-select assignment.
- AdGuard Home dashboard, query log, filters, clients, and DNS rewrites.
- Gallery with saved SSH terminals and multi-account AList file management.
- Material-style adaptive interface with multilingual support.
- No private servers, accounts, credentials, or preconfigured personal services.

## Gallery

- Terminal: saved SSH connections, host-fingerprint verification, and interactive remote terminal sessions.
- AList: multiple account profiles, browsing, opening files, creating folders, and deletion for user-owned AList instances.
- Additional self-hosted tools will be added as independent Gallery modules.

Connection passwords are stored through the operating system's protected credential store. Atrium does not include or transmit preconfigured accounts.

## Identity

- Product name: Atrium
- Distribution name: Atrium (Public)
- Android application ID: `tech.himitsuincident.atrium`
- Initial public version: `1.0.0+1`

## Build from source

1. Install Flutter 3.44.4, Java 17, Go 1.26.4, and Android NDK r28c.
2. Initialize the core source when required by the target build.
3. Install Flutter dependencies.
4. Run the platform build through `setup.dart` or the included GitHub Actions workflow.

## Open-source foundations

Atrium builds on FlClash, mihomo, and other projects listed in the application's third-party section. Their respective licenses and notices remain applicable.

## License

Atrium is distributed under GPL-3.0. See [LICENSE](LICENSE).
