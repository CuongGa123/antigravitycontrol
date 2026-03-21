import 'dart:convert';
import 'package:http/http.dart' as http;

/// HTTP REST API client for the remote Agent AI server.
/// Used when connecting to cPanel hosting (no WebSocket support).
class HttpApiService {
  String _baseUrl;

  HttpApiService(this._baseUrl);

  void setBaseUrl(String url) {
    _baseUrl = url.endsWith('/') ? url.substring(0, url.length - 1) : url;
  }

  String get baseUrl => _baseUrl;

  /// Check server health
  Future<Map<String, dynamic>> health() async {
    final resp = await http.get(
      Uri.parse('$_baseUrl/health'),
      headers: {'Accept': 'application/json'},
    ).timeout(const Duration(seconds: 10));
    return jsonDecode(resp.body) as Map<String, dynamic>;
  }

  /// List files in a directory
  Future<Map<String, dynamic>> listFiles(String path) async {
    final resp = await http.get(
      Uri.parse('$_baseUrl/files?path=${Uri.encodeComponent(path)}'),
      headers: {'Accept': 'application/json'},
    ).timeout(const Duration(seconds: 10));
    return jsonDecode(resp.body) as Map<String, dynamic>;
  }

  /// Read a file's content
  Future<Map<String, dynamic>> readFile(String path) async {
    final resp = await http.get(
      Uri.parse('$_baseUrl/file?path=${Uri.encodeComponent(path)}'),
      headers: {'Accept': 'application/json'},
    ).timeout(const Duration(seconds: 10));
    return jsonDecode(resp.body) as Map<String, dynamic>;
  }

  /// Search files
  Future<Map<String, dynamic>> searchFiles(String query, String path) async {
    final resp = await http.get(
      Uri.parse(
        '$_baseUrl/search?query=${Uri.encodeComponent(query)}&path=${Uri.encodeComponent(path)}',
      ),
      headers: {'Accept': 'application/json'},
    ).timeout(const Duration(seconds: 10));
    return jsonDecode(resp.body) as Map<String, dynamic>;
  }

  /// Send AI chat message (POST /ai/generate)
  Future<Map<String, dynamic>> sendChat(String message, String engine) async {
    final resp = await http
        .post(
          Uri.parse('$_baseUrl/ai/generate'),
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode({
            'instruction': message,
            'engine': engine,
          }),
        )
        .timeout(const Duration(seconds: 120)); // AI can take time
    return jsonDecode(resp.body) as Map<String, dynamic>;
  }

  /// Run terminal command
  Future<Map<String, dynamic>> runTerminal(String command) async {
    final resp = await http
        .post(
          Uri.parse('$_baseUrl/terminal'),
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode({'command': command}),
        )
        .timeout(const Duration(seconds: 60));
    return jsonDecode(resp.body) as Map<String, dynamic>;
  }

  /// Start APK build
  Future<Map<String, dynamic>> buildApk({String mode = 'release'}) async {
    final resp = await http
        .post(
          Uri.parse('$_baseUrl/build/apk'),
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode({'mode': mode}),
        )
        .timeout(const Duration(seconds: 30));
    return jsonDecode(resp.body) as Map<String, dynamic>;
  }

  /// Get build status
  Future<Map<String, dynamic>> getBuildStatus() async {
    final resp = await http.get(
      Uri.parse('$_baseUrl/build/status'),
      headers: {'Accept': 'application/json'},
    ).timeout(const Duration(seconds: 10));
    return jsonDecode(resp.body) as Map<String, dynamic>;
  }

  /// Cancel build
  Future<Map<String, dynamic>> cancelBuild() async {
    final resp = await http
        .post(
          Uri.parse('$_baseUrl/build/cancel'),
          headers: {'Accept': 'application/json'},
        )
        .timeout(const Duration(seconds: 10));
    return jsonDecode(resp.body) as Map<String, dynamic>;
  }

  /// Get APK download URL
  String getBuildDownloadUrl() => '$_baseUrl/build/download';
}
