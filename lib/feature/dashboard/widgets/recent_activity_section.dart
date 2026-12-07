import 'package:get/get.dart';
import 'package:demandium_serviceman/utils/core_export.dart';
import 'recent_booking_card.dart';

class RecentActivitySection extends StatelessWidget {
  const RecentActivitySection({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<DashboardController>(
      builder: (dashboardController) {
        // New/unaccepted requests are already rendered by LeadSection.
        // Do not render pending requests again in Recent Bookings.
        final List<DashboardBooking> bookingList =
            dashboardController.providerBookingRequests
                .where((booking) =>
                    (booking.bookingStatus ?? '').toLowerCase().trim() !=
                    'pending')
                .toList();

        // A booking can also be repeated in the dashboard API response.
        final Set<String> seenIds = <String>{};
        bookingList.retainWhere((booking) {
          final id = booking.id?.trim();
          return id != null && id.isNotEmpty && seenIds.add(id);
        });

        final visibleBookings = bookingList.take(5).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              color: Theme.of(context).colorScheme.surface,
              padding: const EdgeInsets.symmetric(
                horizontal: Dimensions.paddingSizeDefault + 3,
                vertical: Dimensions.paddingSizeSmall,
              ),
              child: Row(
                children: [
                  Image.asset(Images.dashboardProfile, height: 15, width: 15),
                  const SizedBox(width: Dimensions.paddingSizeSmall),
                  Text(
                    'Recent Bookings',
                    style: robotoMedium.copyWith(
                      fontSize: Dimensions.fontSizeLarge,
                    ),
                  ),
                  const Spacer(),
                  InkWell(
                    onTap: () => Get.toNamed(RouteHelper.getBookingReqRoute()),
                    child: Text(
                      'See All >',
                      style: robotoRegular.copyWith(
                        fontSize: Dimensions.fontSizeSmall,
                        color: Theme.of(context).disabledColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (visibleBookings.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: Dimensions.paddingSizeLarge,
                ),
                child: Center(
                  child: Text(
                    'your_recent_booking_will_appear_here'.tr,
                    style: robotoRegular.copyWith(
                      fontSize: Dimensions.fontSizeSmall,
                      color: Theme.of(context).disabledColor,
                    ),
                  ),
                ),
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: Dimensions.paddingSizeSmall,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor.withValues(
                    alpha: Get.isDarkMode ? 0.5 : 1,
                  ),
                  boxShadow: Get.find<ThemeController>().darkTheme
                      ? null
                      : shadow,
                ),
                child: ListView.separated(
                  itemCount: visibleBookings.length,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  separatorBuilder: (_, __) => const SizedBox(height: 2),
                  itemBuilder: (context, index) => RecentBookingCard(
                    booking: visibleBookings[index],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
