
import 'package:demandium_serviceman/helper/extension_helper.dart';
import 'package:get/get.dart';
import 'package:demandium_serviceman/utils/core_export.dart';

class BookingRequestItem extends StatelessWidget {
  final BookingRequestModel? bookingRequestModel;
  final RepeatBooking? repeatBooking;

  const BookingRequestItem({
    super.key,
    this.bookingRequestModel,
    this.repeatBooking,
  });

  @override
  Widget build(BuildContext context) {
    final String status =
        repeatBooking?.bookingStatus ??
            bookingRequestModel?.bookingStatus ??
            '';

    final String bookingId =
        repeatBooking?.readableId ??
            bookingRequestModel?.readableId ??
            '';

    final String serviceName =
        bookingRequestModel?.subCategory?.name ?? '';

    final String bookingCreatedAt =
        repeatBooking?.createdAt ??
            bookingRequestModel!.createdAt!;

    final String? scheduledDate =
        repeatBooking?.serviceSchedule ??
            bookingRequestModel?.serviceSchedule;

    final double totalAmount =
    (repeatBooking?.totalBookingAmount ??
        bookingRequestModel?.totalBookingAmount ??
        0)
        .toDouble();

    final bool isProviderLocation =
        repeatBooking?.serviceLocation == 'provider' ||
            bookingRequestModel?.serviceLocation == 'provider';

    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: Dimensions.paddingSizeSmall,
        vertical: Dimensions.paddingSizeExtraSmall,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Theme.of(context).dividerColor.withValues(alpha: 0.35),
        ),
        boxShadow: Get.find<ThemeController>().darkTheme
            ? null
            : [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.045),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // BOOKING ID AND STATUS
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Dimensions.paddingSizeDefault,
                  Dimensions.paddingSizeDefault,
                  Dimensions.paddingSizeDefault,
                  Dimensions.paddingSizeSmall,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                '${"booking".tr} ',
                                style: robotoRegular.copyWith(
                                  fontSize: Dimensions.fontSizeSmall,
                                  color: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.color
                                      ?.withValues(alpha: 0.65),
                                ),
                              ),
                              Flexible(
                                child: Text(
                                  '#$bookingId',
                                  style: robotoBold.copyWith(
                                    fontSize: Dimensions.fontSizeLarge,
                                    color: Theme.of(context)
                                        .textTheme
                                        .bodyLarge
                                        ?.color,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (bookingRequestModel?.isRepeatBooking == 1)
                                Container(
                                  margin: const EdgeInsets.only(left: 6),
                                  padding: const EdgeInsets.all(3),
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.green,
                                  ),
                                  child: const Icon(
                                    Icons.repeat,
                                    color: Colors.white,
                                    size: 11,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            serviceName,
                            style: robotoRegular.copyWith(
                              fontSize: Dimensions.fontSizeSmall,
                              color: Theme.of(context)
                                  .textTheme
                                  .bodyLarge
                                  ?.color
                                  ?.withValues(alpha: 0.65),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 8),

                    // STATUS BADGE
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(30),
                        color: Get.isDarkMode
                            ? Colors.grey.withValues(alpha: 0.2)
                            : context.customThemeColors
                            .buttonBackgroundColorMap[status],
                      ),
                      child: Text(
                        status.tr,
                        style: robotoMedium.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: context.customThemeColors
                              .buttonTextColorMap[status],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              Divider(
                height: 1,
                thickness: 1,
                color: Theme.of(context)
                    .dividerColor
                    .withValues(alpha: 0.4),
              ),

              // BOOKING DATES AND TOTAL AMOUNT
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Dimensions.paddingSizeDefault,
                  Dimensions.paddingSizeDefault,
                  Dimensions.paddingSizeDefault,
                  Dimensions.paddingSizeDefault,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _bookingInfoRow(
                            context,
                            icon: Icons.calendar_today_outlined,
                            title: 'booking_date'.tr,
                            value: DateConverter.dateMonthYearTime(
                              DateConverter.isoUtcStringToLocalDate(
                                bookingCreatedAt,
                              ),
                            ),
                          ),

                          const SizedBox(height: 12),

                          if (scheduledDate != null)
                            _bookingInfoRow(
                              context,
                              icon: Icons.event_available_outlined,
                              title: 'scheduled_date'.tr,
                              value: DateConverter.dateMonthYearTime(
                                DateTime.tryParse(scheduledDate),
                              ),
                            ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 10),

                    // TOTAL AMOUNT
                    Container(
                      constraints: const BoxConstraints(minWidth: 85),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.blue.withValues(alpha: 0.07),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'total_amount'.tr,
                            style: robotoRegular.copyWith(
                              fontSize: 11,
                              color: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.color
                                  ?.withValues(alpha: 0.7),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            PriceConverter.convertPrice(totalAmount),
                            style: robotoBold.copyWith(
                              fontSize: Dimensions.fontSizeLarge,
                              color: Colors.blue,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // LOCATION
              Container(
                margin: const EdgeInsets.fromLTRB(
                  Dimensions.paddingSizeDefault,
                  0,
                  Dimensions.paddingSizeDefault,
                  Dimensions.paddingSizeDefault,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .textTheme
                      .bodyLarge!
                      .color!
                      .withValues(alpha: 0.045),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      color: Colors.blue,
                      size: 19,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isProviderLocation
                            ? 'provider_location'.tr
                            : 'customer_location'.tr,
                        style: robotoMedium.copyWith(
                          fontSize: Dimensions.fontSizeSmall,
                          color: Theme.of(context)
                              .textTheme
                              .bodyLarge
                              ?.color,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_ios,
                      size: 12,
                      color: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.color
                          ?.withValues(alpha: 0.6),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // OPEN BOOKING DETAILS
          Positioned.fill(
            child: CustomInkWell(
              onTap: () => Get.toNamed(
                RouteHelper.getBookingDetailsRoute(
                  bookingId:
                  repeatBooking?.id ?? bookingRequestModel!.id!,
                  isSubBooking: repeatBooking != null,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Widget bookingDate(String dateType, String date) {
  return Builder(
    builder: (context) {
      return Row(
        children: [
          Text(
            dateType,
            style: robotoRegularLow.copyWith(
              color: Theme.of(context).secondaryHeaderColor,
            ),
          ),
          Text(
            textDirection: TextDirection.ltr,
            DateConverter.dateMonthYearTime(
              DateConverter.isoUtcStringToLocalDate(date),
            ),
            style: robotoRegularLow.copyWith(
              color: Theme.of(context).secondaryHeaderColor,
            ),
          ),
        ],
      );
    },
  );
}

Widget _bookingInfoRow(
    BuildContext context, {
      required IconData icon,
      required String title,
      required String value,
    }) {
  return Row(
    children: [
      Icon(
        icon,
        size: 15,
        color: Colors.blue,
      ),
      const SizedBox(width: 7),
      Text(
        '$title: ',
        style: robotoRegular.copyWith(
          fontSize: 11,
          color: Theme.of(context)
              .textTheme
              .bodySmall
              ?.color
              ?.withValues(alpha: 0.7),
        ),
      ),
      Expanded(
        child: Text(
          value,
          style: robotoMedium.copyWith(
            fontSize: 11,
            color: Theme.of(context).textTheme.bodyLarge?.color,
          ),
          textDirection: TextDirection.ltr,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    ],
  );
}
