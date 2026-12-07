import 'dart:io';
import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:demandium_serviceman/utils/core_export.dart';
import 'package:demandium_serviceman/feature/booking_details/controller/booking_details_controller.dart';
import 'package:demandium_serviceman/feature/profile/controller/user_controller.dart';
import 'package:url_launcher/url_launcher.dart';

class BookingTrackingScreen extends StatefulWidget {
  final String bookingId;
  final bool isSubBooking;

  const BookingTrackingScreen({
    super.key,
    required this.bookingId,
    required this.isSubBooking,
  });

  @override
  State<BookingTrackingScreen> createState() => _BookingTrackingScreenState();
}

class _BookingTrackingScreenState extends State<BookingTrackingScreen> {
  GoogleMapController? _mapController;
  LatLng? _servicemanLocation;
  LatLng? _customerLocation;
  bool _isLocating = true;
  XFile? _selfieFile;
  final ImagePicker _picker = ImagePicker();
  List<LatLng> _polylineCoordinates = [];
  bool _isLoadingRoute = true;
  String _duration = "";
  String _distance = "";
  StreamSubscription<Position>? _positionSubscription;
  BitmapDescriptor? _servicemanIcon;

  @override
  void initState() {
    super.initState();
    _loadCustomMarker();
    _fetchLocations();
    _startLiveLocationStream();
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _loadCustomMarker() async {
    try {
      final ByteData data = await rootBundle.load('assets/images/serviceman_marker.png');
      final ui.Codec codec = await ui.instantiateImageCodec(
        data.buffer.asUint8List(),
        targetWidth: 120,
      );
      final ui.FrameInfo fi = await codec.getNextFrame();
      final ByteData? epub = await fi.image.toByteData(format: ui.ImageByteFormat.png);
      if (epub != null) {
        _servicemanIcon = BitmapDescriptor.fromBytes(epub.buffer.asUint8List());
        if (mounted) {
          setState(() {});
        }
      }
    } catch (e) {
      debugPrint("Error loading custom marker image: $e");
    }
  }

  void _startLiveLocationStream() {
    _positionSubscription = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
      ),
    ).listen((Position position) {
      if (mounted) {
        setState(() {
          _servicemanLocation = LatLng(position.latitude, position.longitude);
        });
        _fetchRoute();
        _updateFirebaseLocation(position);
      }
    });
  }

  Future<void> _updateFirebaseLocation(Position position) async {
    try {
      final userController = Get.find<UserController>();
      final servicemanId = userController.contents?.id;
      if (servicemanId != null && servicemanId.isNotEmpty) {
        final db = FirebaseDatabase.instanceFor(
          app: Firebase.app(),
          databaseURL: AppConstants.firebaseDatabaseUrl,
        );
        await db.ref().child('serviceman_locations').child(servicemanId).set({
          "latitude": position.latitude,
          "longitude": position.longitude,
          "heading": position.heading,
          "updatedAt": ServerValue.timestamp,
        });
      }
    } catch (e) {
      debugPrint("Error updating firebase location: $e");
    }
  }

  Future<void> _fetchLocations() async {
    try {
      final controller = Get.find<BookingDetailsController>();
      if (controller.bookingDetails == null) {
        await controller.getBookingDetails(
          bookingID: widget.bookingId,
          isSubBooking: widget.isSubBooking,
        );
      }

      final booking = controller.bookingDetails?.bookingContent?.bookingDetailsContent;
      if (booking != null) {
        final addr = booking.serviceAddress;
        if (addr != null && addr.lat != null && addr.lon != null) {
          double? lat = double.tryParse(addr.lat!);
          double? lon = double.tryParse(addr.lon!);
          if (lat != null && lon != null) {
            _customerLocation = LatLng(lat, lon);
          }
        }
      }

      // Default customer location if not set
      _customerLocation ??= const LatLng(28.5623, 77.2801); // Okhla, New Delhi

      // Get serviceman current position
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.whileInUse || permission == LocationPermission.always) {
        Position position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
        _servicemanLocation = LatLng(position.latitude, position.longitude);
      } else {
        _servicemanLocation = LatLng(_customerLocation!.latitude - 0.005, _customerLocation!.longitude - 0.005);
      }
    } catch (e) {
      debugPrint("Location error: $e");
      _customerLocation ??= const LatLng(28.5623, 77.2801);
      _servicemanLocation = LatLng(_customerLocation!.latitude - 0.005, _customerLocation!.longitude - 0.005);
    } finally {
      if (mounted) {
        setState(() {
          _isLocating = false;
        });
        _fetchRoute();
      }
    }
  }

  Future<void> _fetchRoute() async {
    if (_servicemanLocation == null || _customerLocation == null) {
      setState(() {
        _isLoadingRoute = false;
      });
      return;
    }

    try {
      final url = "${AppConstants.baseUrl}/api/v1/directions-api"
          "?origin_lat=${_servicemanLocation!.latitude}&origin_lng=${_servicemanLocation!.longitude}"
          "&destination_lat=${_customerLocation!.latitude}&destination_lng=${_customerLocation!.longitude}";

      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'OK' && data['routes'] != null && (data['routes'] as List).isNotEmpty) {
          final route = data['routes'][0];
          final polylinePoints = route['overview_polyline']['points'];
          final legs = route['legs'][0];

          setState(() {
            _polylineCoordinates = _decodePoly(polylinePoints);
            _duration = legs['duration']['text'];
            _distance = legs['distance']['text'];
            _isLoadingRoute = false;
          });
          return;
        }
      }
    } catch (e) {
      debugPrint("Error fetching Directions: $e");
    }

    // Fallback to straight line route connecting customer & serviceman
    setState(() {
      _polylineCoordinates = [_servicemanLocation!, _customerLocation!];
      _duration = "N/A";
      _distance = "N/A";
      _isLoadingRoute = false;
    });
  }

  List<LatLng> _decodePoly(String poly) {
    List<LatLng> points = [];
    int index = 0, len = poly.length;
    int lat = 0, lng = 0;

    while (index < len) {
      int b, shift = 0, result = 0;
      do {
        b = poly.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlat = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lat += dlat;

      shift = 0;
      result = 0;
      do {
        b = poly.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlng = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lng += dlng;

      points.add(LatLng(lat / 1E5, lng / 1E5));
    }
    return points;
  }

  void _openDirections(String address) async {
    if (_customerLocation == null || _servicemanLocation == null) return;
    String googleUrl = 'https://www.google.com/maps/dir/?api=1&origin=${_servicemanLocation!.latitude},${_servicemanLocation!.longitude}'
        '&destination=${_customerLocation!.latitude},${_customerLocation!.longitude}&mode=d';
    if (await canLaunchUrl(Uri.parse(googleUrl))) {
      await launchUrl(Uri.parse(googleUrl), mode: LaunchMode.externalApplication);
    } else {
      showCustomSnackBar("could_not_open_map".tr);
    }
  }

  void _verifyOtpSheet(BuildContext context) {
    Get.bottomSheet(
      Container(
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 5,
              width: 50,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(5),
                color: Theme.of(context).disabledColor.withValues(alpha: 0.3),
              ),
            ),
            const SizedBox(height: Dimensions.paddingSizeLarge),
            Text(
              'otp_verification'.tr,
              style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge),
            ),
            const SizedBox(height: Dimensions.paddingSizeSmall),
            Text(
              'enter_otp_number'.tr,
              style: robotoRegular.copyWith(color: Theme.of(context).disabledColor),
            ),
            const SizedBox(height: Dimensions.paddingSizeLarge),
            SizedBox(
              width: 260,
              child: PinCodeTextField(
                length: 6,
                appContext: context,
                keyboardType: TextInputType.number,
                animationType: AnimationType.fade,
                pinTheme: PinTheme(
                  shape: PinCodeFieldShape.underline,
                  fieldHeight: 40,
                  fieldWidth: 35,
                  activeColor: Theme.of(context).primaryColor,
                  selectedColor: Theme.of(context).primaryColor,
                  inactiveColor: Theme.of(context).disabledColor.withValues(alpha: 0.5),
                ),
                onChanged: (value) {
                  Get.find<BookingDetailsController>().setOtp(value);
                },
              ),
            ),
            const SizedBox(height: Dimensions.paddingSizeLarge),
            CustomButton(
              btnTxt: 'submit'.tr,
              onPressed: () {
                final controller = Get.find<BookingDetailsController>();
                if (controller.otp.length == 6) {
                  Get.back();
                  controller.setSelectedValue('ongoing');
                  if (_selfieFile != null) {
                    controller.setPhotoEvidence([_selfieFile!]);
                  }
                  controller.changeBookingStatus(
                    bookingId: widget.bookingId,
                    bookingStatus: 'ongoing',
                    isSubBooking: widget.isSubBooking,
                    isBack: true,
                  );
                } else {
                  showCustomSnackBar("please_enter_6_digit_otp".tr);
                }
              },
            ),
            const SizedBox(height: Dimensions.paddingSizeDefault),
          ],
        ),
      ),
      isScrollControlled: true,
    );
  }

  Future<void> _takeSelfie() async {
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        imageQuality: 50,
      );
      if (file != null) {
        setState(() {
          _selfieFile = file;
        });
      }
    } catch (e) {
      debugPrint("Selfie error: $e");
    }
  }

  void _abandonBooking() {
    showCustomSnackBar("Abandon booking request submitted.", type: ToasterMessageType.info);
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<BookingDetailsController>(
      builder: (controller) {
        final bookingDetails = controller.bookingDetails?.bookingContent?.bookingDetailsContent;
        if (bookingDetails == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        String readableId = bookingDetails.readableId.toString();
        String serviceName = bookingDetails.details?.firstOrNull?.serviceName ?? "Washing Machine Service";
        String customerName = bookingDetails.customer != null
            ? "${bookingDetails.customer!.firstName} ${bookingDetails.customer!.lastName}"
            : "Abuzar";
        String phone = bookingDetails.customer?.phone ?? "+91 9999999999";
        String address = bookingDetails.serviceAddress?.address ?? "T-325/ 5, Batla House, Jamia Nagar, New Delhi";
        double totalAmount = bookingDetails.totalBookingAmount ?? 399.00;
        String bookingStatus = bookingDetails.bookingStatus ?? "accepted";

        bool isOngoing = bookingStatus == "ongoing";

        Set<Marker> markers = {};
        if (_customerLocation != null) {
          markers.add(
            Marker(
              markerId: const MarkerId('customer'),
              position: _customerLocation!,
              icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
              infoWindow: InfoWindow(title: 'customer_location'.tr),
            ),
          );
        }
        if (_servicemanLocation != null) {
          markers.add(
            Marker(
              markerId: const MarkerId('serviceman'),
              position: _servicemanLocation!,
              icon: _servicemanIcon ?? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
              infoWindow: InfoWindow(title: 'your_location'.tr),
            ),
          );
        }

        return Scaffold(
          backgroundColor: const Color(0xFFF5F6FA),
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios, color: Colors.black),
              onPressed: () => Get.back(),
            ),
            title: Text(
              "Booking ID: $readableId",
              style: robotoBold.copyWith(color: Colors.black, fontSize: Dimensions.fontSizeLarge + 2),
            ),
            actions: [
              Container(
                margin: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFE2F9EB),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Center(
                  child: Text(
                    "06-06-2026",
                    style: robotoMedium.copyWith(color: const Color(0xFF27AE60), fontSize: 11),
                  ),
                ),
              ),
              Container(
                margin: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFE5F1FF),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Center(
                  child: Text(
                    "6:00 PM",
                    style: robotoMedium.copyWith(color: const Color(0xFF007AFF), fontSize: 11),
                  ),
                ),
              ),
              const SizedBox(width: 10),
            ],
          ),
          body: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      if (!isOngoing) ...[
                        // Map Section
                        SizedBox(
                          height: Get.height * 0.45,
                          child: Stack(
                            children: [
                              _isLocating
                                  ? const Center(child: CircularProgressIndicator())
                                  : GoogleMap(
                                      initialCameraPosition: CameraPosition(
                                        target: _customerLocation ?? const LatLng(28.5623, 77.2801),
                                        zoom: 14,
                                      ),
                                      markers: markers,
                                      onMapCreated: (mapController) {
                                        _mapController = mapController;
                                        if (_customerLocation != null && _servicemanLocation != null) {
                                          double minLat = _servicemanLocation!.latitude < _customerLocation!.latitude ? _servicemanLocation!.latitude : _customerLocation!.latitude;
                                          double maxLat = _servicemanLocation!.latitude > _customerLocation!.latitude ? _servicemanLocation!.latitude : _customerLocation!.latitude;
                                          double minLng = _servicemanLocation!.longitude < _customerLocation!.longitude ? _servicemanLocation!.longitude : _customerLocation!.longitude;
                                          double maxLng = _servicemanLocation!.longitude > _customerLocation!.longitude ? _servicemanLocation!.longitude : _customerLocation!.longitude;
                                          LatLngBounds bounds = LatLngBounds(southwest: LatLng(minLat, minLng), northeast: LatLng(maxLat, maxLng));
                                          Future.delayed(const Duration(milliseconds: 300), () {
                                            _mapController?.animateCamera(CameraUpdate.newLatLngBounds(bounds, 50.0));
                                          });
                                        }
                                      },
                                      zoomControlsEnabled: false,
                                      myLocationButtonEnabled: false,
                                      polylines: {
                                        if (_polylineCoordinates.isNotEmpty)
                                          Polyline(
                                            polylineId: const PolylineId('route'),
                                            points: _polylineCoordinates,
                                            color: Theme.of(context).primaryColor,
                                            width: 5,
                                          ),
                                      },
                                    ),
                              // Directions Floating Button
                              Positioned(
                                top: 15,
                                right: 15,
                                child: ElevatedButton.icon(
                                  onPressed: () => _openDirections(address),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF2C56B3),
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                    elevation: 4,
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                  ),
                                  icon: const Icon(Icons.navigation, size: 16),
                                  label: Text("Directions", style: robotoBold.copyWith(fontSize: 13)),
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Live Tracking Info
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8F6ED),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFF27AE60).withValues(alpha: 0.2)),
                          ),
                          child: Row(
                            children: [
                              TweenAnimationBuilder<double>(
                                tween: Tween(begin: 0.2, end: 1.0),
                                duration: const Duration(seconds: 1),
                                builder: (context, value, child) {
                                  return Opacity(
                                    opacity: value,
                                    child: child,
                                  );
                                },
                                onEnd: () {},
                                child: Container(
                                  width: 10,
                                  height: 10,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF27AE60),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  "Sharing live location with customer",
                                  style: robotoMedium.copyWith(color: const Color(0xFF27AE60), fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Reached Customer card
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE5F1FF),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFF007AFF).withValues(alpha: 0.15)),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: const BoxDecoration(
                                  color: Color(0xFF007AFF),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.check, color: Colors.white, size: 16),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "REACHED AT LOCATION",
                                      style: robotoBold.copyWith(color: const Color(0xFF0056B3), fontSize: 14),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      "You have reached the customer location, please verify OTP",
                                      style: robotoRegular.copyWith(color: const Color(0xFF0056B3), fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      // Estimated Earnings Card (Always visible)
                      Container(
                        margin: const EdgeInsets.all(16),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 10,
                              offset: const Offset(0, 2),
                            )
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Estimated Earnings",
                              style: robotoBold.copyWith(fontSize: 15, color: Colors.black87),
                            ),
                            const Divider(height: 24),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  "BOOKING REVENUE:",
                                  style: robotoRegular.copyWith(color: Colors.grey, fontSize: 13),
                                ),
                                Text(
                                  PriceConverter.convertPrice(totalAmount * 0.8),
                                  style: robotoMedium.copyWith(color: Colors.black87),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  "Est. Earning Amount:",
                                  style: robotoBold.copyWith(color: Colors.black87, fontSize: 13),
                                ),
                                Text(
                                  PriceConverter.convertPrice(totalAmount * 0.8),
                                  style: robotoBold.copyWith(color: Colors.black87, fontSize: 15),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      // Customer Details Card (Always visible)
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 10,
                              offset: const Offset(0, 2),
                            )
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Customer Details",
                              style: robotoBold.copyWith(fontSize: 15, color: Colors.black87),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 20,
                                  backgroundColor: Colors.grey.shade200,
                                  child: const Icon(Icons.person, color: Colors.grey),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    customerName,
                                    style: robotoBold.copyWith(fontSize: 15),
                                  ),
                                ),
                                IconButton(
                                  onPressed: () async {
                                    final Uri launchUri = Uri(scheme: 'tel', path: phone);
                                    if (await canLaunchUrl(launchUri)) {
                                      await launchUrl(launchUri);
                                    }
                                  },
                                  icon: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: const BoxDecoration(
                                      color: Color(0xFF27AE60),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.phone, color: Colors.white, size: 20),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),



                      // Booking info details card (Always visible)
                      Container(
                        margin: const EdgeInsets.all(16),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 10,
                              offset: const Offset(0, 2),
                            )
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Booking Info",
                              style: robotoBold.copyWith(fontSize: 14, color: Colors.grey.shade600),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: Container(
                                    width: 48,
                                    height: 48,
                                    color: Colors.grey.shade200,
                                    child: Icon(Icons.handyman, color: Theme.of(context).primaryColor),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        serviceName,
                                        style: robotoBold.copyWith(fontSize: 14),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFFFF7E6),
                                              borderRadius: BorderRadius.circular(10),
                                            ),
                                            child: Text(
                                              bookingStatus.tr,
                                              style: robotoMedium.copyWith(color: const Color(0xFFD48806), fontSize: 10),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Floating / Fixed Footer and Need Help section
              Container(
                color: Colors.white,
                padding: const EdgeInsets.only(bottom: 12, left: 16, right: 16, top: 8),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const SizedBox(),
                        // Need Help Floating Button
                        GestureDetector(
                          onTap: () {
                            showCustomSnackBar("Support request sent.", type: ToasterMessageType.success);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.red,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.red.withValues(alpha: 0.3),
                                  blurRadius: 6,
                                  offset: const Offset(0, 3),
                                )
                              ],
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.help_outline, color: Colors.white, size: 16),
                                const SizedBox(width: 6),
                                Text(
                                  "Need Help?",
                                  style: robotoBold.copyWith(color: Colors.white, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (!isOngoing) ...[
                      // Start Job primary button
                      CustomButton(
                        btnTxt: "Start Job",
                        onPressed: () {
                          controller.sendBookingOTPNotification(widget.bookingId, shouldUpdate: false);
                          _verifyOtpSheet(context);
                        },
                      ),
                      const SizedBox(height: 8),
                    ] else ...[
                      CustomButton(
                        btnTxt: "Go to Booking Details",
                        onPressed: () => Get.back(),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (!isOngoing)
                      Center(
                        child: Text(
                          "Please ask customer for OTP to begin service",
                          style: robotoRegular.copyWith(color: const Color(0xFFC0392B), fontSize: 12),
                          textAlign: TextAlign.center,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
