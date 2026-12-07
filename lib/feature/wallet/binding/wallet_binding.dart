import 'package:get/get.dart';
import 'package:demandium_serviceman/feature/wallet/controller/wallet_controller.dart';
import 'package:demandium_serviceman/feature/wallet/repository/wallet_repo.dart';

class WalletBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => WalletRepo(apiClient: Get.find()));
    Get.lazyPut(() => WalletController(walletRepo: Get.find()));
  }
}
