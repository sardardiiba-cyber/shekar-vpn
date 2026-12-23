enum ServerProtocol { vless, vmess, trojan, shadowsocks }

class ServerConfig {
  const ServerConfig({
    required this.id,
    required this.protocol,
    required this.host,
    required this.port,
    required this.name,
    required this.source,
    this.uuid,
    this.password,
    this.encryption,
    this.network,
    this.security,
    this.serverName,
    this.rawUri,
  });

  final String id;
  final ServerProtocol protocol;
  final String host;
  final int port;
  final String name;
  final String source;
  final String? uuid;
  final String? password;
  final String? encryption;
  final String? network;
  final String? security;
  final String? serverName;

  /// Kept only in memory for later adapter integration. Never log this value.
  final String? rawUri;

  bool get hasRequiredCredentials {
    switch (protocol) {
      case ServerProtocol.vless:
      case ServerProtocol.vmess:
        return uuid != null && uuid!.isNotEmpty;
      case ServerProtocol.trojan:
      case ServerProtocol.shadowsocks:
        return password != null && password!.isNotEmpty;
    }
  }

  @override
  String toString() =>
      'ServerConfig(protocol: ${protocol.name}, host: $host, port: $port, source: $source)';
}

class ConfigParseException implements Exception {
  const ConfigParseException(this.message);
  final String message;

  @override
  String toString() => message;
}
