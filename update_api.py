import re
import sys

file_path = 'lib/Api_services/api_service.dart'

with open(file_path, 'r') as f:
    content = f.read()

# Replace direct http calls with _client calls
content = content.replace('await http.post(', 'await _client.post(')
content = content.replace('await http.get(', 'await _client.get(')
content = content.replace('await http.put(', 'await _client.put(')
content = content.replace('await http.delete(', 'await _client.delete(')

# Wrap http.Client() in LoggingClient
if 'client ?? http.Client()' in content:
    content = content.replace('client ?? http.Client()', 'client ?? LoggingClient(http.Client())')
elif 'client ?? LoggingClient(http.Client())' not in content:
    print("Warning: Could not find http.Client() initialization.")

logging_client_code = """
class LoggingClient extends http.BaseClient {
  final http.Client _inner;

  LoggingClient(this._inner);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    debugPrint('🔵 [API REQUEST] -> ${request.method} ${request.url}');
    debugPrint('🔵 [HEADERS] -> ${request.headers}');
    if (request is http.Request) {
      if (request.body.isNotEmpty && request.body.length < 5000) {
        debugPrint('🔵 [BODY] -> ${request.body}');
      }
    }

    final response = await _inner.send(request);

    // To read the response body, we must read the stream and create a new response
    final bytes = await response.stream.toBytes();
    final bodyString = utf8.decode(bytes);

    debugPrint('🟢 [API RESPONSE] -> Status ${response.statusCode}');
    if (bodyString.length < 10000) {
      debugPrint('🟢 [RESPONSE BODY] -> $bodyString');
    } else {
      debugPrint('🟢 [RESPONSE BODY] -> (Too large to print, ${bodyString.length} bytes)');
    }

    return http.StreamedResponse(
      Stream.fromIterable([bytes]),
      response.statusCode,
      contentLength: response.contentLength,
      request: response.request,
      headers: response.headers,
      isRedirect: response.isRedirect,
      persistentConnection: response.persistentConnection,
      reasonPhrase: response.reasonPhrase,
    );
  }
}
"""

if 'class LoggingClient' not in content:
    content += "\n" + logging_client_code

with open(file_path, 'w') as f:
    f.write(content)

print("Updated api_service.dart successfully.")
