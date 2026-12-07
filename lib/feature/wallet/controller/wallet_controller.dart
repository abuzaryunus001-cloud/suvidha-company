import 'package:get/get.dart';
import 'package:demandium_serviceman/utils/core_export.dart';
import 'package:demandium_serviceman/feature/wallet/repository/wallet_repo.dart';
import 'package:demandium_serviceman/feature/wallet/model/transaction_model.dart';

class WalletController extends GetxController implements GetxService {
  final WalletRepo walletRepo;
  WalletController({required this.walletRepo});

  bool _isLoading = false;
  bool get isLoading => _isLoading;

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
    _isLoading = true;
    update();

    Response response = await walletRepo.getWalletData(1);

    if (response.statusCode == 200) {
      _walletBalance =
          double.tryParse(response.body['content']['balance'].toString()) ??
          0.0;
      _transactionList.clear();
      response.body['content']['transactions']['data'].forEach((transaction) {
        _transactionList.add(TransactionModel.fromJson(transaction));
      });
    } else {
      ApiChecker.checkApi(response);
    }

    _isLoading = false;
    update();
  }

  Future<void> rechargeWallet(double amount) async {
    _isLoading = true;
    update();

    Response response = await walletRepo.rechargeWallet(amount);

    if (response.statusCode == 200) {
      showCustomSnackBar(
        response.body['message'],
        type: ToasterMessageType.success,
      );
      getWalletData(); // Refresh data
    } else {
      ApiChecker.checkApi(response);
    }

    _isLoading = false;
    update();
  }

  Future<void> createRazorpayOrder(
    double amount, {
    required Function(String orderId, String key) onSuccess,
  }) async {
    _isLoading = true;
    update();

    Response response = await walletRepo.createRazorpayOrder(amount);

    if (response.statusCode == 200) {
      String orderId = response.body['content']['order_id'];
      String key = response.body['content']['key'];
      onSuccess(orderId, key);
    } else {
      ApiChecker.checkApi(response);
    }

    _isLoading = false;
    update();
  }

  Future<bool> verifyRazorpayPayment(Map<String, dynamic> data) async {
    _isLoading = true;
    update();

    Response response = await walletRepo.verifyRazorpayPayment(data);
    bool isSuccess = false;

    if (response.statusCode == 200) {
      showCustomSnackBar(
        response.body['message'],
        type: ToasterMessageType.success,
      );
      await getWalletData();
      isSuccess = true;
    } else {
      ApiChecker.checkApi(response);
    }

    _isLoading = false;
    update();
    return isSuccess;
  }
}
