import 'dart:convert';
import 'package:http/http.dart' as http;

/// Central HTTP client for the PHA Backend (d:\PHA\PHA\server).
/// Configure at build/run time with:
///   --dart-define=PHA_API_URL=http://10.0.2.2:8080  (Android emulator)
///   --dart-define=PHA_API_URL=http://localhost:8080 (Web / Desktop)
class PhaApiClient {
  PhaApiClient._();

  static final PhaApiClient instance = PhaApiClient._();

  static const String baseUrl = String.fromEnvironment(
    'PHA_API_URL',
    defaultValue: 'http://localhost:8080',
  );

  String? accessToken;
  String? patientId;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (accessToken != null && accessToken!.isNotEmpty)
          'Authorization': 'Bearer $accessToken',
      };

  Future<Map<String, dynamic>?> postJson(
    String path,
    Map<String, dynamic> body, {
    Duration timeout = const Duration(seconds: 4),
  }) async {
    try {
      final uri = Uri.parse('$baseUrl$path');
      final response = await http
          .post(uri, headers: _headers, body: jsonEncode(body))
          .timeout(timeout);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
    } catch (_) {
      // Graceful fallback when backend is offline in standalone prototype mode.
    }
    return null;
  }

  Future<Map<String, dynamic>?> getJson(
    String path, {
    Duration timeout = const Duration(seconds: 4),
  }) async {
    try {
      final uri = Uri.parse('$baseUrl$path');
      final response = await http.get(uri, headers: _headers).timeout(timeout);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
    } catch (_) {
      // Graceful fallback when backend is offline.
    }
    return null;
  }

  Future<Map<String, dynamic>?> postMultipart(
    String path, {
    required String filename,
    required List<int> bytes,
    Map<String, String> fields = const {},
    Duration timeout = const Duration(seconds: 8),
  }) async {
    try {
      final uri = Uri.parse('$baseUrl$path');
      final request = http.MultipartRequest('POST', uri);
      if (accessToken != null && accessToken!.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $accessToken';
      }
      request.fields.addAll(fields);
      request.files.add(http.MultipartFile.fromBytes('file', bytes, filename: filename));
      final streamed = await request.send().timeout(timeout);
      final response = await http.Response.fromStream(streamed);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
    } catch (_) {
      // Graceful fallback when backend is offline.
    }
    return null;
  }

  /// Query refer/fhir-server terminology (/api/v1/terminology/search via PHA backend).
  Future<Map<String, dynamic>?> searchTerminology(
    String query, {
    String? system,
  }) {
    final encodedQ = Uri.encodeQueryComponent(query);
    final sysPart =
        system != null ? '&system=${Uri.encodeQueryComponent(system)}' : '';
    return getJson('/v1/records/terminology/search?q=$encodedQ$sysPart');
  }

  /// Validate a FHIR R4 resource via refer/fhir-server (/api/v1/validate/).
  Future<Map<String, dynamic>?> validateFhirResource(
    Map<String, dynamic> resource,
  ) {
    return postJson('/v1/records/validate', resource);
  }
}
