import 'package:get/get.dart';
import 'package:demandium_serviceman/utils/core_export.dart';

class LeadRepo {
  final ApiClient apiClient;
  LeadRepo({required this.apiClient});

  Future<Response> getLeads({required int offset, String status = 'all'}) async {
    return await apiClient.getData('${AppConstants.getLeadsUrl}?limit=10&offset=$offset&status=$status');
  }
}
