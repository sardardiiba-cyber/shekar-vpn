# Tunnel engine evaluation

Updated: 2026-12-23

## Decision for the next implementation milestone

Android integration spike implemented with the pinned `sing_box: 1.1.1` package and an app-owned adapter at `lib/tunnel/tunnel_engine.dart`. The app requests notification permission and uses the plugin's explicit Android VPN permission flow. Real-device traffic verification remains pending. Keep the engine behind this app-owned interface so the Flutter UI and normalized server model do not depend directly on one plugin's API.

The current candidate is the `sing_box` Flutter package (1.1.x):
- Android uses the Android `VpnService` mechanism and a foreground service.
- It exposes connection state, traffic statistics, server checks and supported share-link/config helpers.
- It requires Flutter 3.29+ / Dart 3.7+ and Android API 24+.
- The package and bundled sing-box core are GPL-3.0-or-later. If distributed, the app must meet GPL source and notice obligations.
- Its native Android library is large (approximately 85 MB AAR across the package's documented native downloads); debug APK size must be measured after integration.
- It is a third-party Flutter wrapper, not an official SagerNet-maintained Flutter package. The core itself is sing-box.

The dependency and basic manual connect/disconnect path are now wired into the app. This is an integration milestone, not yet a claim that the app reliably carries user traffic on a physical device. Before calling the Android integration release-ready, verify:
1. dependency and native artifact integrity / reproducible version pinning;
2. Android permission and foreground-notification lifecycle;
3. a real device test with a known, controlled server;
4. traffic through the tunnel, DNS behavior, reconnect and stop/failure handling;
5. exact GPL and upstream naming/attribution notices.

## Licensing and size\n\nThe repository now uses GPL-3.0-or-later because the selected Flutter wrapper and bundled sing-box core are GPL-3.0-or-later. Preserve the upstream notices and the sing-box naming clause; the app is not affiliated with SagerNet. The Android native AAR is approximately 85 MB before final APK packaging, and the core contributes roughly 60 MB per ABI. A universal debug APK may therefore be large; evaluate split APKs or an Android App Bundle for distribution.\n\n## Windows scope

Do not claim Windows VPN parity from the Android package. Its Windows target is listed as in development.

A separate package, `flutter_sing_box`, currently advertises Android and Windows support. Its Windows integration hosts sing-box as a system service and manages the Windows system proxy; this is not automatically equivalent to a full system-level VPN tunnel or a Windows TUN adapter. Evaluate that mode separately and clearly label its routing scope. Do not silently substitute system-proxy mode for a full VPN.

## Why not wire the engine directly into the UI?

- Keep server parsing, source trust, engine lifecycle and presentation independently testable.
- Never log raw share links, UUIDs, passwords or generated sing-box JSON.
- Only report Connected after native service state and a real proxied traffic check both succeed.
- Public free nodes remain untrusted and require manual selection and confirmation.
- No automatic connection or speed test on imported public nodes.

## Immediate implementation sequence

1. Pin and integrate the Android engine candidate behind an app-owned interface.
2. Add explicit initialization, permission request, connect, disconnect and status-stream handling.
3. Convert only validated supported profiles to engine configs; reject unsupported or ambiguous parameters.
4. Add safe diagnostics that redact all credentials and raw configuration.
5. Keep the UI in a non-connected state until device-level verification is complete.
6. Plan Windows as a separate milestone after Android tunnel validation.
