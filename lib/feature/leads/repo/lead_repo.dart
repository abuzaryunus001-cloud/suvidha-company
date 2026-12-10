import 'package:get/get.dart';
import 'package:demandium_serviceman/utils/core_export.dart';

class LeadRepo {
  final ApiClient apiClient;
  LeadRepo({required this.apiClient});

  /// Backend filters leads to the logged-in serviceman's subscribed
  /// categories. [limit] is the page size; the controller fetches every page.
  Future<Response> getLeads({
    required int offset,
    String status = 'all',
    int limit = 100,
  }) async {
    return await apiClient.getData(
      '${AppConstants.getLeadsUrl}?limit=$limit&offset=$offset&status=$status',
    );
  }
}
