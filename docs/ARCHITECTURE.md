# Architecture and implementation plan

## Initial direction

- Shared UI: Flutter/Dart.
- Android: Android VPNService integration with a maintained, audited tunnel core.
- Windows: a separately packaged tunnel service/driver integration; Flutter UI alone cannot create a system VPN tunnel.
- Other targets: assess native VPN APIs and signing/distribution requirements individually; do not promise parity until tested.

## Tunnel engine decision\n\nSee [TUNNEL_ENGINE_EVALUATION.md](TUNNEL_ENGINE_EVALUATION.md) for the current Android engine candidate, GPL obligations, Windows limitations and release gates. Android is the first implementation target; Windows is a separate milestone and must not be described as a full VPN until a real system tunnel is implemented and tested.\n\n## Connection lifecycle

1. Load a server profile from a trusted source or user import.
2. Validate protocol, endpoint, certificate/public-key material and expiry.
3. Obtain explicit user consent for the OS VPN permission.
4. Start the native tunnel and wait for a positive health signal.
5. Report Connected only after the OS tunnel and traffic probe both succeed.
6. On failure, stop the tunnel and report Disconnected; never display a fake success state.

## Server discovery and selection

- Keep the existing curated subscription catalog and a separate Server Finder view; both feed one normalized server model and one tunnel engine.
- Discover nodes only from explicitly configured public feeds or user-imported sources.
- Parse supported formats safely, deduplicate, preserve source attribution, and mark public nodes untrusted.
- Measure protocol-aware proxy latency and real proxied HTTP connectivity; ICMP ping is supplemental only. Measure download speed only after explicit user action because it consumes data.
- Resolve country with a licensed local GeoIP database; show unknown rather than guessing.
- Require manual user selection and confirmation. No auto-connect to public nodes.
- ShadowShare is a candidate source adapter, not an available API yet: its public GitHub README does not document a machine-readable feed or API. Do not scrape private app endpoints.

## Free infrastructure reality

The client can be free and open source. VPN server compute and bandwidth are separate costs. Free tiers may be limited, change terms, sleep, or be withdrawn. This project will not scrape random proxy lists or claim unlimited free service.

## Family safety baseline

- No browsing-history collection.
- No analytics or advertising SDK by default.
- Keep secrets out of the repository and logs.
- Prefer reviewed server operators; explain that the VPN operator can observe connection metadata.
- Add DNS leak and kill-switch tests before calling a release family-ready.

## Release gates

A release must pass static analysis, unit tests, native permission tests, DNS leak checks, reconnect/failure tests, and a manual review of third-party licenses. APK and Windows installer signing must use owner-controlled keys stored outside GitHub source.
