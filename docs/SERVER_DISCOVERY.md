# Server Finder — integrated public-node discovery

Status: product/engineering specification. The current Flutter scaffold does not yet implement discovery, protocol parsing, network tests, or VPN tunnel connections.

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

## Discovery pipeline

1. Load only source URLs explicitly listed in the source catalog or entered by the user.
2. Fetch with HTTPS, strict timeouts, response-size limits, redirect limits, and content-type checks.
3. Parse supported formats in an isolated parser: VLESS, VMess, Trojan, Shadowsocks, and later other formats only after the tunnel core supports them.
4. Reject malformed, unsupported, expired, oversized, or duplicate entries. Never execute downloaded content as code.
5. Normalize each configuration and keep its source attribution.
6. Mark all public community nodes as `untrusted_public_operators`; do not infer trust from stars, ping, country, or a successful test.
7. Show the candidate list. No automatic connection.

## Tests and result labels

Each server row should show:

- Country/region: resolved from endpoint IP using a local GeoIP database where licensing permits; show “نامشخص” when unavailable. Never guess from a hostname.
- Protocol: parsed from the config.
- Latency: measured with a protocol-aware connection/handshake and a small request through the proxy core. Raw ICMP ping is only supplemental because many endpoints block it.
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
- “Test selected” and “Test all” with concurrency limits, cancellation, and battery/data safeguards.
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
- Parse and deduplicate entries deterministically.
- Display country only when resolved with a documented method.
- Show latency only after a real protocol-aware probe; distinguish latency from download speed.
- Correctly mark dead, expired, malformed and unsupported entries.
- Manual selection is required before connecting.
- Verify DNS routing, tunnel traffic, disconnect behavior and leak protection on a real Android device before calling the feature ready.
