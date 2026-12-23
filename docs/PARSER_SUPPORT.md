# Server configuration parser

Status: initial parser foundation; this is **not** a VPN tunnel engine and parsing is not a reachability or safety test.

## Supported inputs

- VLESS share links with UUID, host, port and common query metadata.
- VMess links carrying Base64-encoded JSON.
- Trojan links with password, host and port.
- Shadowsocks SIP002 links and legacy Base64 links.
- Subscription text containing one supported share link per line; a Base64-wrapped text list is decoded when recognizable.

## Validation and limits

- Maximum subscription input: 1 MiB.
- Maximum entries per subscription: 2,000.\n- Maximum individual share link: 16 KiB.
- Maximum individual link: 16 KiB.
- Host and port are checked; ports must be in the range 1–65535.
- VLESS and VMess identifiers are checked as UUIDs.
- Malformed and unsupported lines are skipped in subscription mode; direct single-link parsing returns a safe parse error without echoing credentials. URL-safe unpadded Base64 subscription text is accepted when it decodes to recognizable links.
- Duplicate links are removed by a stable local fingerprint.
- The parser never executes downloaded data and never tests arbitrary ports.

## Important boundaries

- A parsed link may be expired, unreachable, malicious, or operated by an unknown party.
- Parsing does not establish protocol compatibility with the eventual tunnel core.
- No credentials should be logged, uploaded, or committed to the repository.
- The current implementation does not parse Clash YAML, sing-box JSON, Hysteria2, WireGuard, SSH, or arbitrary JSON profiles. Those need dedicated parsers and matching engine support.
- Server names, endpoint country, latency, and speed are not verified by this parser.

## Tests

The server parser test file covers representative links, malformed credentials and percent-encoding, port bounds, source attribution, deduplication, URL-safe Base64 subscription text and oversized links. The GitHub Actions workflow runs these tests before building the debug APK.
