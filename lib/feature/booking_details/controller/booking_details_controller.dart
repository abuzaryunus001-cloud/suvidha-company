
import 'package:get/get.dart';
import 'package:demandium_serviceman/utils/core_export.dart';
import 'package:demandium_serviceman/helper/location_tracker_helper.dart';
import 'package:demandium_serviceman/feature/booking_details/model/cancellation_request_model.dart';

class BookingDetailsController extends GetxController
    implements GetxService {
  final BookingDetailsRepo bookingDetailsRepo;

  BookingDetailsController({required this.bookingDetailsRepo});

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isIgnoreButtonLoading = false;
  bool get isIgnoreButtonLoading => _isIgnoreButtonLoading;

  String _otp = '';
  String get otp => _otp;

  bool _isUpdate = false;
  bool get isUpdate => _isUpdate;

  // Tracks which booking status action is currently being submitted.
  String _updatingStatus = '';
  String get updatingStatus => _updatingStatus;

  CancellationRequestModel? _cancellationRequest;
  CancellationRequestModel? get cancellationRequest => _cancellationRequest;

  bool _isSubmittingCancellation = false;
  bool get isSubmittingCancellation => _isSubmittingCancellation;

  bool get hasPendingCancellationRequest =>
      _cancellationRequest?.status == CancellationRequestStatus.pending;

  bool isUpdatingStatus(String status) {
    return _isUpdate && _updatingStatus == status;
  }

  String _dropDownValue = "";
  String get dropDownValue => _dropDownValue;

  bool _isWrongOtpSubmitted = false;
  bool get isWrongOtpSubmitted => _isWrongOtpSubmitted;

  ScrollController scrollController = ScrollController();
  ScrollController completedServiceImagesScrollController =
  ScrollController();

  BookingDetailsModel? _bookingDetails;
  BookingDetailsModel? get bookingDetails => _bookingDetails;

  bool _showPhotoEvidenceField = false;
  bool get showPhotoEvidenceField => _showPhotoEvidenceField;

  List<XFile> _photoEvidence = [];
  List<XFile> get pickedPhotoEvidence => _photoEvidence;

  bool _hideResendButton = false;
  bool get hideResendButton => _hideResendButton;

  final List<MultipartBody> _selectedIdentityImageList = [];
  List<MultipartBody> get selectedIdentityImageList =>
      _selectedIdentityImageList;

  var bookingPageCurrentState =
      BookingDetailsTabControllerState.bookingDetails;

  final List<Tab> myTabs = <Tab>[
    Tab(text: 'booking_details'.tr),
    Tab(text: 'status'.tr),
  ];

  final List<String> statusTypeList = [
    "ongoing",
    "completed",
    "canceled"
  ];

  Future<void> getBookingDetails({
    required String bookingID,
    required bool isSubBooking,
  }) async {
    Response response = await bookingDetailsRepo.getBookingDetails(
      bookingID: bookingID,
      isSubBooking: isSubBooking,
    );

    if (response.statusCode == 200) {
      _bookingDetails = BookingDetailsModel.fromJson(response.body);

      Get.find<BookingEditController>().getServiceListBasedOnSubcategory(
        subCategoryId:
        bookingDetails
            ?.bookingContent
            ?.bookingDetailsContent
            ?.subCategoryId ??
            bookingDetails
                ?.bookingContent
                ?.bookingDetailsContent
                ?.subBooking
                ?.subCategoryId ??
            "",
      );

      _dropDownValue =
          _bookingDetails
              ?.bookingContent
              ?.bookingDetailsContent
              ?.bookingStatus ??
              "";

      if (_dropDownValue == "ongoing" ||
          _dropDownValue == "accepted") {
        LocationTrackerHelper.startLocationUpdates();
      }

      _hideCanceledOption();
      await fetchCancellationStatus(bookingID);
    } else {
      ApiChecker.checkApi(response);
    }

    _isLoading = false;
    update();
  }

  Future<bool> sendBookingOTPNotification(
      String? bookingId, {
        bool shouldUpdate = true,
      }) async {
    if (shouldUpdate) {
      _hideResendButton = true;
      update();
    }

    Response response =
    await bookingDetailsRepo.sendBookingOTPNotification(
      bookingId,
    );

    bool isSuccess;

    if (response.statusCode == 200) {
      isSuccess = true;
    } else {
      ApiChecker.checkApi(response);
      isSuccess = false;
    }

    _hideResendButton = false;
    update();

    return isSuccess;
  }

  Future<void> ignoreBookingRequest(String bookingId) async {
    NotificationHelper.stopRinging();

    _isIgnoreButtonLoading = true;
    update();

    Response response =
    await bookingDetailsRepo.ignoreBookingRequest(
      bookingId,
    );

    print("response==${response.body}");

    if (response.statusCode == 200) {
      showCustomSnackBar(
        response.body["message"],
        type: ToasterMessageType.success,
      );

      Get.find<BookingRequestController>().getBookingList(
        Get.find<BookingRequestController>()
            .bookingStatusState.name.toLowerCase(),
        1,
      );
    } else {
      ApiChecker.checkApi(response);
    }

    _isIgnoreButtonLoading = false;
    update();
  }

  // BOOKING STATUS UPDATE
  Future<bool> changeBookingStatus({
    required String bookingId,
    required String bookingStatus,
    required isSubBooking,
    bool isBack = false,
  }) async {
    // Prevent two status changes from being submitted at the same time.
    if (_isUpdate) return false;

    _isUpdate = true;
    _updatingStatus = bookingStatus;
    update();

    try {
      List<MultipartBody> multiParts = [];

      for (XFile file in _photoEvidence) {
        multiParts.add(
          MultipartBody('evidence_photos[]', file),
        );
      }

      final currentStatus =
          bookingDetails
              ?.bookingContent
              ?.bookingDetailsContent
              ?.bookingStatus ??
              '';

      // Prevent direct technician cancellation; must go through Admin approval.
      if (bookingStatus == 'canceled') {
        _isUpdate = false;
        _updatingStatus = '';
        update();
        showCustomSnackBar(
          'Direct cancellation is disabled. Please submit a cancellation request for Admin approval.',
          type: ToasterMessageType.info,
        );
        return false;
      }

      if (bookingStatus == 'ongoing' &&
          currentStatus == 'canceled') {
        showCustomSnackBar(
          'service_ongoing_can_not_cancel_booking'.tr,
          type: ToasterMessageType.info,
        );
        return false;
      }

      Response response =
      await bookingDetailsRepo.changeBookingStatus(
        bookingID: bookingId,
        status: bookingStatus,
        otp: otp,
        isSubBooking: isSubBooking,
        photoEvidence: multiParts,
      );

      if (response.statusCode == 200 &&
          response.body["response_code"] ==
              "status_update_success_200") {
        await getBookingDetails(
          bookingID: bookingId,
          isSubBooking: isSubBooking,
        );

        if (bookingStatus == 'ongoing' ||
            bookingStatus == 'accepted') {
          LocationTrackerHelper.startLocationUpdates();
        } else if (bookingStatus == 'completed' ||
            bookingStatus == 'canceled') {
          LocationTrackerHelper.stopLocationUpdates();
        }

        if (isBack) {
          Get.back();
        }

        showCustomSnackBar(
          response.body['message'],
          type: ToasterMessageType.success,
        );

        Get.find<BookingRequestController>().getBookingList(
          Get.find<BookingRequestController>()
              .bookingStatusState.name.toLowerCase(),
          1,
        );

        Get.find<BookingRequestController>().getBookingHistory(
          Get.find<BookingRequestController>()
              .bookingHistoryStatus[
          Get.find<BookingRequestController>()
              .bookingHistorySelectedIndex],
          1,
        );

        return true;
      } else {
        if (response.body != null &&
            response.body["response_code"] == "default_403") {
          if (bookingStatus == "completed" && otp.isNotEmpty) {
            _isWrongOtpSubmitted = true;
          }
        }

        showCustomSnackBar(
          response.body != null &&
              response.body['message'] != null
              ? response.body['message']
              : (response.statusText ?? 'Status update failed'),
          type: ToasterMessageType.error,
        );

        return false;
      }
    } catch (e) {
      showCustomSnackBar(
        'Status update failed: $e',
        type: ToasterMessageType.error,
      );

      return false;
    } finally {
      _isUpdate = false;
      _updatingStatus = '';
      update();
    }
  }

  void setPhotoEvidence(List<XFile> images) {
    _photoEvidence = images;
    update();
  }

  // PAYMENT STATUS UPDATE
  Future<bool> changePaymentStatus(
      String bookingId,
      String paymentStatus, {
        String? servicemanPaymentMethod,
      }) async {
    try {
      final Response response =
      await bookingDetailsRepo.changePaymentStatus(
        bookingId,
        paymentStatus,
        servicemanPaymentMethod: servicemanPaymentMethod ?? '',
      );

      if (response.statusCode == 200) {
        showCustomSnackBar(
          'successfully_paid'.tr,
          type: ToasterMessageType.success,
        );
        return true;
      } else {
        showCustomSnackBar(
          response.body != null && response.body['message'] != null
              ? response.body['message']
              : 'Payment update failed',
          type: ToasterMessageType.error,
        );
        return false;
      }
    } catch (e) {
      showCustomSnackBar(
        'Payment update failed: $e',
        type: ToasterMessageType.error,
      );
      return false;
    } finally {
      update();
    }
  }

  void changePhotoEvidenceStatus({
    bool isUpdate = true,
    bool status = false,
  }) {
    _showPhotoEvidenceField = status;

    scrollController.animateTo(
      scrollController.position.maxScrollExtent,
      duration: const Duration(seconds: 1),
      curve: Curves.ease,
    );

    if (isUpdate) {
      update();
    }
  }

  void updateServicePageCurrentState(
      BookingDetailsTabControllerState
      bookingDetaisTabControllerState,
      ) {
    bookingPageCurrentState =
        bookingDetaisTabControllerState;
    update();
  }

  void setSelectedValue(String value) {
    _dropDownValue = value;
    update();
  }

  Future<void> pickPhotoEvidence({
    required bool isRemove,
    required bool isCamera,
  }) async {
    if (isRemove) {
      _photoEvidence = [];
      _showPhotoEvidenceField = false;
    } else {
      XFile? xFile = await ImagePicker().pickImage(
        source: isCamera
            ? ImageSource.camera
            : ImageSource.gallery,
        imageQuality: 50,
      );

      if (xFile != null) {
        _photoEvidence.add(xFile);

        if (Get.isDialogOpen == true) {
          Get.back();
        }

        changePhotoEvidenceStatus(
          isUpdate: false,
          status: true,
        );
      }

      update();
    }
  }

  void removePhotoEvidence(int index) {
    _photoEvidence.removeAt(index);
    update();
  }

  void setOtp(String otp) {
    _otp = otp;
    resetWrongOtpValue(shouldUpdate: false);

    if (otp != '') {
      update();
    }
  }

  void resetWrongOtpValue({
    bool shouldUpdate = true,
  }) {
    _isWrongOtpSubmitted = false;

    if (shouldUpdate) {
      update();
    }
  }

  _hideCanceledOption() {
    if (Get.find<SplashController>()
        .configModel
        ?.content
        ?.serviceManCanCancelBooking ==
        0 ||
        _bookingDetails
            ?.bookingContent
            ?.providerServicemanCanCancelBooking ==
            0) {
      //statusTypeList.remove('canceled');
    }
  }

  bool isShowChattingButton(
      BookingDetailsContent? bookingDetails,
      ) {
    return ((bookingDetails != null) &&
        (bookingDetails.bookingStatus == "pending" ||
            bookingDetails.bookingStatus == "accepted" ||
            bookingDetails.bookingStatus == "ongoing") &&
        (bookingPageCurrentState ==
            BookingDetailsTabControllerState.bookingDetails) &&
        (bookingDetails.serviceman != null ||
            bookingDetails.customer != null));
  }

  void resetBookingDetailsValue() {
    _photoEvidence = [];
    _showPhotoEvidenceField = false;

    bookingPageCurrentState =
        BookingDetailsTabControllerState.bookingDetails;

    _bookingDetails = null;
    _cancellationRequest = null;
  }

  void setCancellationRequest(CancellationRequestModel? request) {
    _cancellationRequest = request;
    update();
  }

  Future<bool> submitCancellationRequest({
    required String bookingId,
    required String reason,
    String? customReason,
    bool isSubBooking = false,
  }) async {
    if (hasPendingCancellationRequest) {
      showCustomSnackBar(
        'Cancellation approval is already pending for this lead.',
        type: ToasterMessageType.info,
      );
      return false;
    }

    _isSubmittingCancellation = true;
    update();

    try {
      Response response = await bookingDetailsRepo.submitCancellationRequest(
        bookingId: bookingId,
        reason: reason,
        customReason: customReason,
        isSubBooking: isSubBooking,
      );

      if (response.statusCode == 200) {
        final content = response.body is Map ? response.body['content'] : null;
        if (content is Map<String, dynamic>) {
          _cancellationRequest = CancellationRequestModel.fromJson(content);
        } else {
          _cancellationRequest = CancellationRequestModel(
            bookingId: bookingId,
            reason: reason,
            customReason: customReason,
            status: CancellationRequestStatus.pending,
            requestedAt: DateTime.now(),
          );
        }
        showCustomSnackBar(
          'Cancellation request submitted for Admin approval.',
          type: ToasterMessageType.success,
        );
        return true;
      } else {
        ApiChecker.checkApi(response);
        return false;
      }
    } finally {
      _isSubmittingCancellation = false;
      update();
    }
  }

  Future<void> fetchCancellationStatus(String bookingId) async {
    try {
      Response response = await bookingDetailsRepo.getCancellationStatus(bookingId);
      if (response.statusCode == 200 && response.body is Map) {
        final content = response.body['content'];
        if (content is Map<String, dynamic>) {
          _cancellationRequest = CancellationRequestModel.fromJson(content);
          update();
        }
      }
    } catch (_) {
      // Gracefully ignore if endpoint is not yet available or no request exists.
    }
  }
}

