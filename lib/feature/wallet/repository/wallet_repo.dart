import 'package:demandium_serviceman/utils/core_export.dart';
import 'package:get/get.dart';

class WalletRepo {
  final ApiClient apiClient;
  WalletRepo({required this.apiClient});

  Future<Response> getWalletData(int offset) async {
    return await apiClient.getData(
      "${AppConstants.walletDataUrl}?limit=10&offset=$offset",
    );
  }

  Future<Response> rechargeWallet(double amount) async {
    return await apiClient.postData(AppConstants.walletRechargeUrl, {
      "amount": amount,
    });
  }

  Future<Response> createRazorpayOrder(double amount) async {
    return await apiClient.postData(AppConstants.walletRazorpayCreateOrderUrl, {
      "amount": amount,
    });
  }

  Future<Response> verifyRazorpayPayment(Map<String, dynamic> data) async {
    return await apiClient.postData(
      AppConstants.walletRazorpayVerifyUrl,
      data,
      sensitive: true,
    );
  }
}
