import 'package:get/get.dart';
import 'package:demandium_serviceman/utils/core_export.dart';
import 'business_booking_summary_card.dart';
import 'package:demandium_serviceman/feature/wallet/controller/wallet_controller.dart';

class BusinessSummerySection extends StatelessWidget {
  const BusinessSummerySection({super.key});
  @override
  Widget build(BuildContext context) {
    return GetBuilder<DashboardController>(
      builder: (controller) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Dimensions.paddingSizeDefault,
                vertical: Dimensions.paddingSizeSmall,
              ),
              child: Text(
                "bookings_summary".tr,
                style: robotoMedium.copyWith(
                  fontSize: Dimensions.fontSizeLarge,
                  color: Theme.of(context).textTheme.bodyLarge?.color,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Dimensions.paddingSizeDefault,
                vertical: Dimensions.paddingSizeSmall,
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: BusinessBookingSummaryCard(
                          count: controller.cards.pendingBookings ?? 0,
                          title: "total_assigned_booking".tr,
                          imagePath: Images.earning,
                          color: const Color(0xFF5287F8),
                        ),
                      ),
                      const SizedBox(width: Dimensions.paddingSizeSmall),
                      Expanded(
                        child: BusinessBookingSummaryCard(
                          count: controller.cards.completedBookings ?? 0,
                          title: "total_completed_booking".tr,
                          imagePath: Images.serviceMan,
                          color: const Color(0xFF329F6F),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: Dimensions.paddingSizeSmall),
                  Row(
                    children: [
                      Expanded(
                        child: BusinessBookingSummaryCard(
                          count: controller.cards.canceledBookings ?? 0,
                          title: "total_canceled_booking".tr,
                          imagePath: Images.booking,
                          color: const Color(0xFFE25353),
                        ),
                      ),
                      const SizedBox(width: Dimensions.paddingSizeSmall),
                      Expanded(
                        child: BusinessBookingSummaryCard(
                          count: controller.cards.ongoingBookings ?? 0,
                          title: "ongoing_booking".tr,
                          imagePath: Images.service,
                          color: const Color(0xFFE8AB30),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
