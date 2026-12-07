
import 'package:get/get.dart';
import 'package:demandium_serviceman/utils/core_export.dart';

class BookingListMenu extends SliverPersistentHeaderDelegate {
  @override
  Widget build(
      BuildContext context,
      double shrinkOffset,
      bool overlapsContent,
      ) {
    return GetBuilder<BookingRequestController>(
      builder: (bookingListController) {
        return Container(
          width: double.infinity,
          color: Theme.of(context).colorScheme.surface,
          padding: const EdgeInsets.symmetric(
            vertical: 7,
            horizontal: Dimensions.paddingSizeSmall,
          ),
          child: ListView.builder(
            itemCount: BooingListStatus.values.length,
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemBuilder: (context, index) {
              final status = BooingListStatus.values.elementAt(index);
              final bool isSelected =
                  bookingListController.bookingStatusState == status;

              return Padding(
                padding: const EdgeInsets.only(right: 9),
                child: InkWell(
                  borderRadius: BorderRadius.circular(25),
                  onTap: () {
                    bookingListController.updateBookingStatusState(status);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Colors.blue
                          : Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(25),
                      border: Border.all(
                        color: isSelected
                            ? Colors.blue
                            : Theme.of(context)
                            .dividerColor
                            .withValues(alpha: 0.5),
                      ),
                    ),
                    child: Center(
                      child: Text(
                        status.name.toLowerCase().tr,
                        style: robotoMedium.copyWith(
                          fontSize: Dimensions.fontSizeSmall,
                          fontWeight: FontWeight.w600,
                          color: isSelected
                              ? Colors.white
                              : Theme.of(context)
                              .textTheme
                              .bodyLarge
                              ?.color,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  @override
  double get maxExtent => 50;

  @override
  double get minExtent => 50;

  @override
  bool shouldRebuild(
      covariant SliverPersistentHeaderDelegate oldDelegate,
      ) {
    return true;
  }
}
