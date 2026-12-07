import 'dart:convert';
import 'dart:io';

/// GET [url] as text; null on any failure (offline, timeout, not 200).
Future<String?> fetchText(String url) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
  try {
    final req = await client.getUrl(Uri.parse(url));
    final res = await req.close().timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) return null;
    return await res
        .transform(utf8.decoder)
        .join()
        .timeout(const Duration(seconds: 10));
  } on Object {
    return null;
  } finally {
    client.close(force: true);
  }
}
