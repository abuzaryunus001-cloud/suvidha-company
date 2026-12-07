
import 'package:demandium_serviceman/helper/booking_helper.dart';
import 'package:demandium_serviceman/utils/core_export.dart';
import 'package:get/get.dart';

class BookingSummeryView extends StatelessWidget {
  final BookingDetailsContent bookingDetails;

  const BookingSummeryView({
    super.key,
    required this.bookingDetails,
  });

  @override
  Widget build(BuildContext context) {
    return GetBuilder<BookingDetailsController>(
      builder: (bookingDetailsController) {
        double paidAmount = 0;

        double discount = bookingDetails.totalDiscountAmount ?? 0;
        double campaignDiscount = double.tryParse(
          bookingDetails.totalCampaignDiscountAmount ?? "0",
        ) ??
            0;

        double totalDiscount = discount + campaignDiscount;
        double subTotal = BookingHelper.getSubTotalCost(bookingDetails);

        double totalBookingAmount =
            bookingDetails.totalBookingAmount ?? 0;

        bool isPartialPayment =
            bookingDetails.partialPayments != null &&
                bookingDetails.partialPayments!.isNotEmpty;

        if (isPartialPayment) {
          bookingDetails.partialPayments?.forEach((element) {
            paidAmount += element.paidAmount ?? 0;
          });
        } else {
          paidAmount = totalBookingAmount -
              (bookingDetails.additionalCharge ?? 0);
        }

        double dueAmount = totalBookingAmount - paidAmount;

        double additionalCharge = isPartialPayment
            ? totalBookingAmount - paidAmount
            : bookingDetails.additionalCharge ?? 0;

        final textColor =
            Theme.of(context).textTheme.bodyLarge?.color;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Dimensions.paddingSizeDefault,
                vertical: Dimensions.paddingSizeSmall,
              ),
              child: Text(
                "booking_summary".tr,
                style: robotoBold.copyWith(
                  fontSize: Dimensions.fontSizeLarge,
                  color: textColor,
                ),
              ),
            ),

            Container(
              margin: const EdgeInsets.symmetric(
                horizontal: Dimensions.paddingSizeDefault,
              ),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Theme.of(context)
                      .dividerColor
                      .withValues(alpha: 0.2),
                ),
                boxShadow: Get.find<ThemeController>().darkTheme
                    ? null
                    : lightShadow,
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(
                    height: Dimensions.paddingSizeDefault,
                  ),

                  // Service information header
                  Container(
                    color: Theme.of(context)
                        .primaryColor
                        .withValues(alpha: 0.07),
                    margin: const EdgeInsets.symmetric(horizontal: 10),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    height: 44,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "service_info".tr,
                          style: robotoBold.copyWith(
                            fontSize: Dimensions.fontSizeDefault,
                            color: textColor,
                          ),
                        ),
                        Text(
                          "price".tr,
                          style: robotoBold.copyWith(
                            fontSize: Dimensions.fontSizeDefault,
                            color: textColor,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(
                    height: Dimensions.paddingSizeSmall,
                  ),

                  // Services list
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Column(
                      children: [
                        ListView.builder(
                          itemCount: bookingDetails.details?.length ?? 0,
                          physics: const NeverScrollableScrollPhysics(),
                          padding: EdgeInsets.zero,
                          shrinkWrap: true,
                          itemBuilder: (context, index) {
                            return ServiceInfoItem(
                              bookingService:
                              bookingDetails.details?[index],
                              bookingDetailsController:
                              bookingDetailsController,
                              index: index,
                            );
                          },
                        ),

                        const Padding(
                          padding: EdgeInsets.symmetric(
                            vertical: Dimensions.paddingSizeDefault,
                          ),
                          child: Divider(
                            height: 1,
                            color: Colors.grey,
                          ),
                        ),

                        // Subtotal
                        _summaryRow(
                          context,
                          title: "subtotal_vat_ex".tr,
                          amount: PriceConverter.convertPrice(
                            subTotal,
                            isShowLongPrice: true,
                          ),
                        ),

                        const SizedBox(
                          height: Dimensions.paddingSizeSmall,
                        ),

                        // Service discount
                        _summaryRow(
                          context,
                          title: "service_discount".tr,
                          amount:
                          "(-) ${PriceConverter.convertPrice(totalDiscount, isShowLongPrice: true)}",
                        ),

                        const SizedBox(
                          height: Dimensions.paddingSizeSmall,
                        ),

                        // Coupon discount
                        _summaryRow(
                          context,
                          title: "coupon_discount".tr,
                          amount:
                          "(-) ${PriceConverter.convertPrice(double.tryParse(bookingDetails.totalCouponDiscountAmount ?? "0") ?? 0, isShowLongPrice: true)}",
                        ),

                        // Referral discount
                        if ((bookingDetails.totalReferralDiscountAmount ??
                            0) >
                            0) ...[
                          const SizedBox(
                            height: Dimensions.paddingSizeSmall,
                          ),
                          _summaryRow(
                            context,
                            title: "referral_discount".tr,
                            amount:
                            "(-) ${PriceConverter.convertPrice(bookingDetails.totalReferralDiscountAmount ?? 0)}",
                          ),
                        ],

                        const SizedBox(
                          height: Dimensions.paddingSizeSmall,
                        ),

                        // Tax
                        _summaryRow(
                          context,
                          title: "service_tax".tr,
                          amount:
                          "(+) ${PriceConverter.convertPrice(bookingDetails.totalTaxAmount ?? 0, isShowLongPrice: true)}",
                        ),

                        // Extra fee
                        if ((bookingDetails.extraFee ?? 0) > 0) ...[
                          const SizedBox(
                            height: Dimensions.paddingSizeSmall,
                          ),
                          _summaryRow(
                            context,
                            title: Get.find<SplashController>()
                                .configModel
                                ?.content
                                ?.additionalChargeLabelName ??
                                "",
                            amount:
                            "(+) ${PriceConverter.convertPrice(bookingDetails.extraFee ?? 0, isShowLongPrice: true)}",
                          ),
                        ],

                        const SizedBox(
                          height: Dimensions.paddingSizeDefault,
                        ),

                        const Divider(
                          height: 1,
                          color: Colors.grey,
                        ),

                        const SizedBox(
                          height: Dimensions.paddingSizeDefault,
                        ),

                        // Payment summary
                        _paymentSummary(
                          context: context,
                          totalBookingAmount: totalBookingAmount,
                          additionalCharge: additionalCharge,
                          paidAmount: paidAmount,
                          dueAmount: dueAmount,
                          isPartialPayment: isPartialPayment,
                        ),

                        const SizedBox(
                          height: Dimensions.paddingSizeDefault,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _summaryRow(
      BuildContext context, {
        required String title,
        required String amount,
      }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            overflow: TextOverflow.ellipsis,
            style: robotoRegular.copyWith(
              fontSize: Dimensions.fontSizeSmall,
              color: Theme.of(context)
                  .textTheme
                  .bodyLarge
                  ?.color
                  ?.withValues(alpha: 0.85),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          amount,
          style: robotoMedium.copyWith(
            fontSize: Dimensions.fontSizeSmall,
            color: Theme.of(context).textTheme.bodyLarge?.color,
          ),
        ),
      ],
    );
  }

  Widget _paymentSummary({
    required BuildContext context,
    required double totalBookingAmount,
    required double additionalCharge,
    required double paidAmount,
    required double dueAmount,
    required bool isPartialPayment,
  }) {
    final paymentMethod = bookingDetails.paymentMethod;
    final isWalletPayment = paymentMethod == "wallet_payment";
    final isCashPayment = paymentMethod == "cash_after_service";

    // Normal payment without wallet or partial payment
    if (!isPartialPayment && !isWalletPayment) {
      if (additionalCharge == 0 || isCashPayment) {
        return _grandTotalRow(context, totalBookingAmount);
      }

      return _paymentBox(
        context,
        children: [
          _grandTotalRow(context, totalBookingAmount),
          if (additionalCharge > 0) ...[
            const SizedBox(height: 12),
            _summaryRow(
              context,
              title:
              "${_dueOrPaidLabel()} (${ "cash_after_service".tr})",
              amount: PriceConverter.convertPrice(
                additionalCharge,
                isShowLongPrice: true,
              ),
            ),
          ],
        ],
      );
    }

    // Wallet payment
    if (!isPartialPayment && isWalletPayment) {
      return Column(
        children: [
          _grandTotalRow(context, totalBookingAmount),
          const SizedBox(height: 12),
          _paymentBox(
            context,
            children: [
              Text(
                (bookingDetails.additionalCharge ?? 0) <= 0
                    ? 'total_order_amount_has_been_paid_by_customer'.tr
                    : 'has_been_paid_by_customer'.tr,
                style: robotoMedium.copyWith(
                  fontSize: Dimensions.fontSizeSmall,
                  color: Theme.of(context).primaryColor,
                ),
              ),
              const SizedBox(height: 12),
              _walletRow(
                context,
                title: 'via_wallet'.tr,
                amount: paidAmount,
              ),
              if (additionalCharge > 0) ...[
                const SizedBox(height: 10),
                _summaryRow(
                  context,
                  title:
                  "${_dueOrPaidLabel()} (${ "cash_after_service".tr})",
                  amount: PriceConverter.convertPrice(
                    additionalCharge,
                    isShowLongPrice: true,
                  ),
                ),
              ],
            ],
          ),
        ],
      );
    }

    // Partial payment
    if (isPartialPayment) {
      return _paymentBox(
        context,
        children: [
          _grandTotalRow(context, totalBookingAmount),
          const SizedBox(height: 12),

          ListView.builder(
            itemCount: bookingDetails.partialPayments?.length ?? 0,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            itemBuilder: (context, index) {
              final payWith =
                  bookingDetails.partialPayments?[index].paidWith ?? "";

              final String paymentTitle =
              payWith == "cash_after_service"
                  ? "paid_amount".tr
                  : payWith == "digital" &&
                  bookingDetails.paymentMethod ==
                      "offline_payment"
                  ? ""
                  : 'paid_by'.tr;

              final String paymentMethodTitle =
              payWith == "digital"
                  ? "${bookingDetails.paymentMethod}".tr
                  : payWith == "cash_after_service"
                  ? "(${'cash_after_service'.tr})"
                  : payWith.tr;

              return Padding(
                padding: const EdgeInsets.only(
                  bottom: Dimensions.paddingSizeSmall,
                ),
                child: _walletRow(
                  context,
                  title: "$paymentTitle $paymentMethodTitle",
                  amount: bookingDetails
                      .partialPayments?[index].paidAmount ??
                      0,
                ),
              );
            },
          ),

          if ((bookingDetails.partialPayments?.length ?? 0) == 1 &&
              dueAmount > 0) ...[
            const Divider(height: 14),
            _summaryRow(
              context,
              title:
              "${_dueOrPaidLabel()} (${ "cash_after_service".tr})",
              amount: PriceConverter.convertPrice(
                dueAmount,
                isShowLongPrice: true,
              ),
            ),
          ],
        ],
      );
    }

    return _grandTotalRow(context, totalBookingAmount);
  }

  String _dueOrPaidLabel() {
    final status = bookingDetails.bookingStatus;

    if (status == "pending" ||
        status == "accepted" ||
        status == "ongoing") {
      return "due_amount".tr;
    }

    return "paid_amount".tr;
  }

  Widget _grandTotalRow(
      BuildContext context,
      double amount,
      ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 14,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).primaryColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'grand_total'.tr,
            style: robotoBold.copyWith(
              fontSize: Dimensions.fontSizeDefault,
              color: Theme.of(context).primaryColor,
            ),
          ),
          Flexible(
            child: Text(
              PriceConverter.convertPrice(
                amount,
                isShowLongPrice: true,
              ),
              textAlign: TextAlign.end,
              style: robotoBold.copyWith(
                fontSize: Dimensions.fontSizeLarge,
                color: Theme.of(context).primaryColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _paymentBox(
      BuildContext context, {
        required List<Widget> children,
      }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).primaryColor.withValues(alpha: 0.035),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Theme.of(context).primaryColor.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  Widget _walletRow(
      BuildContext context, {
        required String title,
        required double amount,
      }) {
    return Row(
      children: [
        Image.asset(
          Images.walletSmall,
          width: 17,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            overflow: TextOverflow.ellipsis,
            style: robotoRegular.copyWith(
              fontSize: Dimensions.fontSizeSmall,
              color: Theme.of(context).textTheme.bodyLarge?.color,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          PriceConverter.convertPrice(
            amount,
            isShowLongPrice: true,
          ),
          style: robotoMedium.copyWith(
            fontSize: Dimensions.fontSizeSmall,
            color: Theme.of(context).textTheme.bodyLarge?.color,
          ),
        ),
      ],
    );
  }
}

// Service item
class ServiceInfoItem extends StatelessWidget {
  final int index;
  final BookingDetailsController bookingDetailsController;
  final ItemService? bookingService;

  const ServiceInfoItem({
    super.key,
    required this.bookingService,
    required this.bookingDetailsController,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Theme.of(context)
              .dividerColor
              .withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  bookingService?.serviceName ?? "",
                  style: robotoMedium.copyWith(
                    fontSize: Dimensions.fontSizeDefault,
                    color: Theme.of(context).textTheme.bodyLarge?.color,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                PriceConverter.convertPrice(
                  BookingHelper.getBookingServiceUnitConst(
                    bookingService,
                  ),
                  isShowLongPrice: true,
                ),
                style: robotoBold.copyWith(
                  fontSize: Dimensions.fontSizeDefault,
                  color: Theme.of(context).primaryColor,
                ),
              ),
            ],
          ),

          if (bookingService?.variantKey != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    bookingService?.variantKey
                        ?.replaceAll("-", " ")
                        .capitalizeFirst ??
                        "",
                    style: robotoRegular.copyWith(
                      fontSize: Dimensions.fontSizeSmall,
                      color: Theme.of(context).hintColor,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .primaryColor
                        .withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    "${"qty".tr}: ${bookingService?.quantity}",
                    style: robotoMedium.copyWith(
                      fontSize: Dimensions.fontSizeSmall,
                      color: Theme.of(context).primaryColor,
                    ),
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 8),

          priceText(
            "unit_price".tr,
            bookingService?.serviceCost ?? "0",
            context,
          ),
        ],
      ),
    );
  }
}

Widget priceText(String title, var amount, context) {
  return Row(
    children: [
      Text(
        "$title: ",
        style: robotoRegular.copyWith(
          fontSize: Dimensions.fontSizeSmall,
          color: Theme.of(context).hintColor,
        ),
      ),
      Text(
        PriceConverter.convertPrice(
          amount,
          isShowLongPrice: true,
        ),
        style: robotoRegular.copyWith(
          fontSize: Dimensions.fontSizeSmall,
          color: Theme.of(context).hintColor,
        ),
      ),
    ],
  );
}
