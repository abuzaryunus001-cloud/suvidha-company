import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:demandium_serviceman/api/api_client.dart';
import 'package:demandium_serviceman/utils/app_constants.dart';
import 'package:demandium_serviceman/feature/profile/controller/user_controller.dart';

class LocationTrackerHelper {
  static Timer? _timer;

  static FirebaseDatabase get _database {
    return FirebaseDatabase.instanceFor(
      app: Firebase.app(),
      databaseURL: AppConstants.firebaseDatabaseUrl,
    );
  }

  static Future<void> startLocationUpdates() async {
    if (_timer != null) return;

    bool permissionGranted = await _checkAndRequestPermission();
    if (!permissionGranted) {
      if (kDebugMode) {
        print("Location permissions not granted. Cannot start location tracking.");
      }
      return;
    }

    // Immediately trigger location update on start
    _sendLocationUpdate();

    _timer = Timer.periodic(const Duration(minutes: 1), (timer) async {
      await _sendLocationUpdate();
    });
  }

  static Future<void> _sendLocationUpdate() async {
    try {
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 10),
      );

      final ApiClient apiClient = Get.find<ApiClient>();
      Response response = await apiClient.postData(
        AppConstants.updateLocationUrl,
        {
          "latitude": position.latitude.toString(),
          "longitude": position.longitude.toString(),
        },
      );

      if (kDebugMode) {
        print("Location updated: ${position.latitude}, ${position.longitude}. Response: ${response.statusCode}");
      }

      // Sync with Firebase Realtime Database
      try {
        final userController = Get.find<UserController>();
        final servicemanId = userController.contents?.id;
        if (servicemanId != null && servicemanId.isNotEmpty) {
          final dbRef = _database.ref().child('serviceman_locations').child(servicemanId);
          await dbRef.set({
            "latitude": position.latitude,
            "longitude": position.longitude,
            "heading": position.heading,
            "updatedAt": ServerValue.timestamp,
          });
          if (kDebugMode) {
            print("Firebase location updated for serviceman: $servicemanId");
          }
        }
      } catch (fe) {
        if (kDebugMode) {
          print("Error syncing location to Firebase: $fe");
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print("Error updating location: $e");
      }
    }
  }

  static void stopLocationUpdates() {
    _timer?.cancel();
    _timer = null;
    if (kDebugMode) {
      print("Location tracking stopped.");
    }
  }

  static Future<bool> _checkAndRequestPermission() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return false;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return false;
    }

    return true;
  }
}
