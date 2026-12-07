import 'package:get/get.dart';
import 'package:demandium_serviceman/utils/core_export.dart';

class BookingDetailsWidget extends StatefulWidget {
  final String? bookingId;
  final bool isSubBooking;

  const BookingDetailsWidget({
    super.key,
    this.bookingId,
    required this.isSubBooking,
  });

  @override
  State<BookingDetailsWidget> createState() => _BookingDetailsWidgetState();
}

class _BookingDetailsWidgetState extends State<BookingDetailsWidget> {
  @override
  Widget build(BuildContext context) {
    return GetBuilder<BookingDetailsController>(
      builder: (bookingDetailsController) {
        final bookingDetailsModel = bookingDetailsController.bookingDetails;
        final bookingDetails = bookingDetailsController
            .bookingDetails
            ?.bookingContent
            ?.bookingDetailsContent;

        bool showDeliveryConfirmImage =
            bookingDetailsController.showPhotoEvidenceField;
        ConfigModel? configModel = Get.find<SplashController>().configModel;

        int isGuest = bookingDetails?.isGuest ?? 0;
        bool isPartial =
        (bookingDetails != null &&
            bookingDetails.partialPayments != null &&
            bookingDetails.partialPayments!.isNotEmpty)
            ? true
            : false;

        String bookingStatus = bookingDetails?.servicemanId == null
            ? ""
            : bookingDetails?.bookingStatus ?? "";

        bool subBookingPaid =
            widget.isSubBooking && bookingDetails?.isPaid == 1;

        bool isEditBooking =
            (configModel?.content?.serviceManCanEditBooking == 1 &&
                bookingDetailsController
                    .bookingDetails
                    ?.bookingContent
                    ?.providerServicemanCanEditBooking ==
                    1) &&
                (!subBookingPaid &&
                    !isPartial &&
                    (bookingStatus == "accepted" || bookingStatus == "ongoing") &&
                    ((isGuest == 1 &&
                        bookingDetails?.paymentMethod != "cash_after_service")
                        ? false
                        : true));

        return bookingDetailsModel == null &&
            bookingDetailsModel?.bookingContent == null
            ? const BookingDetailsShimmer()
            : bookingDetailsModel != null &&
            bookingDetailsModel.bookingContent == null
            ? SizedBox(
          height: Get.height * 0.7,
          child: BookingEmptyScreen(bookingId: widget.bookingId ?? ""),
        )
            : Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: SingleChildScrollView(
                controller: bookingDetailsController.scrollController,
                child: Column(
                  children: [
                    const SizedBox(height: Dimensions.paddingSizeSmall),

                    // EDIT BOOKING AND INVOICE BUTTONS
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(
                          width: Dimensions.paddingSizeDefault,
                        ),
                        Expanded(
                          child: CustomButton(
                            btnTxt: "edit_booking".tr,
                            icon: Icons.edit,
                            color: Colors.blue,
                            height: 48,
                            radius: 12,
                            onPressed: isEditBooking
                                ? () {
                              Get.to(
                                    () => BookingEditScreen(
                                  isSubBooking: widget.isSubBooking,
                                ),
                              );
                            }
                                : null,
                          ),
                        ),
                        if (bookingStatus == 'accepted' ||
                            bookingStatus == 'ongoing' ||
                            bookingStatus == 'completed')
                          const SizedBox(
                            width: Dimensions.paddingSizeSmall,
                          ),
                        if (bookingStatus == 'accepted' ||
                            bookingStatus == 'ongoing' ||
                            bookingStatus == 'completed')
                          CustomButton(
                            width: 120,
                            height: 48,
                            radius: 12,
                            btnTxt: "invoice".tr,
                            icon: Icons.file_present,
                            color: Colors.blue,
                            onPressed: () async {
                              Get.dialog(
                                const CustomLoader(),
                                barrierDismissible: false,
                              );

                              String languageCode =
                                  Get.find<LocalizationController>()
                                      .locale
                                      .languageCode;

                              String uri =
                                  "${AppConstants.baseUrl}${widget.isSubBooking ? AppConstants.singleRepeatBookingInvoiceUrl : AppConstants.regularBookingInvoiceUrl}${bookingDetails?.id}/$languageCode";

                              if (kDebugMode) {
                                print("Uri : $uri");
                              }

                              await _launchUrl(Uri.parse(uri));
                              Get.back();
                            },
                          ),
                        const SizedBox(
                          width: Dimensions.paddingSizeDefault,
                        ),
                      ],
                    ),

                    const SizedBox(
                      height: Dimensions.paddingSizeExtraSmall,
                    ),

                    BookingInformationView(
                      bookingDetails: bookingDetails!,
                      isSubBooking: widget.isSubBooking,
                    ),

                    BookingSummeryView(bookingDetails: bookingDetails),

                    BookingDetailsProviderInfo(
                      bookingDetails: bookingDetails,
                    ),

                    BookingDetailsCustomerInfo(
                      bookingDetails: bookingDetails,
                    ),

                    // COMPLETED SERVICE PICTURES
                    bookingDetails.photoEvidenceFullPath != null &&
                        bookingDetails
                            .photoEvidenceFullPath!
                            .isNotEmpty
                        ? Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Dimensions.paddingSizeDefault,
                      ),
                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          const SizedBox(
                            height: Dimensions.paddingSizeDefault,
                          ),
                          Text(
                            'completed_service_picture'.tr,
                            style: robotoMedium.copyWith(
                              fontSize: Dimensions.fontSizeDefault,
                              color: Theme.of(
                                context,
                              ).primaryColor,
                            ),
                          ),
                          const SizedBox(
                            height: Dimensions.paddingSizeSmall,
                          ),
                          Container(
                            height: 90,
                            decoration: BoxDecoration(
                              color: Theme.of(context).primaryColor
                                  .withValues(alpha: 0.05),
                              borderRadius: BorderRadius.circular(
                                Dimensions.radiusDefault,
                              ),
                            ),
                            padding: const EdgeInsets.all(
                              Dimensions.paddingSizeSmall,
                            ),
                            child: ListView.builder(
                              controller: bookingDetailsController
                                  .completedServiceImagesScrollController,
                              scrollDirection: Axis.horizontal,
                              physics:
                              const BouncingScrollPhysics(),
                              itemCount: bookingDetails
                                  .photoEvidenceFullPath
                                  ?.length,
                              itemBuilder: (context, index) {
                                return Hero(
                                  tag:
                                  bookingDetails
                                      .photoEvidenceFullPath?[index] ??
                                      "",
                                  child: Padding(
                                    padding:
                                    const EdgeInsets.symmetric(
                                      horizontal: Dimensions
                                          .paddingSizeExtraSmall,
                                    ),
                                    child: ClipRRect(
                                      borderRadius:
                                      BorderRadius.circular(
                                        Dimensions
                                            .radiusDefault,
                                      ),
                                      child: GestureDetector(
                                        onTap: () {
                                          Get.to(
                                            ImageDetailScreen(
                                              imageList:
                                              bookingDetails
                                                  .photoEvidenceFullPath ??
                                                  [],
                                              index: index,
                                              appbarTitle:
                                              'completed_service_picture'
                                                  .tr,
                                            ),
                                          );
                                        },
                                        child: CustomImage(
                                          image:
                                          bookingDetails
                                              .photoEvidenceFullPath?[index] ??
                                              "",
                                          height: 70,
                                          width: 120,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    )
                        : const SizedBox(),

                    // PHOTO EVIDENCE UPLOAD
                    Get.find<SplashController>()
                        .configModel
                        ?.content
                        ?.bookingImageVerification ==
                        1 &&
                        showDeliveryConfirmImage &&
                        bookingDetails.bookingStatus != 'completed'
                        ? Padding(
                      padding: const EdgeInsets.all(
                        Dimensions.paddingSizeDefault,
                      ),
                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          Text(
                            'completed_service_picture'.tr,
                            style: robotoMedium.copyWith(
                              fontSize: Dimensions.fontSizeDefault,
                              color: Theme.of(
                                context,
                              ).primaryColor,
                            ),
                          ),
                          const SizedBox(
                            height: Dimensions.paddingSizeSmall,
                          ),
                          Container(
                            height: 90,
                            decoration: BoxDecoration(
                              color: Theme.of(context).primaryColor
                                  .withValues(alpha: 0.05),
                              borderRadius: BorderRadius.circular(
                                Dimensions.radiusDefault,
                              ),
                            ),
                            padding: const EdgeInsets.all(
                              Dimensions.paddingSizeSmall,
                            ),
                            child: ListView.builder(
                              scrollDirection: Axis.horizontal,
                              physics:
                              const BouncingScrollPhysics(),
                              itemCount: bookingDetailsController
                                  .pickedPhotoEvidence
                                  .length +
                                  1,
                              itemBuilder: (context, index) {
                                XFile? file = index ==
                                    bookingDetailsController
                                        .pickedPhotoEvidence
                                        .length
                                    ? null
                                    : bookingDetailsController
                                    .pickedPhotoEvidence[index];

                                if (index < 5 &&
                                    index ==
                                        bookingDetailsController
                                            .pickedPhotoEvidence
                                            .length) {
                                  return InkWell(
                                    onTap: () {
                                      Get.bottomSheet(
                                        CameraButtonSheet(
                                          bookingId:
                                          bookingDetails.id ??
                                              "",
                                          isSubBooking:
                                          widget.isSubBooking,
                                        ),
                                      );
                                    },
                                    child: Container(
                                      height: 60,
                                      width: 70,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        borderRadius:
                                        BorderRadius.circular(
                                          Dimensions
                                              .radiusDefault,
                                        ),
                                        color: Theme.of(context)
                                            .primaryColor
                                            .withValues(
                                          alpha: 0.1,
                                        ),
                                      ),
                                      child: Icon(
                                        Icons.camera_alt_sharp,
                                        color: Theme.of(
                                          context,
                                        ).primaryColor,
                                        size: 32,
                                      ),
                                    ),
                                  );
                                }

                                return file != null
                                    ? Container(
                                  margin:
                                  const EdgeInsets.only(
                                    right: Dimensions
                                        .paddingSizeSmall,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius:
                                    BorderRadius.circular(
                                      Dimensions
                                          .radiusDefault,
                                    ),
                                  ),
                                  child: Stack(
                                    children: [
                                      ClipRRect(
                                        borderRadius:
                                        BorderRadius.circular(
                                          Dimensions
                                              .radiusDefault,
                                        ),
                                        child:
                                        GetPlatform.isWeb
                                            ? Image.network(
                                          file.path,
                                          width: 120,
                                          height: 70,
                                          fit: BoxFit
                                              .cover,
                                        )
                                            : Image.file(
                                          File(
                                            file.path,
                                          ),
                                          width: 120,
                                          height: 70,
                                          fit: BoxFit
                                              .cover,
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                                    : const SizedBox();
                              },
                            ),
                          ),
                        ],
                      ),
                    )
                        : const SizedBox(),

                    const SizedBox(
                      height: Dimensions.paddingSizeExtraLarge,
                    ),
                  ],
                ),
              ),
            ),

            // BOTTOM ACTION BUTTONS
            (bookingDetails.bookingStatus == "accepted" ||
                bookingDetails.bookingStatus == "ongoing") &&
                bookingDetails.servicemanId != null
                ? SafeArea(
              child: Container(
                padding: const EdgeInsets.only(
                  top: Dimensions.paddingSizeSmall,
                  bottom: Dimensions.paddingSizeSmall,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(18),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 12,
                      offset: const Offset(0, -3),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (bookingDetails.bookingStatus ==
                        "accepted") ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Dimensions.paddingSizeDefault,
                          vertical:
                          Dimensions.paddingSizeExtraSmall,
                        ),
                        child: CustomButton(
                          btnTxt: "track_and_navigate".tr,
                          color: Colors.blue,
                          height: 50,
                          radius: 12,
                          onPressed: () {
                            Get.toNamed(
                              RouteHelper.getBookingTrackingRoute(
                                bookingId: bookingDetails.id ?? "",
                                isSubBooking: widget.isSubBooking,
                              ),
                            );
                          },
                        ),
                      ),

                      // ONGOING BUTTON (FIXED: starts job without OTP)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Dimensions.paddingSizeDefault,
                          vertical:
                          Dimensions.paddingSizeExtraSmall,
                        ),
                        child: CustomButton(
                          btnTxt: "Ongoing",
                          color: const Color(0xFF1565C0),
                          height: 50,
                          radius: 12,
                          isLoading:
                          bookingDetailsController.isUpdatingStatus('ongoing'),
                          onPressed: () {
                            bookingDetailsController
                                .setSelectedValue('ongoing');
                            bookingDetailsController.setOtp('');
                            bookingDetailsController
                                .changeBookingStatus(
                              bookingId:
                              bookingDetails.id.toString(),
                              bookingStatus: 'ongoing',
                              isSubBooking: widget.isSubBooking,
                            );
                          },
                        ),
                      ),

                      if (bookingDetailsController.statusTypeList
                          .contains("canceled"))
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal:
                            Dimensions.paddingSizeDefault,
                            vertical:
                            Dimensions.paddingSizeExtraSmall,
                          ),
                          child: CustomButton(
                            btnTxt: "Cancel Job",
                            color: Colors.red,
                            height: 50,
                            radius: 12,
                            isLoading:
                            bookingDetailsController.isUpdatingStatus('canceled'),
                            onPressed: () {
                              Get.dialog(
                                ConfirmationDialog(
                                  icon: Images.warning,
                                  title:
                                  'are_you_sure_to_cancel_this_booking'
                                      .tr,
                                  description:
                                  'once_you_cancel_the_request'
                                      .tr,
                                  yesButtonColor: Theme.of(
                                    context,
                                  ).colorScheme.error,
                                  onYesPressed: () {
                                    Get.back();
                                    bookingDetailsController
                                        .setSelectedValue(
                                      'canceled',
                                    );
                                    bookingDetailsController
                                        .changeBookingStatus(
                                      bookingId: bookingDetails
                                          .id
                                          .toString(),
                                      bookingStatus: 'canceled',
                                      isSubBooking:
                                      widget.isSubBooking,
                                    );
                                  },
                                ),
                              );
                            },
                          ),
                        ),
                    ] else if (bookingDetails.bookingStatus ==
                        "ongoing") ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Dimensions.paddingSizeDefault,
                          vertical:
                          Dimensions.paddingSizeExtraSmall,
                        ),
                        child: CustomButton(
                          btnTxt: "Complete Job",
                          color: Colors.blue,
                          height: 50,
                          radius: 12,
                          isLoading:
                          bookingDetailsController.isUpdatingStatus('completed'),
                          onPressed: () {
                            bookingDetailsController
                                .setSelectedValue('completed');

                            final configModel =
                                Get.find<SplashController>()
                                    .configModel;

                            final isImageVerificationEnabled =
                                configModel
                                    ?.content
                                    ?.bookingImageVerification ==
                                    1;

                            if (isImageVerificationEnabled) {
                              if (bookingDetailsController
                                  .pickedPhotoEvidence
                                  .isEmpty) {
                                showCustomBottomSheet(
                                  child: CameraButtonSheet(
                                    bookingId:
                                    bookingDetails.id ?? "",
                                    isSubBooking:
                                    widget.isSubBooking,
                                  ),
                                );
                              } else {
                                bookingDetailsController
                                    .changePhotoEvidenceStatus(
                                  status: true,
                                );

                                bookingDetailsController
                                    .changeBookingStatus(
                                  bookingId: bookingDetails.id
                                      .toString(),
                                  bookingStatus: 'completed',
                                  isSubBooking:
                                  widget.isSubBooking,
                                );
                              }
                            } else {
                              Get.bottomSheet(
                                PaymentReceiveDialog(
                                  bookingDetails.id!,
                                  bookingDetails.totalBookingAmount
                                      .toString(),
                                  isSubBooking: widget.isSubBooking,
                                ),
                              );
                            }
                          },
                        ),
                      ),

                      if (bookingDetailsController.statusTypeList
                          .contains("canceled"))
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal:
                            Dimensions.paddingSizeDefault,
                            vertical:
                            Dimensions.paddingSizeExtraSmall,
                          ),
                          child: CustomButton(
                            btnTxt: "Cancel Job",
                            color: Colors.red,
                            height: 50,
                            radius: 12,
                            isLoading:
                            bookingDetailsController.isUpdatingStatus('canceled'),
                            onPressed: () {
                              Get.dialog(
                                ConfirmationDialog(
                                  icon: Images.warning,
                                  title:
                                  'are_you_sure_to_cancel_this_booking'
                                      .tr,
                                  description:
                                  'once_you_cancel_the_request'
                                      .tr,
                                  yesButtonColor: Theme.of(
                                    context,
                                  ).colorScheme.error,
                                  onYesPressed: () {
                                    Get.back();
                                    bookingDetailsController
                                        .setSelectedValue(
                                      'canceled',
                                    );
                                    bookingDetailsController
                                        .changeBookingStatus(
                                      bookingId: bookingDetails
                                          .id
                                          .toString(),
                                      bookingStatus: 'canceled',
                                      isSubBooking:
                                      widget.isSubBooking,
                                    );
                                  },
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                    const SizedBox(
                      height: Dimensions.paddingSizeSmall,
                    ),
                  ],
                ),
              ),
            )
                : const SizedBox(),
          ],
        );
      },
    );
  }

  Future<void> _launchUrl(Uri url) async {
    if (!await launchUrl(url)) {
      throw 'Could not launch $url';
    }
  }
}

class MapUtils {
  MapUtils._();

  static Future<void> openMap(
      double destinationLatitude,
      double destinationLongitude,
      double userLatitude,
      double userLongitude,
      ) async {
    String googleUrl =
        'https://www.google.com/maps/dir/?api=1&origin=$userLatitude,$userLongitude'
        '&destination=$destinationLatitude,$destinationLongitude&mode=d';

    if (await canLaunchUrl(Uri.parse(googleUrl))) {
      await launchUrl(
        Uri.parse(googleUrl),
        mode: LaunchMode.externalApplication,
      );
    } else {
      throw 'Could not open the map.';
    }
  }
}

class BookingEmptyScreen extends StatelessWidget {
  final String? bookingId;

  const BookingEmptyScreen({super.key, required this.bookingId});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset(
            Images.noResults,
            height: Get.height * 0.1,
            color: Theme.of(context).primaryColor,
          ),
          const SizedBox(height: Dimensions.paddingSizeLarge),
          Text("information_not_found".tr, style: robotoRegular),
          const SizedBox(height: Dimensions.paddingSizeLarge),
          CustomButton(
            height: 35,
            width: 120,
            radius: Dimensions.radiusExtraLarge,
            btnTxt: "go_back".tr,
            onPressed: () {
              Get.back();
            },
          ),
        ],
      ),
    );
  }
}