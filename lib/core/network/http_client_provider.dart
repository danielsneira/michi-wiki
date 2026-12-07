import 'package:http/http.dart' as http;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'http_client_provider.g.dart';

/// One `http.Client` per app, closed when the container is disposed.
///
/// `keepAlive` reproduces the manual `Provider` this replaced: the client and
/// its connection pool must outlive every rebuild that stops listening.
@Riverpod(keepAlive: true)
http.Client httpClient(Ref ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
}
