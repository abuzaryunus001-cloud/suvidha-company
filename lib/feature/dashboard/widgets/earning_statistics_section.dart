import 'package:get/get.dart';
import 'package:demandium_serviceman/utils/core_export.dart';
import 'monthly_dashboard_chart.dart';

class BookingStatisticsSection extends GetView<DashboardController> {
  const BookingStatisticsSection({super.key});
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Dimensions.paddingSizeDefault,
            vertical: Dimensions.paddingSizeSmall,
          ),
          child: Text(
            "Booking Statistics",
            style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeLarge),
          ),
        ),
        Container(
          margin: const EdgeInsets.symmetric(
            horizontal: Dimensions.paddingSizeDefault,
          ),
          padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
            boxShadow: shadow,
          ),
          child: Row(
            children: [
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 150,
                  child: const MonthlyDashBoardChart(),
                ),
              ),
              const SizedBox(width: Dimensions.paddingSizeDefault),
              Expanded(
                flex: 1,
                child: GetBuilder<DashboardController>(
                  builder: (controller) {
                    double totalEarnings = controller.monthlyChartList.fold(
                      0,
                      (sum, item) => sum + item.y,
                    );
                    int completed = controller.cards.completedBookings ?? 0;
                    int canceled = controller.cards.canceledBookings ?? 0;
                    int pending = controller.cards.pendingBookings ?? 0;
                    int ongoing = controller.cards.ongoingBookings ?? 0;
                    int total = completed + canceled + pending + ongoing;
                    double rate = total > 0 ? (completed / total) * 100 : 0;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildStatItem(
                          context,
                          "Earnings",
                          PriceConverter.convertPrice(totalEarnings),
                          const Color(0xFF5287F8),
                        ),
                        const SizedBox(height: Dimensions.paddingSizeSmall),
                        _buildStatItem(
                          context,
                          "Completed Jobs",
                          completed.toString(),
                          const Color(0xFF329F6F),
                        ),
                        const SizedBox(height: Dimensions.paddingSizeSmall),
                        _buildStatItem(
                          context,
                          "Acceptance Rate",
                          "${rate.toStringAsFixed(0)}%",
                          const Color(0xFFE8AB30),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatItem(
    BuildContext context,
    String title,
    String value,
    Color color,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: robotoBold.copyWith(
            fontSize: Dimensions.fontSizeLarge,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          title,
          style: robotoRegular.copyWith(
            fontSize: Dimensions.fontSizeSmall,
            color: Theme.of(context).disabledColor,
          ),
        ),
      ],
    );
  }
}
