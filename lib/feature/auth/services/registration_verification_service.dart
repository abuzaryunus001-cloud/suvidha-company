import 'package:get/get.dart';
import 'package:demandium_serviceman/api/api_client.dart';

/// Result returned by the registration verification API.
class RegVerifyResult {
  final bool ok;
  final String message;
  final String code;
  final Map<String, dynamic> data;

  const RegVerifyResult({
    required this.ok,
    required this.message,
    this.code = '',
    this.data = const <String, dynamic>{},
  });

  int? get retryAfter {
    final value = data['retry_after'];
    return value is num ? value.toInt() : int.tryParse('$value');
  }

  bool get sessionExpired =>
      code == 'session_expired';
}

/// Calls the Laravel registration endpoints. The payment amount and Razorpay
/// secret are controlled by the server, never by this Flutter service.
class RegistrationVerificationService {
  RegistrationVerificationService({ApiClient? apiClient})
      : _api = apiClient ?? Get.find<ApiClient>();

  final ApiClient _api;

  static const String _base = '/api/v1/serviceman/registration';

  Future<RegVerifyResult> startSession(String phone) =>
      _post('$_base/session', {'phone': phone});

  Future<RegVerifyResult> sendMobileOtp(String token) =>
      _post('$_base/send-otp', {'session_token': token});

  Future<RegVerifyResult> verifyMobileOtp(String token, String otp) =>
      _post('$_base/verify-otp', {
        'session_token': token,
        'otp': otp,
      });

  Future<RegVerifyResult> createPaymentOrder(String token) =>
      _post('$_base/payment/create-order', {
        'session_token': token,
      });

  Future<RegVerifyResult> verifyPayment(
      String token, {
        required String orderId,
        required String paymentId,
        required String signature,
      }) =>
      _post('$_base/payment/verify', {
        'session_token': token,
        'razorpay_order_id': orderId,
        'razorpay_payment_id': paymentId,
        'razorpay_signature': signature,
      });

  Future<RegVerifyResult> _post(
      String path,
      Map<String, dynamic> payload,
      ) async {
    try {
      final response = await _api.postData(path, payload, sensitive: true);
      final dynamic raw = response.body;
      final Map<String, dynamic> body = raw is Map
          ? Map<String, dynamic>.from(raw)
          : <String, dynamic>{};

      final dynamic rawContent = body['content'];
      final Map<String, dynamic> data = rawContent is Map
          ? Map<String, dynamic>.from(rawContent)
          : <String, dynamic>{};

      String code = (body['response_code'] ?? '').toString();
      final dynamic errors = body['errors'];
      if (code.isEmpty && errors is List && errors.isNotEmpty &&
          errors.first is Map) {
        code = (errors.first['error_code'] ?? '').toString();
      }

      final message = (body['message'] ??
          response.statusText ??
          'Request failed. Please try again.')
          .toString();

      return RegVerifyResult(
        ok: response.statusCode == 200,
        message: message,
        code: code,
        data: data,
      );
    } catch (_) {
      return const RegVerifyResult(
        ok: false,
        message: 'Unable to connect to the server. Please try again.',
        code: 'network_error',
      );
    }
  }
}
