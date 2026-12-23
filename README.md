# Shekar VPN

A family-oriented, open-source VPN client project targeting Android and Windows first, with an extensible path to other platforms.

> **Status: early development.** This repository is a project scaffold, not a working VPN yet. No server is bundled, and the interface must not claim a connection until a real tunnel has been established and verified.

## Project goals

- Persian-first, right-to-left interface.
- Android and Windows as the first supported targets; other platforms are evaluated separately.
- Prefer free and open-source components and infrastructure.
- Support vetted server sources and user-managed server configuration.
- Do not silently route family members through unknown public proxies.
- Minimize telemetry and never log browsing destinations.

## Planned milestones

1. Flutter application foundation and Persian UI.
2. Secure native tunnel integration for Android and Windows.
3. Server-source format, health checks, and configuration validation.
4. Server Finder: aggregate public feeds, deduplicate nodes, test latency/connectivity, resolve country, and let the user choose manually.
4. DNS leak protection, kill switch where supported, and privacy review.
5. Reproducible builds and device testing.

## Important limitations

Free cloud accounts do not provide guaranteed free VPN bandwidth. A public configuration is not automatically trustworthy. The project will only label a server as trusted after its operator and security properties have been reviewed. Do not put private keys, credentials, or personal configuration links in this public repository.

## Repository layout

- `lib/` — Flutter application code.
- `config/` — non-secret example configuration, server-source catalog and discovery defaults.
- `docs/` — architecture, security, build notes, [public free-server source review](docs/FREE_SERVER_SOURCES.md) and [Server Finder specification](docs/SERVER_DISCOVERY.md).

## License

License selection and third-party notices must be completed before distributing builds. Any reused code must retain its original license and notices.
