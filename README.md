# Shekar VPN

A family-oriented, open-source VPN client project targeting Android and Windows first, with an extensible path to other platforms.

> **Status: early development.** The Android app includes a sing-box tunnel integration. The home screen is now simplified around one connect/disconnect control and separate dedicated/public server pickers. A user can import their own dedicated server share link/config; public feeds remain explicitly untrusted. Physical-device traffic, DNS-leak, reconnect and kill-switch testing are still required. No dedicated VPN server or static IP is bundled.

## Project goals

- Persian-first, right-to-left interface.
- Android and Windows as the first supported targets; other platforms are evaluated separately.
- Prefer free and open-source components and infrastructure.
- Support vetted server sources and user-managed server configuration.
- Do not silently route family members through unknown public proxies.
- Minimize telemetry and never log browsing destinations.

## Current app

The Flutter interface now has a minimal home screen:

- One large connect/disconnect control.
- A dedicated-server picker for user-provided share links/configs, stored separately from public feeds.
- A separate Fortiva official free-server picker is scaffolded and clearly labeled in the UI, but it does not fetch or connect while its adapter is disabled by default pending Fortiva's written permission for third-party client use (its current terms require device registration and prohibit redistribution without authorization).
- A public-server picker backed by the existing source catalog, with proxy-path latency checks and an explicit untrusted-operator warning.
- The last selected profile is restored from the native sing-box profile store after app restarts.
- Fortiva official servers are loaded before community sources; independent community feeds are downloaded concurrently.
- Server checks run with bounded parallelism and a shorter timeout, with results shown progressively.
- Advanced refresh, re-test and Android Quick Settings actions are tucked into the overflow menu.

Windows is not implemented yet.

The Android tunnel integration and discovery UI are early implementations, not a verified release. Fortiva official API compatibility is experimental and not endorsed by Fortiva. Real-device traffic, DNS, IPv4/IPv6, reconnect and kill-switch behaviour remain unverified. Country and download speed are not shown because those measurements are not implemented. A connected service state or successful proxy probe does not prove that all traffic and DNS are correctly routed.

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
