import 'package:get/get.dart';
import '../../../utils/core_export.dart';

class SubscriptionRepo{
  final ApiClient apiClient;
  final SharedPreferences sharedPreferences;
  SubscriptionRepo({required this.apiClient,required this.sharedPreferences});

  Future<Response> getSubcategorySubscriptionList(int offset, {String? categoryId}) async {
    return await apiClient.getData("${AppConstants.subscriptionListUrl}?limit=${Get.find<SplashController>().configModel?.content?.paginationLimit}&offset=$offset&category_id=${categoryId ?? ""}");
  }



  Future<Response> changeSubscriptionStatus(String id) async {
    return await apiClient.postData(AppConstants.changeSubscriptionStatusUrl, {'sub_category_id': [id]});
  }
}