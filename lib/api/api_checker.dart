import 'package:demandium_serviceman/utils/core_export.dart';
import 'package:get/get.dart';

class ApiChecker {
  static void checkApi(Response response) {
    if(response.statusCode == 401) {
      Get.find<AuthController>().clearSharedData();
      if(Get.currentRoute!=RouteHelper.getSignInRoute('splash')){
        Get.offAllNamed(RouteHelper.getSignInRoute('splash'));
      }
    } else {
      String? errorMessage;
      if (response.body != null) {
        if (response.body is Map) {
          var errors = response.body['errors'];
          if (errors != null) {
            if (errors is List && errors.isNotEmpty) {
              if (errors[0] is Map && errors[0]['message'] != null) {
                errorMessage = errors[0]['message'].toString();
              } else {
                errorMessage = errors[0].toString();
              }
            } else if (errors is String) {
              errorMessage = errors;
            } else if (errors is Map && errors['message'] != null) {
              errorMessage = errors['message'].toString();
            }
          }
          if (errorMessage == null && response.body['message'] != null) {
            errorMessage = response.body['message'].toString();
          }
        }
      }
      errorMessage ??= response.statusText ?? "Error occurred";
      showCustomSnackBar(errorMessage);
    }
  }
}