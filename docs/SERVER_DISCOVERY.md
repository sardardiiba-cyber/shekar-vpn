# Server Finder — integrated public-node discovery

Status: first Android implementation added. The app can manually fetch selected HTTPS text feeds, import compatible profiles into sing-box, list profiles, run opt-in HTTP proxy HEAD latency tests, and connect only after manual selection. Country lookup, download-speed tests, Clash YAML/sing-box JSON feed activation, and physical-device validation remain pending.

## Product layout

Shekar VPN will have two independent server areas:

1. **Subscription sources** — the existing curated source catalog in `config/server_sources.json`. It refreshes configured subscription feeds.
2. **Server Finder** — discovers public configurations from enabled public feeds, imports compatible node formats, deduplicates entries, tests them on the user's device, and presents results for manual selection.

Both areas use the same normalized server model and the same connection engine. The Finder is not a second VPN engine.

## ShadowShare research and integration boundary

The public [Pawdroid/ShadowShare repository](https://github.com/Pawdroid/ShadowShare) currently exposes a short README with store/download links and a claim that its node pool refreshes every six hours. The public README does not document a machine-readable feed/API, response schema, authentication method, or an open-source client implementation.

Therefore:
- Do not invent a ShadowShare API URL or scrape private app endpoints.
- Add ShadowShare as a research/integration candidate only.
- If its maintainers publish an official feed/export format, add it through a source adapter after checking its terms and format.
- Until then, users may import a subscription URL, text/Base64 file, QR code, or individual node link they are authorized to use, if the format is supported.
- Do not copy proprietary app code or assets.

## Fortiva official free-server source

The Android APK 2.9.0 and the upstream GPL-3.0 source identify three distinct routes:
- `/api/v1/configs/official`: a shared list of provider-operated Fortiva server links. The upstream client calls this route without a device-ID header.
- `/api/v1/configs/community`: user-shared public links, separate from the provider-operated pool.
- `/api/v1/configs/dedicated`: device-specific credentials and paths issued to that Fortiva installation. Shekar must not call this route or reuse another installation's credentials.

Shekar's Fortiva adapter calls only the HTTPS `/api/v1/configs/official` endpoint, extracts rows whose `type` is `free`, validates supported share-link schemes, deduplicates them, and imports them into the existing sing-box engine under a separate `fortiva-official` source ID. Premium rows are intentionally excluded. The adapter does not register a Fortiva device, send `X-Device-Id`, request dedicated credentials, or bypass a Premium key.

This is a compatibility experiment against an endpoint used by Fortiva's own client, not an official partnership or an API availability guarantee. Fortiva's current Terms of Service say device registration is required and prohibit reselling or redistributing the service without authorization. Therefore the adapter is feature-gated OFF by default (`enabled = false`) and must not be enabled until Fortiva gives written permission for use from a third-party client. The endpoint response and successful traffic through every imported node also require live-device verification. If Fortiva changes its API, blocks third-party clients, or its terms do not permit this use, keep the adapter disabled rather than imitate or bypass its app authentication.

Fortiva-operated servers are not the same as a private dedicated server for a Shekar user. Fortiva remains the VPN operator and may apply its free-plan allowance and service/privacy terms. A successful latency probe does not establish that the operator cannot see connection metadata.

## Faster server checks

- The Fortiva official pool is fetched and shown before community feeds are refreshed.
- Independent public feed downloads run concurrently; profile imports remain serialized to avoid races in the native sing-box profile store.
- Proxy-path checks use bounded concurrency 8 and a 4-second per-node timeout instead of concurrency 3 and 8 seconds.
- Candidate rows remain visible while tests stream in; successful results are sorted ahead of untested nodes, and confirmed failures are removed from the selectable list.
- This is a first-pass latency/connectivity filter, not a full download-speed benchmark. A user can select a still-untested node while the batch continues. Full DNS/traffic verification remains a separate release gate.

## Discovery pipeline

1. Load only source URLs explicitly listed in the source catalog.
2. Fetch with HTTPS, strict timeouts, response-size limits, and redirect limits.
3. Run the lightweight app parser for supported share links, then pass the fetched body to the native sing-box importer for its supported formats.
4. Replace profiles from a source only after the new import returns at least one profile; preserve the previous source profiles when no compatible profile is found.
5. Store imported profiles in the native sing-box profile store with source attribution.
6. Mark all public community nodes as untrusted; do not infer trust from stars, ping, country, or a successful test.
7. Show candidates and require explicit manual selection. No automatic connection.

## Tests and result labels

Each server row should show:

- Country/region: resolved from endpoint IP using a local GeoIP database where licensing permits; show “نامشخص” when unavailable. Never guess from a hostname.
- Protocol: parsed from the config.
- Latency: currently measured with an HTTP HEAD request through the sing-box proxy core (`proxyHead`), with bounded concurrency and timeout. This tests the proxy path rather than ICMP or only an open TCP port.
- Connectivity: a real HTTP probe through the proxy, not just an open TCP port.
- Download speed: optional, user-triggered test using a clearly stated test size and destination. It consumes data and may consume the public node's bandwidth.
- Last checked time and test failure reason.
- Source name and untrusted-source warning.

Use repeated samples (for example, three attempts) and show median latency plus a stability indicator. A timeout or failed real proxy request means “unavailable”; do not show a fabricated ping. Results are specific to the user's current network and may differ by country, ISP, and time.

## User experience

- Search and filter by country, protocol, source, latency, and availability.
- Sort by lowest latency, successful connectivity, or measured download speed.
- Favorites and manually hidden nodes.
- Manual refresh and a configurable periodic refresh.
- Current first version offers a bounded “Test servers” batch (up to 100 profiles) with concurrency 3 and an 8-second per-test timeout; the user can stop the batch. Foreground/background safeguards remain to be added.
- Select a row to inspect details; user must explicitly press Connect.
- A selected node is passed to the shared tunnel engine only after config validation and OS VPN permission.
- Show a clear warning before first use of a public/untrusted node. Never mark it “safe” or “family-safe”.

## Privacy and abuse safeguards

- No browsing-history collection and no analytics by default.
- Do not upload node credentials or subscription URLs to a central service.
- Store imported credentials in platform secure storage; never write them to logs or public Git.
- Avoid sending endpoint IPs to third-party geolocation APIs; prefer a locally stored GeoIP database with a reviewed license.
- Download tests must be opt-in and disclose data usage.
- Rate-limit source refreshes and tests; do not hammer public endpoints.
- Never auto-connect, auto-share, or publish imported node credentials.
- Do not test endpoints in a way that sends arbitrary payloads or scans unrelated ports.

## Compatibility with NPV Tunnel

NPV Tunnel documents support for VLESS, VMess, Trojan, Shadowsocks, Hysteria2, WireGuard, SSH, SOCKS, HTTP and custom Xray JSON. Shekar's first implementation should only list a protocol as connectable after its own selected core has passed integration tests. Initial target candidates are Xray-compatible VLESS, VMess, Trojan and Shadowsocks; Hysteria2 and WireGuard require explicit core support and separate tests.

NPV Tunnel is a separate client and does not provide the underlying servers. Shekar will implement its own importer and tunnel engine; it will not silently depend on NPV Tunnel being installed.

## Acceptance criteria

- Import at least one supported feed and preserve source attribution.
- Replace a source's previous profiles only after a successful non-empty import.
- Display country only when resolved with a documented method.
- Show latency only after a real protocol-aware probe; distinguish latency from download speed.
- Correctly mark dead, expired, malformed and unsupported entries.
- Manual selection is required before connecting.
- Verify DNS routing, tunnel traffic, disconnect behavior and leak protection on a real Android device before calling the feature ready.
