import 'package:demandium_serviceman/utils/core_export.dart';
import 'package:get/get.dart';

import '../../wallet/controller/wallet_controller.dart';

class MainAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String? title;
  final Color color;
  final double? titleFontSize;
  const MainAppBar({
    super.key,
    this.title,
    this.titleFontSize,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return GetBuilder<NotificationController>(
      builder: (notificationController) {
        return AppBar(
          elevation: 5,
          titleSpacing: -5,
          backgroundColor: Theme.of(context).colorScheme.surface,
          surfaceTintColor: Theme.of(context).cardColor,
          shadowColor: Get.isDarkMode
              ? Theme.of(context).primaryColor.withValues(alpha: 0.5)
              : Theme.of(context).primaryColor.withValues(alpha: 0.1),
          leading: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Dimensions.paddingSizeSmall + 3,
              vertical: Dimensions.paddingSizeExtraSmall,
            ),
            child: Image.asset(Images.appbarLogo),
          ),
          title: title != null
              ? Text(
                  title!.tr,
                  style: robotoBold.copyWith(
                    color: Theme.of(context).primaryColor,
                    fontSize: titleFontSize ?? Dimensions.fontSizeExtraLarge,
                  ),
                )
              : Image.asset(Images.logo, width: 110),
          actions: [
            GetBuilder<WalletController>(
              builder: (walletController) {
                return Container(
                  margin: const EdgeInsets.only(right: 10, top: 12, bottom: 12),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: Theme.of(context).primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: InkWell(
                    onTap: () {
                      Get.toNamed(RouteHelper.getWalletRoute());
                    },
                    child: Center(
                      child: Text(
                        PriceConverter.convertPrice(
                          walletController.walletBalance,
                        ),
                        style: robotoBold.copyWith(
                          color: Theme.of(context).primaryColor,
                          fontSize: Dimensions.fontSizeLarge,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),

            Padding(
              padding: const EdgeInsets.only(top: 10.0, right: 10),
              child: Stack(
                children: [
                  IconButton(
                    onPressed: () {
                      Get.to(const NotificationScreen());
                      notificationController.resetNotificationCount();
                    },
                    icon: Icon(
                      Icons.notifications,
                      color: Theme.of(context).primaryColor,
                      size: 28,
                    ),
                  ),
                  if (notificationController.unseenNotificationCount > 0)
                    Positioned(
                      right: 5,
                      top: 5,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.red,
                        ),
                        child: Text(
                          notificationController.unseenNotificationCount
                              .toString(),
                          style: robotoRegular.copyWith(
                            color: Colors.white,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Size get preferredSize => const Size(double.maxFinite, 55);
}
