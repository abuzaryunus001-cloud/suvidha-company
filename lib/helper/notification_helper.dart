import 'dart:convert';
import 'dart:async';
import 'package:demandium_serviceman/common/widgets/demo_reset_dialog_widget.dart';
import 'package:demandium_serviceman/utils/core_export.dart';
import 'package:demandium_serviceman/feature/leads/controller/lead_controller.dart';
import 'dart:typed_data';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'dart:isolate';
import 'dart:ui';
import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';


class NotificationHelper {
  static const String _leadAlertKey = 'lead_alert_enabled';

  /// Shown for every new eligible lead (local + FCM).
  static const String newLeadTitle = 'New Service Lead Available!';

  /// Dedicated channel for background/terminated lead pushes (immutable after
  /// create — bump id when sound/importance must change).
  static const String leadSoundChannelId = 'booking_channel_sound_v2';
  static const String leadSilentChannelId = 'booking_channel_silent_v3';
  static const String leadSoundResource = 'lead_alert';
  static const Duration leadRingDuration = Duration(seconds: 5);

  /// After a cold start, the first API poll would otherwise re-alert leads that
  /// already produced a system-tray FCM notification while the app was killed.
  static DateTime? _processStartedAt;
  static const Duration _coldStartAbsorbWindow = Duration(seconds: 12);

  static void markProcessStarted() {
    _processStartedAt ??= DateTime.now();
  }

  static bool get _inColdStartAbsorbWindow {
    final DateTime? started = _processStartedAt;
    if (started == null) return false;
    return DateTime.now().difference(started) < _coldStartAbsorbWindow;
  }

  static Future<bool> isLeadAlertEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_leadAlertKey) ?? true;
  }

  static Future<void> setLeadAlertEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_leadAlertKey, enabled);
    if (!enabled) {
      stopRinging();
    }
  }

  // ---- Lead alert de-duplication (shared by FCM foreground/background and API paths) ----
  static const String _alertedLeadsKey = 'alerted_lead_ids';
  static const String _alertedPrimedKey = 'alerted_lead_ids_primed';

  /// Returns true only the FIRST time this lead id is seen. Persisted, and
  /// re-read from disk first so the background isolate and UI isolate agree.
  static Future<bool> markLeadAlerted(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final List<String> ids = prefs.getStringList(_alertedLeadsKey) ?? <String>[];
    if (ids.contains(id)) return false;
    ids.add(id);
    if (ids.length > 300) ids.removeRange(0, ids.length - 300);
    await prefs.setStringList(_alertedLeadsKey, ids);
    return true;
  }

  /// Called with every open lead returned by the API. The very first run on a
  /// device only records existing leads (so installing/logging in never rings
  /// for old leads); after that, each unseen id rings + notifies exactly once.
  static Future<void> alertNewLeads(
      List<String> openLeadIds, {
        required String Function(String id) titleFor,
        required String Function(String id) bodyFor,
      }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final bool primed = prefs.getBool(_alertedPrimedKey) ?? false;

    if (!primed) {
      final List<String> ids = prefs.getStringList(_alertedLeadsKey) ?? <String>[];
      for (final String id in openLeadIds) {
        if (!ids.contains(id)) ids.add(id);
      }
      await prefs.setStringList(_alertedLeadsKey, ids);
      await prefs.setBool(_alertedPrimedKey, true);
      return;
    }

    // When the UI is not visible, Android FCM tray + channel sound own the
    // alert. Only record IDs so the next foreground poll does not duplicate.
    final AppLifecycleState? lifecycle =
        WidgetsBinding.instance.lifecycleState;
    final bool appVisible =
        lifecycle == null || lifecycle == AppLifecycleState.resumed;
    if (!appVisible || _inColdStartAbsorbWindow) {
      for (final String id in openLeadIds) {
        await markLeadAlerted(id);
      }
      return;
    }

    bool shouldRing = false;
    for (final String id in openLeadIds) {
      if (!await markLeadAlerted(id)) continue; // already alerted before
      final String title = newLeadTitle;
      final String body = bodyFor(id);
      await showBigTextNotification(
        title: title,
        body: body,
        payload: jsonEncode(<String, dynamic>{
          'title': title,
          'body': body,
          'booking_id': id,
          'type': 'booking_request',
        }),
        fln: FlutterLocalNotificationsPlugin(),
        type: 'booking_request',
      );
      shouldRing = true;
    }
    if (shouldRing && await isLeadAlertEnabled()) {
      startRinging(); // not awaited: automatically stops after leadRingDuration
    }
  }

  /// Opens Home and refreshes leads after a lead notification tap.
  static Future<void> openLeadFromNotification({String? bookingId}) async {
    stopRinging();
    try {
      if (bookingId != null && bookingId.isNotEmpty) {
        await markLeadAlerted(bookingId);
      }
      if (Get.currentRoute != RouteHelper.getInitialRoute()) {
        Get.offAllNamed(RouteHelper.getInitialRoute());
      }
      if (Get.isRegistered<LeadController>()) {
        await Get.find<LeadController>().refreshAll(silent: true);
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('openLeadFromNotification error: $e');
      }
    }
  }

  static final ReceivePort receivePort = ReceivePort();

  static Future<void> initialize(FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin) async {
    var androidInitialize = const AndroidInitializationSettings('notification_icon');
    var iOSInitialize = const DarwinInitializationSettings();
    var initializationsSettings = InitializationSettings(android: androidInitialize, iOS: iOSInitialize);

    IsolateNameServer.removePortNameMapping('main_isolate_port');
    IsolateNameServer.registerPortWithName(receivePort.sendPort, 'main_isolate_port');


    if (GetPlatform.isAndroid) {
      try {
        final AndroidFlutterLocalNotificationsPlugin? androidPlugin =
        flutterLocalNotificationsPlugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        if (androidPlugin != null) {
          await androidPlugin.requestNotificationsPermission();
          const AndroidNotificationChannel bookingChannel = AndroidNotificationChannel(
            'booking_channel',
            'Booking Alert',
            description: 'Notifications for new bookings',
            importance: Importance.max,
            playSound: true,
            sound: RawResourceAndroidNotificationSound('notification'),
          );
          const AndroidNotificationChannel silentBookingChannel = AndroidNotificationChannel(
            leadSilentChannelId,
            'Booking Alert (Silent)',
            description: 'Silent lead notifications when lead alerts are disabled or handled in foreground',
            importance: Importance.max,
            playSound: false,
            enableVibration: false,
          );
          const AndroidNotificationChannel backgroundLeadSoundChannel = AndroidNotificationChannel(
            leadSoundChannelId,
            'New Lead Alert',
            description: '3–5 second sound for new leads in background or when the app is closed',
            importance: Importance.max,
            playSound: true,
            sound: RawResourceAndroidNotificationSound(leadSoundResource),
          );
          const AndroidNotificationChannel generalChannel = AndroidNotificationChannel(
            'demandium',
            'Booking Alert',
            description: 'General notifications',
            importance: Importance.max,
            playSound: true,
            sound: RawResourceAndroidNotificationSound('notification'),
          );
          await androidPlugin.createNotificationChannel(bookingChannel);
          await androidPlugin.createNotificationChannel(silentBookingChannel);
          await androidPlugin.createNotificationChannel(backgroundLeadSoundChannel);
          await androidPlugin.createNotificationChannel(generalChannel);
        }
      } catch (e) {
        if (kDebugMode) {
          print("Error creating notification channels: $e");
        }
      }
    }

    flutterLocalNotificationsPlugin.initialize(initializationsSettings, onDidReceiveNotificationResponse: (NotificationResponse? notificationResponse) async {
      try{
        NotificationHelper.stopRinging();
        if (Get.context != null) {
          try {
            PriceConverter.getCurrency(Get.context!);
          } catch (e) {
            debugPrint("Error fetching currency: $e");
          }
        }
        if(notificationResponse!.payload != null &&  notificationResponse.payload!=''){
          NotificationBody notificationBody = NotificationBody.fromJson(jsonDecode(notificationResponse.payload!));

          if (kDebugMode) {
            print("onMessageOpenApp: Notification Type => ${notificationBody.notificationType} / Title => ${notificationBody.title} / ${notificationBody.body}");
            print("onMessageOpenApp: Notification Body =>  ${notificationBody.toJson().toString()}");
          }

          if(notificationBody.notificationType=="chatting"){
            if(Get.currentRoute.contains(RouteHelper.chatScreen)){
              Get.back();
              Get.back();
            } else if(Get.currentRoute.contains(RouteHelper.chatInbox)){
              Get.back();
            }
            Get.toNamed(RouteHelper.getChatScreenRoute(
              notificationBody.channelId??"",
              notificationBody.userType == "supper-admin" ? "admin" : notificationBody.userName??"",
              notificationBody.userProfileImage??"",
              notificationBody.userPhone??"",
              notificationBody.userType??"",
              fromNotification: "fromNotification",
            ));
          }
          else if(notificationBody.notificationType=='booking_request' && notificationBody.bookingId!=null && notificationBody.bookingId!=''){
            if (notificationResponse.actionId == 'accept_action') {
              await Get.find<DashboardController>().acceptBooking(notificationBody.bookingId!);
              await openLeadFromNotification(bookingId: notificationBody.bookingId);
            } else if (notificationResponse.actionId == 'decline_action') {
              await Get.find<BookingDetailsController>().ignoreBookingRequest(notificationBody.bookingId!);
              await openLeadFromNotification(bookingId: notificationBody.bookingId);
            } else {
              await openLeadFromNotification(bookingId: notificationBody.bookingId);
            }
          }
          else if(notificationBody.notificationType=='booking' && notificationBody.bookingId!=null && notificationBody.bookingId!=''){
            Get.toNamed(RouteHelper.getBookingDetailsRoute(
              bookingId: notificationBody.bookingId!,
              fromPage: 'fromNotification',
              isSubBooking: notificationBody.bookingType == "repeat",
            ));
          } else if(notificationBody.notificationType=='privacy_policy' && notificationBody.title!=null && notificationBody.title!=''){
            Get.toNamed(RouteHelper.getHtmlRoute(HtmlType.privacyPolicy.value));
          }else if(notificationBody.notificationType=='terms_and_conditions' && notificationBody.title!=null && notificationBody.title!=''){
            Get.toNamed(RouteHelper.getHtmlRoute(HtmlType.termsAndCondition.value));
          }else{
            Get.toNamed(RouteHelper.getNotificationRoute());
          }
        }
      }catch (e) {
        if (kDebugMode) {
          print("Error in onDidReceiveNotificationResponse: $e");
        }
      }
      return;
    });

    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      if (kDebugMode) {
        print("onMessage: Notification Type => ${message.data["type"]}/ Title => ${message.data['title']} ${message.notification?.title}/${message.notification?.body}/${message.notification?.titleLocKey}");
      }

      if(message.data['type']=='chatting'){

        if((message.data['channel_id']!="" && message.data['channel_id']!=null)){
          if( Get.currentRoute.contains(RouteHelper.chatScreen)
              && (message.data['channel_id'] == Get.find<ConversationController>().channelId) ){

            Get.find<ConversationController>().getConversation(message.data['channel_id'], 1);

          } else if(  Get.currentRoute.contains(RouteHelper.chatInbox) || Get.currentRoute.contains(RouteHelper.chatScreen) ){

            if (kDebugMode) {print("User Type : ${message.data['user_type']}");}

            NotificationHelper.showNotification(message, flutterLocalNotificationsPlugin, false);

            if(message.data['user_type'] == 'customer'){
              Get.find<ConversationController>().getChannelList(1);
            }else{
              Get.find<ConversationController>().getChannelList(1, type: "provider");
            }

          } else{
            NotificationHelper.showNotification(message,flutterLocalNotificationsPlugin,false);
          }


        } else{
          NotificationHelper.showNotification(message,flutterLocalNotificationsPlugin,false);
        }

      }
      else if(message.data['type']=='general'){
        NotificationHelper.showNotification(message,flutterLocalNotificationsPlugin,false);
        Get.find<NotificationController>().getNotifications(1);
      }
      else if(message.data['type']=='booking'){
        NotificationHelper.showNotification(message,flutterLocalNotificationsPlugin,false);
      }
      else if(message.data['type'] == 'booking_request'){
        NotificationHelper.showNotification(message, flutterLocalNotificationsPlugin, false);
        if (Get.isRegistered<LeadController>()) {
          Get.find<LeadController>().refreshAll(silent: true);
        }
      }
      else if((message.data['type']=='maintenance')){
        Get.find<SplashController>().getConfigData();
      }
      else if(message.data['type'] == 'demo_reset') {
        if(Get.find<SplashController>().configModel?.content?.appEnvironment == "demo"){
          Get.dialog(const DemoResetDialogWidget(), barrierDismissible: false);
        }
      }
      else{
        NotificationHelper.showNotification(message,flutterLocalNotificationsPlugin,false);
      }

    });
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage? message) {
      try{
        NotificationHelper.stopRinging();
        if (Get.context != null) {
          try {
            PriceConverter.getCurrency(Get.context!);
          } catch (e) {
            debugPrint("Error fetching currency: $e");
          }
        }
        if(message!=null && message.data.isNotEmpty) {
          NotificationBody notificationBody = convertNotification(message.data);
          if(notificationBody.notificationType=="chatting" && notificationBody.channelId!=""){

            if(Get.currentRoute.contains(RouteHelper.chatScreen)){
              Get.back();
              Get.back();
            } else if(Get.currentRoute.contains(RouteHelper.chatInbox)){
              Get.back();
            }

            Get.toNamed(RouteHelper.getChatScreenRoute(
              notificationBody.channelId??"",
              notificationBody.userType == "supper-admin" ? "admin" : notificationBody.userName??"",
              notificationBody.userProfileImage??"",
              notificationBody.userPhone??"",
              notificationBody.userType??"",
              fromNotification: "fromNotification",
            ));
          }
          else if(notificationBody.notificationType=='booking_request'){
            if (notificationBody.bookingId != null &&
                notificationBody.bookingId!.isNotEmpty) {
              await markLeadAlerted(notificationBody.bookingId!);
            }
            openLeadFromNotification(bookingId: notificationBody.bookingId);
          }
          else if(notificationBody.notificationType=='booking' && notificationBody.bookingId!=null && notificationBody.bookingId!=''){
            Get.toNamed(RouteHelper.getBookingDetailsRoute(
              bookingId: notificationBody.bookingId!,
              fromPage: 'fromNotification',
              isSubBooking: notificationBody.bookingType == "repeat",
            ));
          }
          else if(notificationBody.notificationType=='privacy_policy' && notificationBody.title!=null && notificationBody.title!=''){
            Get.toNamed(RouteHelper.getHtmlRoute(HtmlType.privacyPolicy.value));
          }
          else if(notificationBody.notificationType=='terms_and_conditions' && notificationBody.title!=null && notificationBody.title!=''){
            Get.toNamed(RouteHelper.getHtmlRoute(HtmlType.termsAndCondition.value));
          }else{
            Get.toNamed(RouteHelper.getNotificationRoute());
          }
        }
      }catch (e) {
        if (kDebugMode) {
          print("Error in onMessageOpenedApp: $e");
        }
      }
    });
  }

  static Future<void> showNotification(RemoteMessage message, FlutterLocalNotificationsPlugin fln, bool isBackground) async {
    if (message.data['type'] == 'booking_request') {
      final String? leadId = message.data['booking_id']?.toString();
      if (leadId != null && leadId.isNotEmpty && !await markLeadAlerted(leadId)) {
        return; // this lead was already alerted (by API refresh or an earlier push)
      }
    }
    if(!GetPlatform.isIOS) {
      String? title;
      String? body;
      String? image;
      final Map<String, dynamic> payloadData = Map<String, dynamic>.from(message.data);
      if (payloadData['type'] == 'booking_request') {
        payloadData['title'] = newLeadTitle;
        final String category = (payloadData['service_name'] ??
                payloadData['category_name'] ??
                payloadData['sub_category_name'] ??
                '')
            .toString()
            .trim();
        if (category.isNotEmpty) {
          payloadData['body'] =
              'New $category lead is available in your area.';
        } else if ((payloadData['body'] ?? '').toString().trim().isEmpty) {
          payloadData['body'] =
              'A new service lead matching your categories is available.';
        }
        payloadData.remove('customer_phone');
        payloadData.remove('customer_address');
        payloadData.remove('phone');
        payloadData.remove('address');
      }
      final String playLoad = jsonEncode(payloadData);

      title = payloadData['type'] == 'booking_request'
          ? newLeadTitle
          : payloadData['title']?.toString().replaceAll('_', ' ').toString().capitalize;
      body = payloadData['body']?.toString();
      image = (payloadData['image'] != null && payloadData['image'].toString().isNotEmpty)
          ? payloadData['image'].toString().startsWith('http') ? payloadData['image'].toString()
          : '${AppConstants.baseUrl}/storage/app/public/notification/${payloadData['image']}' : null;

      if(image != null && image.isNotEmpty) {
        try{
          await showBigPictureNotificationHiddenLargeIcon(
            title!, body!, playLoad, image, fln, payloadData['type']?.toString(),
            isBackground: isBackground,
          );
        }catch(e) {
          await showBigTextNotification(
            title: title!, body: body ?? '', payload: playLoad,
            fln: fln, type: payloadData['type']?.toString(), isBackground: isBackground,
          );
        }
      }else {
        await showBigTextNotification(
          title: title ?? "", body: body ?? '', payload: playLoad,
          fln: fln, type: payloadData['type']?.toString(), isBackground: isBackground,
        );
      }
      // Foreground: ~5s in-app ringtone. Background/terminated: channel sound.
      if (payloadData['type'] == 'booking_request' &&
          !isBackground && await isLeadAlertEnabled()) {
        await startRinging();
      }
    }
  }

  static Future<void> showBigTextNotification({
    required String title,
    required String body,
    required String payload,
    required FlutterLocalNotificationsPlugin fln,
    String? type,
    bool isBackground = false,
  }) async {
    BigTextStyleInformation bigTextStyleInformation = BigTextStyleInformation(
      body, htmlFormatBigText: true,
      contentTitle: title, htmlFormatContentTitle: true,
    );

    NotificationBody? notificationBody;
    try {
      notificationBody = NotificationBody.fromJson(jsonDecode(payload));
    } catch (e) {
      if (kDebugMode) {
        print(e);
      }
    }

    bool isBooking = notificationBody?.notificationType == 'booking' || notificationBody?.notificationType == 'booking_request';
    bool isBookingRequest = notificationBody?.notificationType == 'booking_request';
    final bool leadAlertEnabled = await isLeadAlertEnabled();
    // Foreground uses the app-controlled player; background uses Android's
    // short raw-resource sound channel. OFF always selects the silent channel.
    final bool useBackgroundLeadSound =
        isBookingRequest && isBackground && leadAlertEnabled;
    final String channelId = isBookingRequest
        ? (useBackgroundLeadSound
        ? leadSoundChannelId
        : leadSilentChannelId)
        : (isBooking ? 'booking_channel' : 'demandium');

    AndroidNotificationDetails androidPlatformChannelSpecifics = AndroidNotificationDetails(
      channelId,
      isBookingRequest ? (useBackgroundLeadSound ? 'New Lead Alert' : 'Booking Alert (Silent)') : (isBooking ? "Booking Alert" : AppConstants.appName),
      channelDescription: isBooking ? "Notifications for new bookings" : "General notifications",
      importance: Importance.max,
      styleInformation: bigTextStyleInformation,
      priority: Priority.max,
      playSound: isBookingRequest ? useBackgroundLeadSound : true,
      vibrationPattern: isBooking && !isBookingRequest ? Int64List.fromList([0, 1000, 500, 1000, 500, 1000, 500, 1000, 500, 1000, 500, 1000, 500, 1000, 500, 1000]) : null,
      enableVibration: !isBookingRequest,
      sound: isBookingRequest
          ? (useBackgroundLeadSound ? const RawResourceAndroidNotificationSound(leadSoundResource) : null)
          : const RawResourceAndroidNotificationSound('notification'),
      additionalFlags: isBookingRequest ? Int32List.fromList([4]) : null,
      fullScreenIntent: isBookingRequest,
      actions: isBookingRequest ? <AndroidNotificationAction>[
        const AndroidNotificationAction(
          'accept_action',
          'Accept',
          showsUserInterface: true,
        ),
        const AndroidNotificationAction(
          'decline_action',
          'Reject',
          showsUserInterface: true,
        ),
      ] : null,
    );
    final int notificationId = _stableNotificationId(notificationBody?.bookingId, payload);
    NotificationDetails platformChannelSpecifics = NotificationDetails(android: androidPlatformChannelSpecifics);
    await fln.show(notificationId, title, body, platformChannelSpecifics, payload: payload);
  }

  static int _stableNotificationId(String? bookingId, String payload) {
    final String seed = (bookingId != null && bookingId.isNotEmpty)
        ? bookingId
        : payload;
    return seed.hashCode & 0x7fffffff;
  }

  static Future<void> showBigPictureNotificationHiddenLargeIcon(
      String title, String body, String playLoad, String image,
      FlutterLocalNotificationsPlugin fln, String? type, {
        bool isBackground = false,
      }) async {
    final String largeIconPath = await _downloadAndSaveFile(image, 'largeIcon');
    final String bigPicturePath = await _downloadAndSaveFile(image, 'bigPicture');
    final BigPictureStyleInformation bigPictureStyleInformation = BigPictureStyleInformation(
      FilePathAndroidBitmap(bigPicturePath), hideExpandedLargeIcon: true,
      contentTitle: title, htmlFormatContentTitle: true,
      summaryText: body, htmlFormatSummaryText: true,
    );

    NotificationBody? notificationBody;
    try {
      notificationBody = NotificationBody.fromJson(jsonDecode(playLoad));
    } catch (e) {
      if (kDebugMode) {
        print(e);
      }
    }

    bool isBooking = notificationBody?.notificationType == 'booking' || notificationBody?.notificationType == 'booking_request';
    bool isBookingRequest = notificationBody?.notificationType == 'booking_request';
    final bool leadAlertEnabled = await isLeadAlertEnabled();
    final bool useBackgroundLeadSound =
        isBookingRequest && isBackground && leadAlertEnabled;
    final String channelId = isBookingRequest
        ? (useBackgroundLeadSound
        ? leadSoundChannelId
        : leadSilentChannelId)
        : (isBooking ? 'booking_channel' : 'demandium');

    final AndroidNotificationDetails androidPlatformChannelSpecifics = AndroidNotificationDetails(
      channelId,
      isBookingRequest ? (useBackgroundLeadSound ? 'New Lead Alert' : 'Booking Alert (Silent)') : (isBooking ? "Booking Alert" : AppConstants.appName),
      channelDescription: isBooking ? "Notifications for new bookings" : "General notifications",
      largeIcon: FilePathAndroidBitmap(largeIconPath),
      priority: Priority.max,
      playSound: isBookingRequest ? useBackgroundLeadSound : true,
      vibrationPattern: isBooking && !isBookingRequest ? Int64List.fromList([0, 1000, 500, 1000, 500, 1000, 500, 1000, 500, 1000, 500, 1000, 500, 1000, 500, 1000]) : null,
      enableVibration: !isBookingRequest,
      styleInformation: bigPictureStyleInformation,
      importance: Importance.max,
      sound: isBookingRequest
          ? (useBackgroundLeadSound ? const RawResourceAndroidNotificationSound(leadSoundResource) : null)
          : const RawResourceAndroidNotificationSound('notification'),
      additionalFlags: isBookingRequest ? Int32List.fromList([4]) : null,
      fullScreenIntent: isBookingRequest,
      actions: isBookingRequest ? <AndroidNotificationAction>[
        const AndroidNotificationAction(
          'accept_action',
          'Accept',
          showsUserInterface: true,
        ),
        const AndroidNotificationAction(
          'decline_action',
          'Reject',
          showsUserInterface: true,
        ),
      ] : null,
    );
    final int notificationId = _stableNotificationId(notificationBody?.bookingId, playLoad);
    final NotificationDetails platformChannelSpecifics = NotificationDetails(android: androidPlatformChannelSpecifics);
    await fln.show(notificationId, title, body, platformChannelSpecifics, payload: playLoad);
  }

  static Future<String> _downloadAndSaveFile(String url, String fileName) async {
    final Directory directory = await getApplicationDocumentsDirectory();
    final String filePath = '${directory.path}/$fileName';
    final http.Response response = await http.get(Uri.parse(url));
    final File file = File(filePath);
    await file.writeAsBytes(response.bodyBytes);
    return filePath;
  }

  static NotificationBody convertNotification(Map<String, dynamic> data){
    return NotificationBody.fromJson(data);
  }

  static AudioPlayer? _audioPlayer;
  static ReceivePort? _bgReceivePort;
  static bool _isRinging = false;

  /// Plays the lead alert for a maximum of 5 seconds.
  /// Android notification sound is disabled for booking_request notifications,
  /// so this is the only sound that plays for a new lead.
  static Future<void> startRinging() async {
    if (_isRinging) return;
    _isRinging = true;

    _bgReceivePort = ReceivePort();
    IsolateNameServer.removePortNameMapping('bg_isolate_port');
    IsolateNameServer.registerPortWithName(
      _bgReceivePort!.sendPort,
      'bg_isolate_port',
    );

    final Completer<void> stopCompleter = Completer<void>();
    _bgReceivePort!.listen((message) {
      if (message == 'stop_ringing' && !stopCompleter.isCompleted) {
        stopCompleter.complete();
      }
    });

    try {
      _audioPlayer = AudioPlayer();
      await _audioPlayer!.setReleaseMode(ReleaseMode.loop);
      await _audioPlayer!.play(AssetSource('lead_alert.wav'));

      // Stop automatically after 5 seconds, or earlier if stopRinging is called.
      await Future.any<void>([
        Future.delayed(leadRingDuration),
        stopCompleter.future,
      ]);
    } catch (e) {
      if (kDebugMode) {
        print("Error playing lead ringtone: $e");
      }
    } finally {
      try {
        await _audioPlayer?.stop();
        await _audioPlayer?.dispose();
      } catch (e) {
        if (kDebugMode) {
          print("Error stopping lead ringtone: $e");
        }
      }

      _audioPlayer = null;
      IsolateNameServer.removePortNameMapping('bg_isolate_port');
      _bgReceivePort?.close();
      _bgReceivePort = null;
      _isRinging = false;
    }
  }

  static void stopRinging() {
    final SendPort? bgPort = IsolateNameServer.lookupPortByName('bg_isolate_port');
    if (bgPort != null) {
      bgPort.send('stop_ringing');
    }
    // Also stop immediately in the current isolate when possible.
    _audioPlayer?.stop();
  }

}

@pragma('vm:entry-point')
Future<void> myBackgroundMessageHandler(RemoteMessage message) async {
  // Firebase and Flutter plugins must be initialized in the FCM background isolate.
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  NotificationHelper.markProcessStarted();

  try {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: "AIzaSyD4GRalrJIouZwEhnWgYWLbtYBdj8__SUg",
        appId: "1:898778885970:android:c10e53886528491d6c948b",
        messagingSenderId: "898778885970",
        projectId: "suvidha-otp-9c9f5",
      ),
    );
  } catch (e) {
    // Firebase may already be initialized by the host engine.
    if (kDebugMode) debugPrint('Background Firebase init: $e');
  }

  if (kDebugMode) {
    debugPrint('FCM background message: ${message.data}');
  }

  final String type = (message.data['type'] ?? '').toString();
  if (type != 'booking_request') return;
  final String bookingId = (message.data['booking_id'] ?? '').toString();
  if (bookingId.isEmpty) return;

  // If FCM includes a notification payload, Android displays it in the
  // system tray automatically. Record it here to suppress a later API duplicate.
  if (message.notification != null) {
    await NotificationHelper.markLeadAlerted(bookingId);
    return;
  }

  // For data-only pushes, do NOT pre-mark the ID here.
  // showNotification() performs the first mark and then posts the local alert.

  try {
    final FlutterLocalNotificationsPlugin localNotification =
        FlutterLocalNotificationsPlugin();
    const InitializationSettings settings = InitializationSettings(
      android: AndroidInitializationSettings('notification_icon'),
      iOS: DarwinInitializationSettings(),
    );
    await localNotification.initialize(settings);

    final AndroidFlutterLocalNotificationsPlugin? androidPlugin =
        localNotification.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.requestNotificationsPermission();
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        NotificationHelper.leadSilentChannelId,
        'Booking Alert (Silent)',
        description:
            'Silent lead notifications when lead alerts are disabled or handled in foreground',
        importance: Importance.max,
        playSound: false,
        enableVibration: false,
      ),
    );
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        NotificationHelper.leadSoundChannelId,
        'New Lead Alert',
        description:
            '3-5 second sound for new leads in background or when the app is closed',
        importance: Importance.max,
        playSound: true,
        sound: RawResourceAndroidNotificationSound(
          NotificationHelper.leadSoundResource,
        ),
      ),
    );

    await NotificationHelper.showNotification(message, localNotification, true);
  } catch (e, stackTrace) {
    if (kDebugMode) {
      debugPrint('FCM background lead notification error: $e');
      debugPrint('$stackTrace');
    }
  }
}
