
import 'package:get/get.dart';
import 'package:demandium_serviceman/utils/core_export.dart';

class PaymentReceiveDialog extends StatefulWidget {
  final String bookingId;
  final String orderAmount;
  final bool isSubBooking;

  const PaymentReceiveDialog(
      this.bookingId,
      this.orderAmount, {
        super.key,
        required this.isSubBooking,
      });

  @override
  State<PaymentReceiveDialog> createState() =>
      _PaymentReceiveDialogState();
}

class _PaymentReceiveDialogState
    extends State<PaymentReceiveDialog> {
  bool _isProcessing = false;
  String _selectedPaymentMethod = 'cash';

  Future<void> _submitPayment(
      BookingDetailsController bookingDetailsController,
      ) async {
    if (_isProcessing) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      // STEP 1: Update payment status to PAID.
      final bool paymentUpdated =
      await bookingDetailsController.changePaymentStatus(
        widget.bookingId,
        'paid',
        servicemanPaymentMethod: _selectedPaymentMethod,
      );

      if (!paymentUpdated) {
        return;
      }

      // STEP 2: Complete booking only after payment succeeds.
      final bool bookingCompleted =
      await bookingDetailsController.changeBookingStatus(
        bookingId: widget.bookingId,
        bookingStatus: 'completed',
        isSubBooking: widget.isSubBooking,
      );

      if (!bookingCompleted) {
        Get.snackbar(
          'Payment Received',
          'Payment is marked as paid, but job completion failed. Please retry completion.',
          snackPosition: SnackPosition.BOTTOM,
        );
        return;
      }

      // STEP 3: Close dialog only after both updates succeed.
      if (mounted) {
        Get.back();
      }
    } catch (e) {
      Get.snackbar(
        'Error',
        'Unable to complete booking: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: Dimensions.webMaxWidth,
      padding: const EdgeInsets.only(
        left: Dimensions.paddingSizeDefault,
        bottom: Dimensions.paddingSizeDefault,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(20),
        ),
      ),
      child: GetBuilder<BookingDetailsController>(
        builder: (bookingDetailsController) {
          return SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                InkWell(
                  onTap: _isProcessing ? null : () => Get.back(),
                  child: const Padding(
                    padding: EdgeInsets.only(
                      top: Dimensions.paddingSizeDefault,
                      right: Dimensions.paddingSizeDefault,
                    ),
                    child: Icon(Icons.close),
                  ),
                ),

                Padding(
                  padding: EdgeInsets.only(
                    right: Dimensions.paddingSizeDefault,
                    top: ResponsiveHelper.isDesktop(context)
                        ? 0
                        : Dimensions.paddingSizeDefault,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      SizedBox(
                        height: 100,
                        child: Image.asset(Images.money),
                      ),

                      const SizedBox(
                        height: Dimensions.paddingSizeExtraLarge,
                      ),

                      Text(
                        'collected_money_from_customer'.tr,
                        style: robotoBold,
                      ),

                      const SizedBox(
                        height: Dimensions.paddingSizeLarge,
                      ),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '${'order_amount'.tr} : ',
                            style: robotoBold,
                          ),
                          Text(
                            PriceConverter.convertPrice(
                              double.parse(widget.orderAmount),
                            ),
                            style: robotoBold,
                          ),
                        ],
                      ),

                      const SizedBox(
                        height: Dimensions.paddingSizeLarge,
                      ),

                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Select Payment Method',
                          style: robotoBold,
                        ),
                      ),

                      const SizedBox(height: 8),

                      RadioListTile<String>(
                        value: 'cash',
                        groupValue: _selectedPaymentMethod,
                        activeColor:
                        Theme.of(context).primaryColor,
                        title: const Text('Cash Received'),
                        subtitle: const Text(
                          'Customer paid cash to technician',
                        ),
                        onChanged: _isProcessing
                            ? null
                            : (value) {
                          if (value != null) {
                            setState(() {
                              _selectedPaymentMethod = value;
                            });
                          }
                        },
                      ),

                      RadioListTile<String>(
                        value: 'upi',
                        groupValue: _selectedPaymentMethod,
                        activeColor:
                        Theme.of(context).primaryColor,
                        title: const Text('Online Payment'),
                        subtitle: const Text(
                          'UPI / PhonePe / Google Pay / QR',
                        ),
                        onChanged: _isProcessing
                            ? null
                            : (value) {
                          if (value != null) {
                            setState(() {
                              _selectedPaymentMethod = value;
                            });
                          }
                        },
                      ),

                      const SizedBox(
                        height: Dimensions.paddingSizeLarge,
                      ),

                      CustomButton(
                        isLoading: _isProcessing,
                        onPressed: _isProcessing
                            ? null
                            : () => _submitPayment(
                          bookingDetailsController,
                        ),
                        btnTxt: 'ok'.tr,
                      ),

                      const SizedBox(
                        height: Dimensions.paddingSizeLarge,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
