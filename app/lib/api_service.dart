import 'dart:convert';
import 'package:http/http.dart' as http;

/// Client helpers for MemberPro API. Set baseUrl to your deployed HTTPS API.
class MemberProApi {
  MemberProApi({required this.baseUrl, this.token});
  final String baseUrl;
  String? token;

  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    if (token != null) 'Authorization': 'Bearer ${token!}',
  };

  Future<Map<String, dynamic>> _request(String path,
      {String method = 'GET', Map<String, dynamic>? body}) async {
    final uri = Uri.parse('${baseUrl.replaceFirst(RegExp(r'/$'), '')}$path');
    late http.Response response;
    if (method == 'POST') {
      response = await http.post(uri, headers: _headers, body: jsonEncode(body ?? {}));
    } else {
      response = await http.get(uri, headers: _headers);
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(data['detail'] ?? 'خطا در ارتباط با سرور');
    }
    return data;
  }

  Future<Map<String, dynamic>> register(String username, String password) async {
    final data = await _request('/auth/register', method: 'POST',
        body: {'username': username, 'password': password});
    token = data['access_token'] as String?;
    return data;
  }

  Future<Map<String, dynamic>> login(String username, String password) async {
    final data = await _request('/auth/login', method: 'POST',
        body: {'username': username, 'password': password});
    token = data['access_token'] as String?;
    return data;
  }

  Future<Map<String, dynamic>> me() => _request('/auth/me');
  Future<Map<String, dynamic>> plans() => _request('/plans');
  Future<Map<String, dynamic>> requestSubscription(int planId) =>
      _request('/subscriptions/$planId', method: 'POST');
  Future<Map<String, dynamic>> mySubscriptions() => _request('/subscriptions/me');
  Future<Map<String, dynamic>> createTicket(String subject, String message) =>
      _request('/tickets', method: 'POST', body: {'subject': subject, 'message': message});
  Future<Map<String, dynamic>> myTickets() => _request('/tickets/me');
}
