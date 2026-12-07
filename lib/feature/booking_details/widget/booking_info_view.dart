
import 'package:demandium_serviceman/feature/booking_details/widget/booking_service_location.dart';
import 'package:demandium_serviceman/helper/extension_helper.dart';
import 'package:get/get.dart';
import 'package:demandium_serviceman/utils/core_export.dart';

class BookingInformationView extends StatelessWidget {
  final BookingDetailsContent bookingDetails;
  final bool isSubBooking;

  const BookingInformationView({
    super.key,
    required this.bookingDetails,
    required this.isSubBooking,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Get.isDarkMode;
    final status = bookingDetails.bookingStatus ?? '';
    final isPartiallyPaid = bookingDetails.partialPayments != null &&
        bookingDetails.partialPayments!.isNotEmpty &&
        bookingDetails.isPaid == 0;
    final isPaid = bookingDetails.isPaid == 1;

    final Color statusColor = status == 'completed'
        ? Colors.green
        : status == 'canceled'
        ? Colors.red
        : Theme.of(context).primaryColor;

    return GetBuilder<BookingDetailsController>(
      builder: (bookingDetailsController) {
        return Container(
          margin: const EdgeInsets.symmetric(
            horizontal: Dimensions.paddingSizeDefault,
            vertical: Dimensions.paddingSizeSmall,
          ),
          padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : Colors.grey.withValues(alpha: 0.12),
            ),
            boxShadow: isDark ? null : lightShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Booking ID and Status
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${'booking'.tr} #${bookingDetails.readableId}',
                      overflow: TextOverflow.ellipsis,
                      style: robotoBold.copyWith(
                        fontSize: Dimensions.fontSizeLarge,
                        color: Theme.of(context).textTheme.bodyLarge?.color,
                      ),
                    ),
                  ),

                  if (isSubBooking)
                    const Padding(
                      padding: EdgeInsets.only(right: 6),
                      child: Icon(
                        Icons.repeat,
                        size: 17,
                        color: Colors.green,
                      ),
                    ),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      status.tr,
                      style: robotoMedium.copyWith(
                        fontSize: 11,
                        color: statusColor,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              // Booking Date
              _infoRow(
                context,
                icon: Icons.calendar_month,
                title: 'booking_date'.tr,
                value: bookingDetails.createdAt != null
                    ? DateConverter.dateMonthYearTime(
                  DateConverter.isoUtcStringToLocalDate(
                    bookingDetails.createdAt!,
                  ),
                )
                    : '--',
              ),

              if (bookingDetails.serviceSchedule != null) ...[
                const SizedBox(height: 13),
                _infoRow(
                  context,
                  icon: Icons.event_available,
                  title: 'scheduled_date'.tr,
                  value: DateConverter.dateMonthYearTime(
                    DateTime.tryParse(bookingDetails.serviceSchedule!),
                  ),
                ),
              ],

              const SizedBox(height: 18),
              Divider(
                color: Theme.of(context).dividerColor.withValues(alpha: 0.5),
              ),
              const SizedBox(height: 12),

              // Service Location
              Text(
                'Service Location',
                style: robotoBold.copyWith(
                  fontSize: Dimensions.fontSizeDefault,
                  color: Theme.of(context).textTheme.bodyLarge?.color,
                ),
              ),

              const SizedBox(height: 10),

              BookingServiceLocation(
                bookingDetails: bookingDetails,
                isSubBooking: isSubBooking,
              ),

              const SizedBox(height: 18),
              Divider(
                color: Theme.of(context).dividerColor.withValues(alpha: 0.5),
              ),
              const SizedBox(height: 12),

              // Payment Section
              Text(
                'payment_method'.tr,
                style: robotoBold.copyWith(
                  fontSize: Dimensions.fontSizeDefault,
                  color: Theme.of(context).textTheme.bodyLarge?.color,
                ),
              ),

              const SizedBox(height: 12),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      '${bookingDetails.paymentMethod?.tr ?? '--'}'
                          '${bookingDetails.partialPayments != null &&
                          bookingDetails.partialPayments!.isNotEmpty
                          ? ' & ${'wallet_balance'.tr}'
                          : ''}',
                      style: robotoRegular.copyWith(
                        fontSize: Dimensions.fontSizeSmall,
                        color: Theme.of(context).hintColor,
                      ),
                    ),
                  ),

                  const SizedBox(width: 8),

                  Text(
                    '${'payment_status'.tr}: ',
                    style: robotoRegular.copyWith(
                      fontSize: Dimensions.fontSizeSmall,
                      color: Theme.of(context).hintColor,
                    ),
                  ),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: (isPartiallyPaid
                          ? Colors.orange
                          : isPaid
                          ? Colors.green
                          : Colors.red)
                          .withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      isPartiallyPaid
                          ? 'partially_paid'.tr
                          : isPaid
                          ? 'paid'.tr
                          : 'unpaid'.tr,
                      style: robotoBold.copyWith(
                        fontSize: 11,
                        color: isPartiallyPaid
                            ? Colors.orange
                            : isPaid
                            ? Colors.green
                            : Colors.red,
                      ),
                    ),
                  ),
                ],
              ),

              if (bookingDetails.paymentMethod != 'cash_after_service' &&
                  bookingDetails.paymentMethod != 'offline_payment') ...[
                const SizedBox(height: 12),
                Text(
                  '${'transaction_id'.tr}: ${bookingDetails.transactionId ?? '--'}',
                  style: robotoRegular.copyWith(
                    fontSize: Dimensions.fontSizeSmall,
                    color: Theme.of(context).hintColor,
                  ),
                ),
              ],

              const SizedBox(height: 16),

              // Total Amount
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 13,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor.withValues(
                    alpha: isDark ? 0.15 : 0.07,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'amount'.tr,
                      style: robotoBold.copyWith(
                        fontSize: Dimensions.fontSizeDefault,
                        color: Theme.of(context).textTheme.bodyLarge?.color,
                      ),
                    ),
                    Text(
                      PriceConverter.convertPrice(
                        bookingDetails.totalBookingAmount ?? 0,
                        isShowLongPrice: true,
                      ),
                      style: robotoBold.copyWith(
                        fontSize: Dimensions.fontSizeLarge,
                        color: Theme.of(context).primaryColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _infoRow(
      BuildContext context, {
        required IconData icon,
        required String title,
        required String value,
      }) {
    return Row(
      children: [
        Container(
          height: 36,
          width: 36,
          decoration: BoxDecoration(
            color: Theme.of(context).primaryColor.withValues(alpha: 0.09),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            size: 18,
            color: Theme.of(context).primaryColor,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: robotoRegular.copyWith(
                  fontSize: 11,
                  color: Theme.of(context).hintColor,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                style: robotoMedium.copyWith(
                  fontSize: Dimensions.fontSizeSmall,
                  color: Theme.of(context).textTheme.bodyLarge?.color,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
