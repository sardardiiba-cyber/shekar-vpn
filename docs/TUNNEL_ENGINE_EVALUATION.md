# Tunnel engine evaluation

Updated: 2026-12-23

## Android integration

The Android integration spike uses the pinned `sing_box: 1.1.1` package and the app-owned adapter at `lib/tunnel/tunnel_engine.dart`.

- Android uses the platform `VpnService` and a foreground service.
- The package exposes tunnel status, traffic statistics, server checks and supported share-link/config helpers.
- It requires Flutter 3.29+ / Dart 3.7+ and Android API 24+.
- The native Android AAR is approximately 85 MB before final APK packaging; the core contributes roughly 60 MB per ABI.
- The package is a community Flutter wrapper, not an official SagerNet-maintained Flutter package. The core itself is sing-box.
- The dependency and manual connect/disconnect path are wired into the app. Physical-device traffic verification is still pending.

The adapter requests Android notification permission, and the plugin requests the system VPN permission during connection. The app must not call this integration release-ready until it passes the checks below.

## Safety and privacy defaults

- Auto-connect on app start, auto-reconnect after disconnection, start-on-boot and socket bypass are explicitly disabled by the adapter.
- Public nodes require a manual user action and a warning confirmation. No public node is selected or connected automatically.
- The adapter does not log share links or credential-bearing configurations.
- The native plugin persists some settings and may retain active tunnel configuration in app-private storage. The final privacy notice and clear-data/removal tests must cover this behaviour.
- Android does not let the app silently enable the system-level **Block connections without VPN** option. The user must enable it in Android VPN settings. The app must not claim kill-switch protection before verifying that system setting.
- The UI currently displays native tunnel status only. It does not yet label a connection as internet-verified; a proxied HTTP and DNS verification step remains required.

## Licensing and size

The repository now uses GPL-3.0-or-later because the selected Flutter wrapper and bundled sing-box core are GPL-3.0-or-later. Preserve upstream copyright and third-party notices, including the sing-box naming clause. The app is not affiliated with or endorsed by SagerNet.

A universal debug APK may be large because native libraries are bundled for multiple ABIs. Evaluate split APKs or an Android App Bundle for distribution.

## Windows scope

The Android package does not provide Windows support. Windows requires a separate native adapter and a real TUN/Wintun or equivalent system-routing implementation. A Windows system-proxy mode is not automatically equivalent to a full system VPN. Do not claim Windows parity until routing, DNS, permissions, service lifecycle and leak behaviour are tested on Windows.

## Release verification gates

1. Confirm dependency version and native artifact checksums.
2. Test notification and VPN permission lifecycle on supported Android versions.
3. Test with a known, controlled server on a physical device.
4. Verify actual proxied HTTP traffic and DNS resolution; check IPv4 and IPv6 for leaks.
5. Test disconnect, network changes, permission revocation, app restart and device reboot.
6. Verify Android's user-controlled kill-switch setting separately.
7. Preserve GPL and upstream naming/attribution notices in all distributed builds.

## Implementation sequence

1. Keep the engine behind the app-owned adapter.
2. Add profile import and storage with explicit user control and secure handling of credentials.
3. Add protocol-aware latency checks and real proxied HTTP verification.
4. Add safe diagnostics that redact all credentials and raw configuration.
5. Implement the Windows tunnel adapter as a separate milestone.
6. Complete privacy, DNS leak, kill-switch and release reviews before family use.
