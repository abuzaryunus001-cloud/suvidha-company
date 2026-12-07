
import 'package:get/get.dart';
import 'package:demandium_serviceman/utils/core_export.dart';

class BookingDetailsProviderInfo extends StatelessWidget {
  final BookingDetailsContent bookingDetails;

  const BookingDetailsProviderInfo({
    super.key,
    required this.bookingDetails,
  });

  @override
  Widget build(BuildContext context) {
    final provider = bookingDetails.provider ??
        bookingDetails.subBooking?.provider;

    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: Dimensions.paddingSizeDefault,
        vertical: Dimensions.paddingSizeSmall,
      ),
      padding: const EdgeInsets.all(
        Dimensions.paddingSizeDefault,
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 34,
                width: 34,
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .primaryColor
                      .withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.business_outlined,
                  color: Theme.of(context).primaryColor,
                  size: 19,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                "provider_info".tr,
                style: robotoBold.copyWith(
                  fontSize: Dimensions.fontSizeDefault,
                  color: Theme.of(context)
                      .textTheme
                      .bodyLarge
                      ?.color,
                ),
              ),
            ],
          ),

          const SizedBox(height: Dimensions.paddingSizeDefault),

          BottomCard(
            name: provider?.companyName ?? "",
            phone: provider?.companyPhone ?? "",
            image: provider?.logoFullPath ?? "",
          ),
        ],
      ),
    );
  }
}
