import "package:http/http.dart" as http;

/// Client HTTP qui impose un dÃ©lai maximal Ã  chaque requÃªte Supabase
/// (auth, REST, RPC, storage). Sans lui, un Wi-Fi connectÃ© mais sans
/// internet laisse les Ã©crans en chargement indÃ©finiment.
class TimeoutHttpClient extends http.BaseClient {
  TimeoutHttpClient({
    http.Client? inner,
    this.timeout = const Duration(seconds: 6),
  }) : _inner = inner ?? http.Client();

  final http.Client _inner;
  final Duration timeout;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    return _inner.send(request).timeout(timeout);
  }

  @override
  void close() => _inner.close();
}

