import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://172.16.2.22:8080/api',
  );

  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  static Map<String, String> get headers => {
    'Content-Type': 'application/json',
  };

  static Future<Map<String, String>> get authHeaders async {
    final token = await _getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  static Future<Map<String, dynamic>> getCaptcha() async {
    final res = await http.get(
      Uri.parse('$baseUrl/auth/captcha'),
      headers: headers,
    );
    final data = jsonDecode(res.body);
    if (res.statusCode != 200) throw Exception(data['message'] ?? 'Get captcha failed');
    return data;
  }

  static Future<Map<String, dynamic>> login(String username, String password, String captchaQuestion, String captchaAnswer, String captchaSignature) async {
    final res = await http.post(
      Uri.parse('$baseUrl/auth/login'),
      headers: headers,
      body: jsonEncode({
        'username': username,
        'password': password,
        'captcha_question': captchaQuestion,
        'captcha_answer': captchaAnswer,
        'captcha_signature': captchaSignature,
      }),
    );
    final data = jsonDecode(res.body);
    if (res.statusCode != 200) throw Exception(data['message'] ?? 'Login failed');
    return data;
  }

  static Future<Map<String, dynamic>> register(String username, String password, String captchaQuestion, String captchaAnswer, String captchaSignature) async {
    final res = await http.post(
      Uri.parse('$baseUrl/auth/register'),
      headers: headers,
      body: jsonEncode({
        'username': username,
        'password': password,
        'captcha_question': captchaQuestion,
        'captcha_answer': captchaAnswer,
        'captcha_signature': captchaSignature,
      }),
    );
    final data = jsonDecode(res.body);
    if (res.statusCode != 200) throw Exception(data['message'] ?? 'Register failed');
    return data;
  }

  static Future<Map<String, dynamic>> getWarehouses({int page = 1, int pageSize = 20}) async {
    final res = await http.get(
      Uri.parse('$baseUrl/warehouses?page=$page&page_size=$pageSize'),
      headers: await authHeaders,
    );
    final data = jsonDecode(res.body);
    if (res.statusCode != 200) throw Exception(data['message']);
    return data;
  }

  static Future<Map<String, dynamic>> getItems({
    int page = 1,
    int pageSize = 20,
    String? warehouseId,
    String? name,
    String? code,
    String? status,
  }) async {
    final params = <String, String>{'page': '$page', 'page_size': '$pageSize'};
    if (warehouseId != null) params['warehouse_id'] = warehouseId;
    if (name != null) params['name'] = name;
    if (code != null) params['code'] = code;
    if (status != null) params['status'] = status;

    final res = await http.get(
      Uri.parse('$baseUrl/items').replace(queryParameters: params),
      headers: await authHeaders,
    );
    final data = jsonDecode(res.body);
    if (res.statusCode != 200) throw Exception(data['message']);
    return data;
  }

  static Future<Map<String, dynamic>> getItem(int id) async {
    final res = await http.get(
      Uri.parse('$baseUrl/items/$id'),
      headers: await authHeaders,
    );
    final data = jsonDecode(res.body);
    if (res.statusCode != 200) throw Exception(data['message']);
    return data;
  }

  static Future<Map<String, dynamic>> createItem(Map<String, dynamic> data) async {
    final res = await http.post(
      Uri.parse('$baseUrl/items'),
      headers: await authHeaders,
      body: jsonEncode(data),
    );
    final result = jsonDecode(res.body);
    if (res.statusCode != 200) throw Exception(result['message']);
    return result;
  }

  static Future<Map<String, dynamic>> updateItem(int id, Map<String, dynamic> data) async {
    final res = await http.put(
      Uri.parse('$baseUrl/items/$id'),
      headers: await authHeaders,
      body: jsonEncode(data),
    );
    final result = jsonDecode(res.body);
    if (res.statusCode != 200) throw Exception(result['message']);
    return result;
  }

  static Future<Map<String, dynamic>> offshelfItem(int id) async {
    final res = await http.put(
      Uri.parse('$baseUrl/items/$id/offshelf'),
      headers: await authHeaders,
    );
    final result = jsonDecode(res.body);
    if (res.statusCode != 200) throw Exception(result['message']);
    return result;
  }

  static Future<Map<String, dynamic>> getOperationLogs(int itemId, {int page = 1, int pageSize = 20}) async {
    final res = await http.get(
      Uri.parse('$baseUrl/items/$itemId/logs?page=$page&page_size=$pageSize'),
      headers: await authHeaders,
    );
    final data = jsonDecode(res.body);
    if (res.statusCode != 200) throw Exception(data['message']);
    return data;
  }
}
