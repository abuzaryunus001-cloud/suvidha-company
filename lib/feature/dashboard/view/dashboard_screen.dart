import 'package:get/get.dart';
import 'package:demandium_serviceman/utils/core_export.dart';

import '../../wallet/controller/wallet_controller.dart';
import '../../leads/widgets/lead_section.dart';
import '../../leads/controller/lead_controller.dart' as lead;
import '../../wallet/view/wallet_screen.dart';
import '../../../helper/notification_helper.dart';

class DashBoardScreen extends StatefulWidget {
  const DashBoardScreen({super.key});

  @override
  State<DashBoardScreen> createState() => _DashBoardScreenState();
}

class _DashBoardScreenState extends State<DashBoardScreen> {
  bool _leadAlertEnabled = true;
  bool _isUpdatingLeadAlert = false;

  Future<void> _loadLeadAlertSetting() async {
    final enabled = await NotificationHelper.isLeadAlertEnabled();
    if (!mounted) return;
    setState(() => _leadAlertEnabled = enabled);
  }

  Future<void> _toggleLeadAlert() async {
    if (_isUpdatingLeadAlert) return;

    final newValue = !_leadAlertEnabled;

    setState(() {
      _leadAlertEnabled = newValue;
      _isUpdatingLeadAlert = true;
    });

    try {
      await NotificationHelper.setLeadAlertEnabled(newValue);
    } catch (e) {
      if (!mounted) return;
      setState(() => _leadAlertEnabled = !newValue);
      Get.snackbar(
        'Error',
        'Setting save nahi ho saki. Dobara try karein.',
      );
    } finally {
      if (mounted) {
        setState(() => _isUpdatingLeadAlert = false);
      }
    }
  }

  void _loadData() {
    Get.find<DashboardController>().getDashboardData(reload: false);
    Get.find<UserController>().getUserInfo();
    Get.find<lead.LeadController>().refreshAll();

    Get.find<DashboardController>().changeToYearlyEarnStatisticsChart(
      EarningType.monthly,
    );

    Get.find<DashboardController>().getMonthlyBookingsDataForChart(
      DateConverter.stringYear(DateTime.now()),
      DateTime.now().month.toString(),
      isRefresh: true,
    );

    Get.find<DashboardController>().getYearlyBookingsDataForChart(
      DateConverter.stringYear(DateTime.now()),
      isRefresh: true,
    );

    Get.find<NotificationController>().getNotifications(
      1,
      saveNotificationCount: false,
    );

    Get.find<WalletController>().getWalletData();
  }

  @override
  void initState() {
    super.initState();

    _loadLeadAlertSetting();
    Get.find<UserController>().getUserInfo();
    _checkSystemAlertWindowPermission();

    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      if (message.data['type'] == 'booking_request') {
        _loadData();
      }
    });
  }

  void _checkSystemAlertWindowPermission() async {
    if (await Permission.systemAlertWindow.isDenied) {
      await Permission.systemAlertWindow.request();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FC),
      body: RefreshIndicator(
        color: const Color(0xFF0756D9),
        onRefresh: () async {
          _loadData();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // HEADER
              Container(
                padding: EdgeInsets.fromLTRB(
                  18,
                  MediaQuery.of(context).padding.top + 15,
                  18,
                  22,
                ),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(0xFF073B91),
                      Color(0xFF0874E8),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(22),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      height: 43,
                      width: 43,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        'SC',
                        style: TextStyle(
                          color: Color(0xFF0756D9),
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(width: 11),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'SUVIDHA COMPANY',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Serviceman Dashboard',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // LEAD ALERT ON/OFF
                    InkWell(
                      onTap: _toggleLeadAlert,
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: _leadAlertEnabled
                              ? Colors.white
                              : Colors.black.withValues(alpha: 0.20),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white70),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _leadAlertEnabled
                                  ? Icons.notifications_active_rounded
                                  : Icons.notifications_off_rounded,
                              size: 17,
                              color: _leadAlertEnabled
                                  ? const Color(0xFF0756D9)
                                  : Colors.white,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              _isUpdatingLeadAlert
                                  ? '...'
                                  : (_leadAlertEnabled ? 'ON' : 'OFF'),
                              style: TextStyle(
                                color: _leadAlertEnabled
                                    ? const Color(0xFF0756D9)
                                    : Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(width: 3),

                    IconButton(
                      onPressed: () {
                        Get.find<NotificationController>()
                            .getNotifications(1);
                      },
                      icon: const Icon(
                        Icons.notifications_none_rounded,
                        color: Colors.white,
                        size: 27,
                      ),
                    ),
                  ],
                ),
              ),

              // WALLET + COMMISSION
              GetBuilder<WalletController>(
                builder: (walletController) {
                  return Container(
                    margin: const EdgeInsets.fromLTRB(14, 16, 14, 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF0878E8), Color(0xFF073B91)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: Color(0x330756D9),
                          blurRadius: 14,
                          offset: Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () {
                              Get.to(() => const WalletScreen());
                            },
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Row(
                                  children: [
                                    Icon(
                                      Icons.account_balance_wallet_outlined,
                                      color: Colors.white,
                                      size: 21,
                                    ),
                                    SizedBox(width: 7),
                                    Text(
                                      'Wallet Balance',
                                      style: TextStyle(
                                        color: Colors.black54,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 7),
                                Text(
                                  '₹${walletController.walletBalance.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 23,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Container(
                          height: 48,
                          width: 1,
                          color: Colors.white54,
                        ),
                        const SizedBox(width: 16),
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.percent_rounded,
                              color: Color(0xFFFFD52A),
                              size: 23,
                            ),
                            SizedBox(height: 3),
                            Text(
                              '${AppConstants.technicianCommissionPercent}%',
                              style: TextStyle(
                                fontSize: 22,
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'Commission',
                              style: TextStyle(
                                color: Colors.black54,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),

              // NEW LEADS
              _sectionTitle('New Leads'),
              const LeadSection(),

              // BOOKING SUMMARY
              const BusinessSummerySection(),

              // RECENT BOOKINGS
              const RecentActivitySection(),

              // BOOKING STATISTICS
              const BookingStatisticsSection(),

              const SizedBox(height: 25),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 21,
          fontWeight: FontWeight.bold,
          color: Color(0xFF172B4D),
        ),
      ),
    );
  }
}
