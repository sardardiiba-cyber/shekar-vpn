# Public free VPN source research

Research date: 2026-12-23

## Scope and conclusion

A GitHub search is not an exhaustive inventory of all public repositories. Search results change continuously, and public node feeds can disappear or change ownership. This first pass identified several maintained subscription aggregators. They are catalogued as **untrusted sources**, not as approved family VPN servers.

A public node being listed or passing a connectivity test does not prove who operates it, what they log, or whether it is safe. A proxy operator can observe connection metadata and may see unencrypted traffic. Do not use these feeds for banking, email, password resets, private family accounts, or other sensitive activity.

## Sources catalogued

| Source | Feed | What was found | Decision |
| --- | --- | --- | --- |
| [Barabama/FreeNodes](https://github.com/Barabama/FreeNodes) | [Merged Clash YAML](https://raw.githubusercontent.com/Barabama/FreeNodes/main/nodes/merged.yaml) | Aggregates multiple public sites; README describes deduplication, removing stale sources and TCP checks. It explicitly says TCP checks do not prove proxy forwarding works. | Catalogued, disabled |
| [NodesRadar](https://github.com/nodesradar/nodesradar-en) | [sing-box JSON](https://radarhub.top/sing-box.json) · [V2Ray list](https://radarhub.top/v2ray.txt) | Reports selected node tests every six hours from Germany and Singapore; says public node operators are unknown. | Catalogued, disabled |
| [Pawdroid/Free-servers](https://github.com/Pawdroid/Free-servers) | [Subscription](https://raw.githubusercontent.com/Pawdroid/Free-servers/main/sub) | Publishes public configurations and client guidance; its README warns nodes may fail depending on location and provider status. | Catalogued, disabled |
| [BIN-Network/Free-VPN-Configs](https://github.com/BIN-Network/Free-VPN-Configs) | [All configs](https://raw.githubusercontent.com/BIN-Network/Free-VPN-Configs/main/catalog/all.txt) | Documents repeated live-core checks, verification timestamps and short expiry; the project itself warns that checks do not guarantee anonymity or safety. | Catalogued, disabled |
| [0xRadikal/Free-v2ray-Configs](https://github.com/0xRadikal/Free-v2ray-Configs) | [Top 100](https://raw.githubusercontent.com/0xRadikal/Free-v2ray-Configs/main/top100.txt) | Claims frequent updates and client-level request checks; independent operator/privacy verification is still absent. | Catalogued, disabled |

## Other repositories screened but not selected as trusted server providers

- [Au1rxx/free-vpn-subscriptions](https://github.com/Au1rxx/free-vpn-subscriptions): advertises hourly tested public configurations but also prominently promotes a separate commercial VPN app; public operators remain unknown, so it is not enabled.
- [GFW-knocker/MahsaNG](https://github.com/GFW-knocker/MahsaNG): a free/decentralized VPN client ecosystem, but its README says parts of authentication/config encryption are closed-source and depend on its own service; it is not a drop-in source of independently vetted servers for Shekar.
- [sharkDoor/vpn-free-nodes](https://github.com/sharkDoor/vpn-free-nodes): collects public nodes and links to external signup/promotional services; not selected for family-safe defaults.

## Projects reviewed for implementation ideas

- [Hiddify](https://github.com/hiddify/hiddify-app): cross-platform client with multiple protocols and optional free profiles/WARP/Psiphon integrations. Its open-source client is useful as a protocol and UX reference; this does not mean every included route is a separately verified public VPN server.
- [Kumo](https://github.com/AbolDev/kumo-client): open-source multi-platform client that combines sing-box and Xray and supports subscriptions and public nodes. Its README discloses anonymous usage/crash reporting options; review its privacy choices and GPL-3.0 obligations before reusing code.
- [Nebula VPN](https://github.com/Parsabrg/nebula-vpn): self-hosted architecture with a public free-subscription mode described in its README. A self-hosted server still requires a VPS/domain and is not automatically free to operate.

## Integration rules for Shekar VPN

1. Keep all public feeds disabled by default.
2. Never auto-connect to a newly discovered public endpoint.
3. Before offering a feed, parse it in an isolated validation step, enforce size and protocol limits, reject malformed or dangerous configurations, and show the source and operator warning.
4. Test real tunnel traffic, DNS routing, TLS validation and leak behavior; a successful TCP handshake or ping is insufficient.
5. Give the user a per-source enable/disable switch and a clear last-checked timestamp.
6. Do not store subscription URLs containing personal tokens in this public repository.
7. Do not label public community nodes as trusted or family-safe. Only a server whose operator and privacy policy have been independently reviewed may receive a trusted label.

## Important limitation

This repository is currently an early Flutter scaffold without a working native VPN tunnel or subscription importer. The source catalog is metadata for future integration; it does not make the listed servers connectable from the current app and it does not bundle credentials or promise uptime.
