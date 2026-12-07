import 'package:demandium_serviceman/utils/core_export.dart';
import 'package:get/get.dart';

class RecentBookingCard extends StatelessWidget {
  final DashboardBooking booking;

  const RecentBookingCard({super.key, required this.booking});

  @override
  Widget build(BuildContext context) {
    final bool hasDetail =
        (booking.detail?.isNotEmpty ?? false) && booking.detail![0].service != null;

    String serviceName = hasDetail ? (booking.detail![0].service!.name ?? '') : '';
    String serviceImage = hasDetail
        ? (booking.detail![0].service!.thumbnailFullPath ?? '')
        : '';

    if (serviceName.isEmpty) {
      serviceName = booking.subCategory?.name ?? booking.category?.name ?? 'Service Booking';
    }
    if (serviceImage.isEmpty) {
      serviceImage = booking.subCategory?.imageFullPath ?? booking.category?.imageFullPath ?? '';
    }

    final String status = (booking.bookingStatus ?? 'Booking').tr;
    final Color statusColor = status.toLowerCase().contains('complete')
        ? const Color(0xFF168653)
        : const Color(0xFF0756D9);

    return GestureDetector(
      onTap: () {
        final id = booking.id;
        if (id != null && id.isNotEmpty) {
          Get.toNamed(RouteHelper.getBookingDetailsRoute(bookingId: id));
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: Dimensions.paddingSizeSmall),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: const Color(0xFFE5EAF2)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.045),
              blurRadius: 9,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(11),
              child: Container(
                width: 66,
                height: 66,
                color: const Color(0xFFEAF1FC),
                child: CustomImage(image: serviceImage, height: 66, width: 66),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          serviceName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: robotoBold.copyWith(
                            color: const Color(0xFF172B4D),
                            fontSize: Dimensions.fontSizeDefault,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          status.toUpperCase(),
                          style: robotoBold.copyWith(
                            color: statusColor,
                            fontSize: 9,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if ((booking.readableId?.toString() ?? '').isNotEmpty)
                    Text(
                      'Booking #${booking.readableId}',
                      style: robotoRegular.copyWith(
                        color: Theme.of(context).disabledColor,
                        fontSize: Dimensions.fontSizeSmall,
                      ),
                    ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Icon(Icons.payments_outlined, size: 15, color: statusColor),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          PriceConverter.convertPrice(
                            (booking.totalBookingAmount ?? 0).toDouble(),
                          ),
                          style: robotoBold.copyWith(
                            color: const Color(0xFF172B4D),
                            fontSize: Dimensions.fontSizeDefault,
                          ),
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded, color: Colors.grey),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
