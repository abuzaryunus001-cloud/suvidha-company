import 'dart:convert';
import 'package:demandium_serviceman/feature/service_details/repo/service_details_repo.dart';
import 'package:demandium_serviceman/utils/core_export.dart';
import 'package:demandium_serviceman/feature/html/repository/html_repo.dart';
import 'package:demandium_serviceman/feature/notifications/repository/notification_repo.dart';
import 'package:get/get.dart';

import '../feature/service_details/controller/service_category_controller.dart';
import '../feature/service_details/controller/service_details_controller.dart';
import '../feature/service_details/repo/service_repo.dart';
import '../feature/subscriptions/controller/subcategory_subscription_controller.dart';
import '../feature/subscriptions/repo/subscription_repo.dart';
import 'package:demandium_serviceman/feature/wallet/repository/wallet_repo.dart';
import 'package:demandium_serviceman/feature/wallet/controller/wallet_controller.dart';
import 'package:demandium_serviceman/feature/leads/repo/lead_repo.dart';
import 'package:demandium_serviceman/feature/leads/controller/lead_controller.dart';

Future<Map<String, Map<String, String>>> init() async {
  /// Core
  final sharedPreferences = await SharedPreferences.getInstance();
  Get.lazyPut(() => sharedPreferences);
  Get.lazyPut(
    () => ApiClient(
      appBaseUrl: AppConstants.baseUrl,
      sharedPreferences: Get.find(),
    ),
  );

  /// Repository
  Get.lazyPut(
    () => SplashRepo(sharedPreferences: Get.find(), apiClient: Get.find()),
  );
  Get.lazyPut(
    () => AuthRepo(apiClient: Get.find(), sharedPreferences: Get.find()),
  );
  Get.lazyPut(() =>BookingDetailsRepo(apiClient: Get.find()));
  Get.lazyPut(() => DashboardRepository(apiClient: Get.find()));
  Get.lazyPut(() => ConversationRepo(apiClient: Get.find()));
  Get.lazyPut(
    () => NotificationRepo(apiClient: Get.find(), sharedPreferences: Get.find()),);
  Get.lazyPut(() => BookingRequestRepo(apiClient: Get.find()));
  Get.lazyPut(() => UserRepo(apiClient: Get.find()));
  Get.lazyPut(() => HtmlRepository(apiClient: Get.find()));
  Get.lazyPut(() => WalletRepo(apiClient: Get.find()));
  Get.lazyPut(() => LeadRepo(apiClient: Get.find()));

  /// Controller
  Get.lazyPut(() => SplashController(splashRepo: Get.find()));
  Get.lazyPut(() => ThemeController(sharedPreferences: Get.find()));
  Get.lazyPut(() => AuthController(authRepo: Get.find()));
  Get.lazyPut(
    () => LocalizationController(
      sharedPreferences: Get.find(),
      apiClient: Get.find(),
    ),
  );
  Get.lazyPut(() => DashboardController(dashboardRepository: Get.find()));
  Get.lazyPut(() => ConversationController(conversationRepo: Get.find()));
  Get.lazyPut(() => NotificationController(notificationRepo: Get.find()));
  Get.lazyPut(() => BookingRequestController(bookingRequestRepo: Get.find()));
  Get.lazyPut(() => UserController(userRepo: Get.find()));
  Get.lazyPut(() => HtmlViewController(htmlRepository: Get.find()));
  Get.lazyPut(() => WalletController(walletRepo: Get.find()));
  Get.lazyPut(() => BookingDetailsController(bookingDetailsRepo: Get.find()));
  Get.lazyPut(() => LeadController(leadRepo: Get.find()));

  Get.lazyPut(
    () => ServiceCategoryController(
      serviceRepo: ServiceRepo(apiClient: Get.find()),
    ),
  );
  Get.lazyPut(
    () => ServiceDetailsController(
      serviceDetailsRepo: ServiceDetailsRepo(
        apiClient: Get.find(),
        sharedPreferences: Get.find(),
      ),
    ),
  );
  Get.lazyPut(
    () => SubcategorySubscriptionController(
      subscriptionRepo: SubscriptionRepo(
        apiClient: Get.find(),
        sharedPreferences: Get.find(),
      ),
    ),
  );
  Map<String, Map<String, String>> languages = {};
  for (LanguageModel languageModel in AppConstants.languages) {
    String jsonStringValues = await rootBundle.loadString(
      'assets/language/${languageModel.languageCode}.json',
    );
    Map<String, dynamic> mappedJson = json.decode(jsonStringValues);
    Map<String, String> jsonValue = {};
    mappedJson.forEach((key, value) {
      jsonValue[key] = value.toString();
    });
    languages['${languageModel.languageCode}_${languageModel.countryCode}'] =
        jsonValue;
  }
  return languages;
}
