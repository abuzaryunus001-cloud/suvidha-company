import 'package:get/get.dart';
import 'package:demandium_serviceman/utils/core_export.dart';
import 'package:demandium_serviceman/feature/wallet/controller/wallet_controller.dart';
import 'package:demandium_serviceman/feature/wallet/model/wallet_razorpay_checkout.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

class WalletScreen extends StatefulWidget {
  static const double fixedRechargeAmount = 1000;

  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  static const double _fixedRechargeAmount = WalletScreen.fixedRechargeAmount;

  final TextEditingController _amountController = TextEditingController(
    text: _fixedRechargeAmount.toStringAsFixed(0),
  );
  Razorpay? _razorpay;

  @override
  void dispose() {
    _razorpay?.clear();
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(title: "My Wallet"),
      body: GetBuilder<WalletController>(
        builder: (controller) {
          if (controller.isWalletLoading && controller.transactionList.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          return Stack(
            children: [
              RefreshIndicator(
                onRefresh: () async {
                  await controller.getWalletData();
                },
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Padding(
                    padding:
                        const EdgeInsets.all(Dimensions.paddingSizeDefault),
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
              ),
              if (controller.isPaymentBusy)
                const Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: LinearProgressIndicator(minHeight: 3),
                ),
            ],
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
    return Container(
      padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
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
            controller: _amountController,
            inputType: TextInputType.number,
          ),
          const SizedBox(height: Dimensions.paddingSizeSmall),
          Text(
            "Only become a partner please maintain ${_fixedRechargeAmount.toStringAsFixed(0)} amount in your wallet.",
            textAlign: TextAlign.center,
            style: robotoRegular.copyWith(
              color: Theme.of(context).primaryColor,
              fontSize: Dimensions.fontSizeSmall,
            ),
          ),
          const SizedBox(height: Dimensions.paddingSizeDefault),
          CustomButton(
            btnTxt: "Recharge Rs. ${_fixedRechargeAmount.toStringAsFixed(0)}",
            onPressed: controller.isPaymentBusy
                ? null
                : () {
                    final String text = _amountController.text.trim();
                    if (text.isEmpty) {
                      showCustomSnackBar("Please enter amount");
                      return;
                    }
                    final double? amount = double.tryParse(text);
                    if (amount == null || amount < _fixedRechargeAmount) {
                      showCustomSnackBar(
                        "Minimum wallet recharge is Rs. ${_fixedRechargeAmount.toStringAsFixed(0)}",
                      );
                      return;
                    }
                    _startRazorpayPayment(controller, amount);
                  },
          ),
        ],
      ),
    );
  }

  void _startRazorpayPayment(WalletController controller, double amount) {
    controller.createRazorpayOrder(
      amount,
      onSuccess: (WalletRazorpayCheckout checkout) {
        _razorpay?.clear();
        final razorpay = Razorpay();
        _razorpay = razorpay;

        final user = Get.find<UserController>().userInfo;
        final options = {
          'key': checkout.key,
          'amount': checkout.amountPaise,
          'name': AppConstants.appName,
          'description': 'Wallet Recharge',
          'order_id': checkout.orderId,
          'retry': {'enabled': true, 'max_count': 1},
          'send_sms_hash': true,
          'prefill': {
            'contact': user.phone ?? '',
            'email': user.email ?? '',
          },
          // Razorpay Standard Checkout uses config.display.blocks to
          // control visible payment-method groups. The top-level "method"
          // option is only a single-method preselection string, not a map.
          'config': {
            'display': {
              'blocks': {
                'upi': {
                  'name': 'UPI',
                  'instruments': [
                    {'method': 'upi'},
                  ],
                },
                'cards': {
                  'name': 'Debit / Credit Cards',
                  'instruments': [
                    {'method': 'card'},
                  ],
                },
              },
              'sequence': ['block.upi', 'block.cards'],
              'preferences': {
                'show_default_blocks': false,
              },
            },
          },
        };

        razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, (
          PaymentSuccessResponse response,
        ) async {
          if (response.orderId == null ||
              response.paymentId == null ||
              response.signature == null) {
            showCustomSnackBar(
              'Payment could not be confirmed. Please contact support.',
            );
            _showPaymentResultDialog(isSuccess: false, amount: amount);
            razorpay.clear();
            return;
          }

          final bool isVerified = await controller.verifyRazorpayPayment(
            orderId: response.orderId!,
            paymentId: response.paymentId!,
            signature: response.signature!,
          );
          _showPaymentResultDialog(isSuccess: isVerified, amount: amount);
          razorpay.clear();
        });

        razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, (
          PaymentFailureResponse response,
        ) {
          if (response.code == Razorpay.PAYMENT_CANCELLED) {
            showCustomSnackBar(
              'Payment cancelled. You have not been charged.',
            );
          } else {
            showCustomSnackBar(
              "Payment Failed: ${response.message ?? 'Please try again.'}",
            );
          }
          _showPaymentResultDialog(isSuccess: false, amount: amount);
          razorpay.clear();
        });

        razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, (
          ExternalWalletResponse response,
        ) {
          showCustomSnackBar(
            "External Wallet Selected: ${response.walletName}",
          );
        });

        try {
          razorpay.open(options);
        } catch (e) {
          showCustomSnackBar("Error starting payment: $e");
        }
      },
    );
  }

  void _showPaymentResultDialog({
    required bool isSuccess,
    required double amount,
  }) {
    final String amountLabel = amount.toStringAsFixed(0);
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
                  ? "Rs. $amountLabel recharge successful hai."
                  : "Rs. $amountLabel recharge failed hai. Please try again.",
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
              color: Theme.of(context).disabledColor,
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