import 'package:get/get.dart';
import '../../../api/api_client.dart';
import '../../../utils/app_constants.dart';

class ServiceRepo {
  final ApiClient apiClient;

  ServiceRepo({required this.apiClient});

  Future<Response> getCategoryList({String? providerId, String? zoneId}) async {
    final providerQuery = providerId == null ? "" : "&provider_id=$providerId";
    String url = AppConstants.serviceCategoryUrl;
    if (apiClient.token == null || apiClient.token!.isEmpty) {
      url = '/api/v1/customer/category';
    }
    Map<String, String> headers = Map.from(apiClient.mainHeaders);
    if (zoneId != null) {
      headers['zoneid'] = zoneId;
    }
    return await apiClient.getData(
      "$url?limit=100&offset=1$providerQuery",
      headers: headers,
    );
  }

  Future<Response> getSubCategoryList(
    String id,
    int offset, {
    String? providerId,
    String? zoneId,
  }) async {
    final providerQuery = providerId == null ? "" : "&provider_id=$providerId";
    String url = AppConstants.serviceSubcategoryUrl;
    if (apiClient.token == null || apiClient.token!.isEmpty) {
      url = '/api/v1/customer/category/childes';
    }
    Map<String, String> headers = Map.from(apiClient.mainHeaders);
    if (zoneId != null) {
      headers['zoneid'] = zoneId;
    }
    return await apiClient.getData(
      "$url?limit=100&offset=$offset&id=$id$providerQuery",
      headers: headers,
    );
  }

  Future<Response> getServiceListBasedOnSubcategory(
    String subCategoryId, {
    String queryText = "",
    String? zoneId,
  }) async {
    Map<String, String> headers = Map.from(apiClient.mainHeaders);
    if (zoneId != null) {
      headers['zoneid'] = zoneId;
    }
    String url;
    if (apiClient.token == null || apiClient.token!.isEmpty) {
      url = '/api/v1/customer/service/sub-category/$subCategoryId?limit=100&offset=1';
    } else {
      url = "${AppConstants.serviceListBasedOnSubCategory}?limit=100&offset=1&sub_category_id=$subCategoryId&search=$queryText";
    }
    return await apiClient.getData(
      url,
      headers: headers,
    );
  }

  Future<Response> changeSubscriptionStatus(String id) async {
    return await apiClient.postData(AppConstants.changeSubscriptionStatusUrl, {
      'sub_category_id': [id],
    });
  }
}
