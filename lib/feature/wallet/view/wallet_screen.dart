import 'package:get/get.dart';
import 'package:demandium_serviceman/utils/core_export.dart';
import 'package:demandium_serviceman/feature/wallet/controller/wallet_controller.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

class WalletScreen extends StatelessWidget {
  static const double _fixedRechargeAmount = 1000;

  const WalletScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(title: "My Wallet"),
      body: GetBuilder<WalletController>(
        builder: (controller) {
          if (controller.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          return RefreshIndicator(
            onRefresh: () async {
              await controller.getWalletData();
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildBalanceSection(context, controller),
                    const SizedBox(height: Dimensions.paddingSizeLarge),
                    Text(
                      "Recharge Wallet",
                      style: robotoMedium.copyWith(
                        fontSize: Dimensions.fontSizeLarge,
                      ),
                    ),
                    const SizedBox(height: Dimensions.paddingSizeSmall),
                    _buildRechargeSection(controller),
                    const SizedBox(height: Dimensions.paddingSizeLarge),
                    Text(
                      "Transaction History",
                      style: robotoMedium.copyWith(
                        fontSize: Dimensions.fontSizeLarge,
                      ),
                    ),
                    const SizedBox(height: Dimensions.paddingSizeSmall),
                    _buildTransactionHistory(controller),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBalanceSection(
    BuildContext context,
    WalletController controller,
  ) {
    return Container(
      padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
      decoration: BoxDecoration(
        color: Theme.of(context).primaryColor,
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 5, spreadRadius: 1),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Current Balance",
                style: robotoRegular.copyWith(
                  color: Colors.white70,
                  fontSize: Dimensions.fontSizeSmall,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                PriceConverter.convertPrice(controller.walletBalance),
                style: robotoBold.copyWith(
                  color: Colors.white,
                  fontSize: Dimensions.fontSizeOverLarge,
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.account_balance_wallet,
              color: Colors.white,
              size: 30,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRechargeSection(WalletController controller) {
    final TextEditingController amountController = TextEditingController(
      text: _fixedRechargeAmount.toStringAsFixed(0),
    );
    return Container(
      padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
      decoration: BoxDecoration(
        color: Theme.of(Get.context!).cardColor,
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 5, spreadRadius: 1),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CustomTextField(
            title: "Amount",
            hintText: "Recharge Rs. ${_fixedRechargeAmount.toStringAsFixed(0)}",
            controller: amountController,
            inputType: TextInputType.number,
          ),
          const SizedBox(height: Dimensions.paddingSizeSmall),
          Text(
            "Only become a partner please maintain ${_fixedRechargeAmount.toStringAsFixed(0)} amount in your wallet.",
            textAlign: TextAlign.center,
            style: robotoRegular.copyWith(
              color: Theme.of(Get.context!).primaryColor,
              fontSize: Dimensions.fontSizeSmall,
            ),
          ),
          const SizedBox(height: Dimensions.paddingSizeDefault),
          CustomButton(
            btnTxt: "Recharge Rs. ${_fixedRechargeAmount.toStringAsFixed(0)}",
            onPressed: () {
              if (amountController.text.isNotEmpty) {
                double? amount = double.tryParse(amountController.text);
                if (amount != null && amount > 0) {
                  _startRazorpayPayment(controller, amount);
                  amountController.clear();
                } else {
                  showCustomSnackBar("Invalid Amount");
                }
              } else {
                showCustomSnackBar("Please enter amount");
              }
            },
          ),
        ],
      ),
    );
  }

  void _startRazorpayPayment(WalletController controller, double amount) {
    controller.createRazorpayOrder(
      amount,
      onSuccess: (orderId, key) {
        Razorpay razorpay = Razorpay();
        final user = Get.find<UserController>().userInfo;
        var options = {
          'key': key,
          'amount': (amount * 100).toInt(),
          'name': AppConstants.appName,
          'description': 'Wallet Recharge',
          'order_id': orderId,
          'retry': {'enabled': true, 'max_count': 1},
          'send_sms_hash': true,
          'prefill': {
            'contact': user.phone ?? '',
            'email': user.email ?? '',
          },
          'external': {
            'wallets': ['paytm'],
          },
        };

        razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, (
          PaymentSuccessResponse response,
        ) async {
          final bool isVerified = await controller.verifyRazorpayPayment({
            'razorpay_order_id': response.orderId,
            'razorpay_payment_id': response.paymentId,
            'razorpay_signature': response.signature,
            'amount': amount,
          });
          _showPaymentResultDialog(isSuccess: isVerified);
          razorpay.clear();
        });

        razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, (
          PaymentFailureResponse response,
        ) {
          showCustomSnackBar("Payment Failed: ${response.message}");
          _showPaymentResultDialog(isSuccess: false);
          razorpay.clear();
        });

        razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, (
          ExternalWalletResponse response,
        ) {
          showCustomSnackBar(
            "External Wallet Selected: ${response.walletName}",
          );
          razorpay.clear();
        });

        try {
          razorpay.open(options);
        } catch (e) {
          showCustomSnackBar("Error starting payment: $e");
        }
      },
    );
  }

  void _showPaymentResultDialog({required bool isSuccess}) {
    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              isSuccess ? Images.approvedIcon : Images.canceledIcon,
              width: 150,
              height: 150,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: Dimensions.paddingSizeDefault),
            Text(
              isSuccess ? "Payment Successful" : "Payment Failed",
              textAlign: TextAlign.center,
              style: robotoBold.copyWith(
                fontSize: Dimensions.fontSizeExtraLarge,
                color: isSuccess ? Colors.green : Colors.red,
              ),
            ),
            const SizedBox(height: Dimensions.paddingSizeSmall),
            Text(
              isSuccess
                  ? "Rs. ${_fixedRechargeAmount.toStringAsFixed(0)} recharge successful hai."
                  : "Rs. ${_fixedRechargeAmount.toStringAsFixed(0)} recharge failed hai. Please try again.",
              textAlign: TextAlign.center,
              style: robotoRegular.copyWith(
                fontSize: Dimensions.fontSizeDefault,
              ),
            ),
            const SizedBox(height: Dimensions.paddingSizeLarge),
            CustomButton(btnTxt: "OK", onPressed: () => Get.back()),
          ],
        ),
      ),
    );
  }

  Widget _buildTransactionHistory(WalletController controller) {
    if (controller.transactionList.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
          child: Text(
            "No transactions yet",
            style: robotoRegular.copyWith(
              color: Theme.of(Get.context!).disabledColor,
            ),
          ),
        ),
      );
    }
    return ListView.builder(
      itemCount: controller.transactionList.length,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemBuilder: (context, index) {
        final transaction = controller.transactionList[index];
        bool isCredit = transaction.credit! > 0;
        return Container(
          margin: const EdgeInsets.only(bottom: Dimensions.paddingSizeSmall),
          padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
            boxShadow: const [
              BoxShadow(
                color: Colors.black12,
                blurRadius: 2,
                spreadRadius: 0.5,
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isCredit
                          ? Colors.green.withValues(alpha: 0.1)
                          : Colors.red.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isCredit ? Icons.arrow_downward : Icons.arrow_upward,
                      color: isCredit ? Colors.green : Colors.red,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: Dimensions.paddingSizeSmall),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        transaction.trxType
                                ?.replaceAll('_', ' ')
                                .capitalizeFirst ??
                            "",
                        style: robotoMedium.copyWith(
                          fontSize: Dimensions.fontSizeDefault,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        DateConverter.dateToDateAndTime(
                          DateTime.tryParse(transaction.createdAt!)!,
                        ),
                        style: robotoRegular.copyWith(
                          fontSize: Dimensions.fontSizeExtraSmall,
                          color: Theme.of(context).disabledColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Text(
                "${isCredit ? '+' : '-'} ${PriceConverter.convertPrice(isCredit ? transaction.credit : transaction.debit)}",
                style: robotoBold.copyWith(
                  color: isCredit ? Colors.green : Colors.red,
                  fontSize: Dimensions.fontSizeDefault,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
