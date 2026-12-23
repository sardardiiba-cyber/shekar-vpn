# Shekar VPN

A family-oriented, open-source VPN client project targeting Android and Windows first, with an extensible path to other platforms.

> **Status: early development.** The Android app now includes a first sing-box tunnel integration and a manual share-link connection flow. It has not yet passed real-device traffic, DNS-leak, or kill-switch testing. No VPN server is bundled.

## Project goals

- Persian-first, right-to-left interface.
- Android and Windows as the first supported targets; other platforms are evaluated separately.
- Prefer free and open-source components and infrastructure.
- Support vetted server sources and user-managed server configuration.
- Do not silently route family members through unknown public proxies.
- Minimize telemetry and never log browsing destinations.

## Current app

The Flutter interface has three sections:

1. **Connection** — Android sing-box engine initialization, manual share-link import, an explicit warning for unknown operators, and connect/disconnect controls. Windows is not implemented yet.
2. **Subscription Sources** — manual HTTPS refresh of selected text feeds, parsing, and import into the native sing-box profile store. Repeated refreshes replace profiles from that source only after a successful import.
3. **Server Finder** — loads imported profiles, lets the user select one, and runs an opt-in HTTP HEAD probe through the proxy core (limited concurrency and a bounded batch). A successful probe is not a trust or privacy rating.

The Android tunnel integration and discovery UI are early implementations, not a verified release. Real-device traffic, DNS, IPv4/IPv6, reconnect and kill-switch behaviour remain unverified. Country and download speed are not shown because those measurements are not implemented. A connected service state or successful proxy probe does not prove that all traffic and DNS are correctly routed.

## Automated Android build

GitHub Actions workflow: [Flutter Android CI](.github/workflows/flutter-android.yml).

On pushes and pull requests to `main`, the workflow:
- Sets up Flutter and Java.
- Generates the Android platform folder if it is missing.
- Runs `flutter pub get`, `flutter analyze`, and `flutter test`.
- Builds a debug APK and uploads it as a workflow artifact.

The APK is available from the successful workflow run's **Artifacts** section. A successful CI build is not evidence that the VPN tunnel works on a physical device.

## Milestones

1. Flutter foundation, Persian UI, widget tests, and automated Android build.
2. Safe parsers and normalized server configuration model with unit tests.
3. Android sing-box integration and manual connect/disconnect flow (implemented; physical-device verification pending).
4. Manual feed refresh, native profile import, server list, opt-in proxy HTTP latency probe, and manual selection (first implementation added; CI and device testing pending).
5. Verify real proxied traffic, DNS behaviour, reconnect/failure handling, and Android kill-switch settings on physical devices.
6. Implement a separate Windows tunnel adapter; do not treat a system proxy as a full VPN.
7. Add locally licensed GeoIP country lookup and opt-in download-speed tests with data-use disclosure.
7. DNS leak protection, kill switch where supported, privacy review, and reproducible release builds.

## Important limitations

Free cloud accounts do not provide guaranteed free VPN bandwidth. A public configuration is not automatically trustworthy. The project will only label a server as trusted after its operator and security properties have been reviewed. Do not put private keys, credentials, or personal configuration links in this public repository.

## Repository layout

- `lib/` — Flutter application code.
- `test/` — widget and server-parser tests.
- `.github/workflows/` — automated checks and Android build.
- `lib/server/` — normalized server model, share-link parser and manual feed fetcher.
- `lib/tunnel/` — app-owned tunnel engine adapter.
- `config/` — non-secret example configuration, server-source catalog and discovery defaults.
- `docs/` — architecture, security, build notes, [public free-server source review](docs/FREE_SERVER_SOURCES.md), [Server Finder specification](docs/SERVER_DISCOVERY.md), [parser support](docs/PARSER_SUPPORT.md), and [tunnel engine evaluation](docs/TUNNEL_ENGINE_EVALUATION.md).

## License

This project is licensed under **GPL-3.0-or-later**. This choice is required by the integrated `sing_box` Flutter plugin and bundled sing-box core. Preserve upstream copyright and third-party notices. The app is not affiliated with or endorsed by SagerNet. See [LICENSE](LICENSE), [third-party notices](THIRD_PARTY_NOTICES.md), and [tunnel engine evaluation](docs/TUNNEL_ENGINE_EVALUATION.md).
