import 'package:get/get.dart';
import 'package:demandium_serviceman/utils/core_export.dart';
import 'package:demandium_serviceman/feature/wallet/repository/wallet_repo.dart';
import 'package:demandium_serviceman/feature/wallet/model/transaction_model.dart';
import 'package:demandium_serviceman/feature/wallet/model/wallet_razorpay_checkout.dart';

class WalletController extends GetxController implements GetxService {
  final WalletRepo walletRepo;
  WalletController({required this.walletRepo});

  bool _isWalletLoading = false;
  bool get isWalletLoading => _isWalletLoading;

  bool _isPaymentBusy = false;
  bool get isPaymentBusy => _isPaymentBusy;

  /// Backwards-compatible alias used by dashboard widgets.
  bool get isLoading => _isWalletLoading || _isPaymentBusy;

  double _walletBalance = 0.0;
  double get walletBalance => _walletBalance;

  final List<TransactionModel> _transactionList = [];
  List<TransactionModel> get transactionList => _transactionList;

  @override
  void onInit() {
    super.onInit();
    getWalletData();
  }

  Future<void> getWalletData() async {
    _isWalletLoading = true;
    update();

    Response response = await walletRepo.getWalletData(1);

    if (response.statusCode == 200) {
      _walletBalance =
          double.tryParse(response.body['content']['balance'].toString()) ??
              0.0;
      _transactionList.clear();
      final dynamic transactions =
          response.body['content']['transactions']['data'];
      if (transactions is List) {
        for (final dynamic transaction in transactions) {
          if (transaction is Map) {
            _transactionList.add(
              TransactionModel.fromJson(Map<String, dynamic>.from(transaction)),
            );
          }
        }
      }
    } else {
      ApiChecker.checkApi(response);
    }

    _isWalletLoading = false;
    update();
  }

  Future<void> createRazorpayOrder(
    double amount, {
    required void Function(WalletRazorpayCheckout checkout) onSuccess,
  }) async {
    if (_isPaymentBusy) {
      showCustomSnackBar('A payment is already in progress.');
      return;
    }

    _isPaymentBusy = true;
    update();

    Response response = await walletRepo.createRazorpayOrder(amount);

    if (response.statusCode == 200) {
      final dynamic rawContent = response.body['content'];
      if (rawContent is Map) {
        final checkout = WalletRazorpayCheckout.tryParse(
          Map<String, dynamic>.from(rawContent),
          amount,
        );
        if (checkout != null) {
          onSuccess(checkout);
        } else {
          showCustomSnackBar(
            'Payment could not be started. Please try again.',
          );
        }
      } else {
        showCustomSnackBar('Invalid payment response from server.');
      }
    } else {
      ApiChecker.checkApi(response);
    }

    _isPaymentBusy = false;
    update();
  }

  Future<bool> verifyRazorpayPayment({
    required String orderId,
    required String paymentId,
    required String signature,
  }) async {
    if (_isPaymentBusy) {
      return false;
    }

    _isPaymentBusy = true;
    update();

    Response response = await walletRepo.verifyRazorpayPayment({
      'razorpay_order_id': orderId,
      'razorpay_payment_id': paymentId,
      'razorpay_signature': signature,
    });
    bool isSuccess = false;

    if (response.statusCode == 200) {
      final String message = (response.body['message'] ?? 'Payment verified')
          .toString();
      showCustomSnackBar(message, type: ToasterMessageType.success);
      await getWalletData();
      isSuccess = true;
    } else {
      ApiChecker.checkApi(response);
    }

    _isPaymentBusy = false;
    update();
    return isSuccess;
  }
}