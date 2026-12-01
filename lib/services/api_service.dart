import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../constants.dart';

class ApiService {
  static Future<Map<String, dynamic>> login(
    String username,
    String password,
  ) async {
    final primaryUrl = Uri.parse('${AppConstants.baseUrl}/api/v1/auth/login');
    final fallbackUrl = Uri.parse('${AppConstants.baseUrl}/v1/auth/login');

    try {
      if (kDebugMode) {
        print('Attempting login to $primaryUrl with username: $username');
      }
      var response = await http.post(
        primaryUrl,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({'email': username, 'password': password}),
      );

      if (response.statusCode == 404) {
        if (kDebugMode) {
          print('Primary route not found, trying fallback: $fallbackUrl');
        }
        response = await http.post(
          fallbackUrl,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode({'email': username, 'password': password}),
        );
      }

      if (kDebugMode) {
        print('Login response status: ${response.statusCode}');
        print('Login response body: ${response.body}');
      }

      dynamic data;
      try {
        data = jsonDecode(response.body);
      } catch (e) {
        data = {'message': response.body};
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        String? token;
        if (data is Map<String, dynamic>) {
          token =
              data['token'] ??
              data['access_token'] ??
              data['accessToken'] ??
              data['jwt'] ??
              data['data']?['token'] ??
              data['data']?['access_token'] ??
              data['data']?['accessToken'] ??
              data['data']?['jwt'];
        }

        final prefs = await SharedPreferences.getInstance();
        if (token != null) {
          await prefs.setString('auth_token', token);
        } else {
          await prefs.setString('auth_token', 'authenticated_session');
        }
        return {
          'success': true,
          'data': data is Map<String, dynamic> ? data : {'raw': data},
        };
      } else {
        String message = 'Login failed with status ${response.statusCode}';
        if (data is Map<String, dynamic>) {
          message = data['message'] ?? data['error'] ?? data['msg'] ?? message;
        } else if (data is String && data.isNotEmpty) {
          message = data;
        }
        return {'success': false, 'message': message};
      }
    } catch (e) {
      if (kDebugMode) {
        print('Login network error: $e');
      }
      return {
        'success': false,
        'message':
            'Network error: $e\n(Check if server is reachable at ${AppConstants.baseUrl})',
      };
    }
  }

  static Future<Map<String, dynamic>> getDashboardStats({String? startDate, String? endDate}) async {
    String query = '';
    if (startDate != null && endDate != null) {
      query = '?start_date=$startDate&end_date=$endDate';
    }
    final primaryUrl = Uri.parse('${AppConstants.baseUrl}/api/v1/dashboard/stats$query');

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');

      final headers = <String, String>{
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (token != null && token != 'authenticated_session')
          'Authorization': 'Bearer $token',
      };

      var response = await http.get(primaryUrl, headers: headers);
      if (response.statusCode == 404) {
        response = await http.get(
          Uri.parse('${AppConstants.baseUrl}/v1/dashboard/stats$query'),
          headers: headers,
        );
      }

      if (kDebugMode) {
        print('Dashboard stats status: ${response.statusCode}');
        print('Dashboard stats body: ${response.body}');
      }

      dynamic data;
      try {
        data = jsonDecode(response.body);
      } catch (e) {
        data = {'message': response.body};
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return {
          'success': true,
          'data': data is Map<String, dynamic> ? data : {'raw': data},
        };
      } else {
        String message = 'Failed to load stats (${response.statusCode})';
        if (data is Map<String, dynamic>) {
          message = data['message'] ?? data['error'] ?? data['msg'] ?? message;
        }
        return {'success': false, 'message': message};
      }
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> getProviders() async {
    final primaryUrl = Uri.parse('${AppConstants.baseUrl}/api/v1/providers');
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      final headers = <String, String>{
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (token != null && token != 'authenticated_session')
          'Authorization': 'Bearer $token',
      };

      var response = await http.get(primaryUrl, headers: headers);
      if (response.statusCode == 404) {
        response = await http.get(
          Uri.parse('${AppConstants.baseUrl}/v1/providers'),
          headers: headers,
        );
      }

      if (kDebugMode) {
        print('Providers status: ${response.statusCode}');
        print('Providers response body: ${response.body}');
      }

      dynamic data;
      try {
        data = jsonDecode(response.body);
      } catch (e) {
        data = {'message': response.body};
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return {'success': true, 'data': data is Map<String, dynamic> ? data : {'raw': data}};
      } else {
        return {'success': false, 'message': 'Failed to load providers (${response.statusCode})'};
      }
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> getSmsLogs({
    String? startDate,
    String? endDate,
    String? providerId,
    String? status,
    String? search,
    int page = 1,
  }) async {
    List<String> params = ['page=$page'];
    if (startDate != null && endDate != null) {
      params.add('start_date=$startDate');
      params.add('end_date=$endDate');
    }
    if (providerId != null && providerId != 'All' && providerId.isNotEmpty) {
      params.add('provider_id=$providerId');
    }
    if (status != null && status != 'All') {
      params.add('status=${status.toLowerCase()}');
    }
    if (search != null && search.isNotEmpty) {
      params.add('search=$search');
    }
    String query = '?${params.join('&')}';

    final primaryUrl = Uri.parse('${AppConstants.baseUrl}/api/v1/sms-logs$query');
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      final headers = <String, String>{
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (token != null && token != 'authenticated_session')
          'Authorization': 'Bearer $token',
      };

      var response = await http.get(primaryUrl, headers: headers);
      if (response.statusCode == 404) {
        response = await http.get(
          Uri.parse('${AppConstants.baseUrl}/v1/sms-logs$query'),
          headers: headers,
        );
      }

      if (kDebugMode) {
        print('SMS Logs status: ${response.statusCode}');
        print('SMS Logs response body: ${response.body}');
      }

      dynamic data;
      try {
        data = jsonDecode(response.body);
      } catch (e) {
        data = {'message': response.body};
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return {'success': true, 'data': data is Map<String, dynamic> ? data : {'raw': data}};
      } else {
        return {'success': false, 'message': 'Failed to load logs (${response.statusCode})'};
      }
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> sendQuickSms(String recipient, String message, String carrier) async {
    final primaryUrl = Uri.parse('${AppConstants.baseUrl}/api/v1/sms/send');
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      final headers = <String, String>{
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (token != null && token != 'authenticated_session')
          'Authorization': 'Bearer $token',
      };

      var response = await http.post(
        primaryUrl,
        headers: headers,
        body: jsonEncode({
          'recipient': recipient,
          'message': message,
          'carrier': carrier,
        }),
      );

      if (response.statusCode == 404) {
        response = await http.post(
          Uri.parse('${AppConstants.baseUrl}/v1/sms/send'),
          headers: headers,
          body: jsonEncode({
            'recipient': recipient,
            'message': message,
            'carrier': carrier,
          }),
        );
      }

      dynamic data;
      try {
        data = jsonDecode(response.body);
      } catch (e) {
        data = {'message': response.body};
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return {'success': true, 'data': data};
      } else {
        String msg = 'Failed to send SMS (${response.statusCode})';
        if (data is Map<String, dynamic>) {
          msg = data['message'] ?? data['error'] ?? msg;
        }
        return {'success': false, 'message': msg};
      }
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> getReportsSummary() async {
    final primaryUrl = Uri.parse('${AppConstants.baseUrl}/api/v1/reports/summary');
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      final headers = <String, String>{
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (token != null && token != 'authenticated_session')
          'Authorization': 'Bearer $token',
      };

      var response = await http.get(primaryUrl, headers: headers);
      if (response.statusCode == 404) {
        response = await http.get(
          Uri.parse('${AppConstants.baseUrl}/v1/reports/summary'),
          headers: headers,
        );
      }

      dynamic data;
      try {
        data = jsonDecode(response.body);
      } catch (e) {
        data = {'message': response.body};
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return {'success': true, 'data': data};
      } else {
        return {'success': false, 'message': 'Failed to load reports (${response.statusCode})'};
      }
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> getSmsLogDetails(dynamic id) async {
    final primaryUrl = Uri.parse('${AppConstants.baseUrl}/api/v1/sms-logs/$id');
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      final headers = <String, String>{
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (token != null && token != 'authenticated_session')
          'Authorization': 'Bearer $token',
      };

      var response = await http.get(primaryUrl, headers: headers);
      if (response.statusCode == 404) {
        response = await http.get(
          Uri.parse('${AppConstants.baseUrl}/v1/sms-logs/$id'),
          headers: headers,
        );
      }

      if (kDebugMode) {
        print('SMS Log Details status: ${response.statusCode}');
        print('SMS Log Details response body: ${response.body}');
      }

      dynamic data;
      try {
        data = jsonDecode(response.body);
      } catch (e) {
        data = {'message': response.body};
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return {'success': true, 'data': data is Map<String, dynamic> ? data : {'raw': data}};
      } else {
        return {'success': false, 'message': 'Failed to load details (${response.statusCode})'};
      }
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
  }

  static Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey('auth_token');
  }
}
