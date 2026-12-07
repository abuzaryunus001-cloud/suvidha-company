
import 'package:demandium_serviceman/utils/core_export.dart';
import 'package:get/get.dart';

class BottomNavScreen extends StatefulWidget {
  final int pageIndex;

  const BottomNavScreen({super.key, required this.pageIndex});

  @override
  BottomNavScreenState createState() => BottomNavScreenState();
}

class BottomNavScreenState extends State<BottomNavScreen> {
  PageController? _pageController;
  int _pageIndex = 0;

  bool _canExit = GetPlatform.isWeb ? true : false;

  final List<Widget> _screens = [
    const DashBoardScreen(),
    const BookingListScreen(),
    const BookingHistoryScreen(),
  ];

  @override
  void initState() {
    super.initState();

    // Old page index 2 means History
    _pageIndex = widget.pageIndex == 2 ? 3 : widget.pageIndex;

    int initialPage = _pageIndex == 3 ? 2 : _pageIndex;
    _pageController = PageController(initialPage: initialPage);

    Future.delayed(const Duration(milliseconds: 200), _loadData);
  }

  void _loadData() async {
    await Get.find<DashboardController>().getDashboardData();

    Get.find<DashboardController>().getMonthlyBookingsDataForChart(
      DateConverter.stringYear(DateTime.now()),
      DateTime.now().month.toString(),
    );

    Get.find<DashboardController>().getYearlyBookingsDataForChart(
      DateConverter.stringYear(DateTime.now()),
    );

    Get.find<BookingRequestController>()
        .updateBookingStatusState(BooingListStatus.accepted);

    Get.find<BookingRequestController>().getBookingHistory('all', 1);

    Get.find<BookingRequestController>().updateBookingHistorySelectedIndex(0);

    Get.find<LocalizationController>().filterLanguage(shouldUpdate: false);

    Get.find<ConversationController>().getChannelList(1, type: "customer");
    Get.find<ConversationController>().getChannelList(1, type: "provider");

    Get.find<AuthController>().updateToken();
  }

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.of(context).padding;

    return CustomPopScopeWidget(
      onPopInvoked: () {
        if (_pageIndex != 0) {
          _setPage(0);
        } else if (_canExit) {
          exit(0);
        } else {
          showCustomSnackBar(
            'back_press_again_to_exit'.tr,
            type: ToasterMessageType.info,
          );

          _canExit = true;

          Timer(const Duration(seconds: 2), () {
            _canExit = false;
          });
        }
      },
      child: Scaffold(
        bottomNavigationBar: Container(
          padding: EdgeInsets.only(
            top: Dimensions.paddingSizeSmall,
            bottom: padding.bottom > 15
                ? 0
                : Dimensions.paddingSizeSmall,
          ),
          decoration: BoxDecoration(
            color: Get.isDarkMode
                ? Theme.of(context).colorScheme.surface
                : Colors.white,
            boxShadow: [
              BoxShadow(
                offset: const Offset(0, 1),
                blurRadius: 5,
                color: Colors.black.withValues(alpha: 0.12),
              ),
            ],
          ),
          child: SafeArea(
            child: Row(
              children: [
                _getBottomNavItem(0, Icons.home_outlined, 'Home'),
                _getBottomNavItem(1, Icons.calendar_month_outlined, 'Bookings'),
                _getBottomNavItem(2, Icons.account_balance_wallet_outlined, 'Wallet'),
                _getBottomNavItem(3, Icons.history, 'History'),
                _getBottomNavItem(4, Icons.person_outline, 'Profile'),
              ],
            ),
          ),
        ),
        body: PageView(
          controller: _pageController,
          physics: const NeverScrollableScrollPhysics(),
          children: _screens,
        ),
      ),
    );
  }

  void _setPage(int pageIndex) {
    if (pageIndex == 2) {
      Get.toNamed(RouteHelper.getWalletRoute());
      return;
    }

    if (pageIndex == 4) {
      Get.toNamed(RouteHelper.getProfileRoute());
      return;
    }

    int screenIndex = pageIndex == 3 ? 2 : pageIndex;

    setState(() {
      _pageController!.jumpToPage(screenIndex);
      _pageIndex = pageIndex;
    });
  }

  Widget _getBottomNavItem(int index, IconData icon, String title) {
    final selected = _pageIndex == index;

    return Expanded(
      child: InkWell(
        onTap: () => _setPage(index),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 22,
              color: selected ? const Color(0xFF0756D9) : const Color(0xFF475467),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              maxLines: 1,
              style: robotoRegular.copyWith(
                fontSize: 10,
                color: selected ? const Color(0xFF0756D9) : const Color(0xFF475467),
                fontWeight: selected
                    ? FontWeight.bold
                    : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
