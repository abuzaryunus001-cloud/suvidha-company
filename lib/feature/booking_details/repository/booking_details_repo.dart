import 'package:demandium_serviceman/utils/core_export.dart';
import 'package:get/get.dart';

class BookingDetailsRepo {
  final ApiClient apiClient;

  BookingDetailsRepo({required this.apiClient});

  Future<Response> getBookingDetails({
    required String bookingID,
    required bool isSubBooking,
  }) async {
    return await apiClient.getData(
      "${isSubBooking ? AppConstants.subBookingDetailsUrl : AppConstants.bookingDetailsUrl}$bookingID",
    );
  }

  Future<Response> changeBookingStatus({
    required String bookingID,
    required String status,
    required String otp,
    List<MultipartBody>? photoEvidence,
    required bool isSubBooking,
  }) async {
    return await apiClient.postMultipartData(
      "${isSubBooking ? AppConstants.subBookingStatusUpdateUrl : AppConstants.bookingStatusUpdateUrl}/$bookingID",
      {'booking_status': status, '_method': 'put', 'booking_otp': otp},
      photoEvidence,
      null,
    );
  }

  Future<Response> ignoreBookingRequest(String bookingId) async {
    return await apiClient.postData(
      "${AppConstants.bookingIgnoreUrl}$bookingId",
      {'_method': 'post'},
    );
  }

  // servicemanPaymentMethod must be 'cash' or 'upi'.
  // The backend stores this separately from the customer's original payment method.
  Future<Response> changePaymentStatus(
      String bookingID,
      String paymentStatus, {
        required String servicemanPaymentMethod,
      }) async {
    return await apiClient.postData(
      "${AppConstants.paymentStatusUpdate}/$bookingID",
      {
        'payment_status': paymentStatus,
        'serviceman_payment_method': servicemanPaymentMethod,
        '_method': 'put',
      },
    );
  }

  Future<Response> getServiceListBasedOnSubcategory(
      String subCategoryId,
      ) async {
    return await apiClient.getData(
      "${AppConstants.serviceListBasedOnSubCategory}?limit=50&offset=1&sub_category_id=$subCategoryId",
    );
  }

  Future<Response> sendBookingOTPNotification(String? bookingId) {
    return apiClient.getData(
      "${AppConstants.bookingOTPNotificationUri}?booking_id=$bookingId",
    );
  }

  Future<Response> getBookingPriceList(String zoneId, String serviceInfo) {
    return apiClient.getData(
      "${AppConstants.getBookingPriceList}?zone_id=$zoneId&service_info=$serviceInfo",
    );
  }

  Future<Response> removeCartServiceFromServer({
    CartModel? cart,
    String? bookingId,
    String? zoneId,
  }) {
    return apiClient.postData(AppConstants.removeCartServiceFromServer, {
      "_method": "put",
      "booking_id": bookingId,
      "zone_id": zoneId,
      "variant_key": cart?.variantKey,
      "service_id": cart?.serviceId,
    });
  }

  Future<Response> updateBooking({
    required isSubBooking,
    String? bookingId,
    String? subBookingId,
    String? zoneId,
    String? paymentStatus,
    String? servicemanId,
    String? serviceSchedule,
    String? serviceInfo,
  }) {
    return apiClient.postData(
      isSubBooking
          ? AppConstants.updateSubBooking
          : AppConstants.updateRegularBooking,
      {
        "_method": "put",
        "booking_id": bookingId,
        "booking_repeat_id": subBookingId,
        "zone_id": zoneId,
        "payment_status": paymentStatus,
        "serviceman_id": servicemanId,
        "service_schedule": serviceSchedule,
        "service_info": serviceInfo,
      },
    );
  }

  Future<Response> submitCancellationRequest({
    required String bookingId,
    required String reason,
    String? customReason,
    bool isSubBooking = false,
  }) async {
    return await apiClient.postData(
      AppConstants.bookingCancellationRequestUrl,
      {
        "booking_id": bookingId,
        "reason": reason,
        if (customReason != null && customReason.trim().isNotEmpty)
          "custom_reason": customReason.trim(),
        "is_sub_booking": isSubBooking ? 1 : 0,
      },
    );
  }

  Future<Response> getCancellationStatus(String bookingId) async {
    return await apiClient.getData(
      '${AppConstants.bookingCancellationStatusUrl}$bookingId',
    );
  }
}
