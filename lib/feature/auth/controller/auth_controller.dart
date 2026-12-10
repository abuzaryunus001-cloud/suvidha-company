import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:demandium_serviceman/utils/core_export.dart';
import 'package:demandium_serviceman/helper/location_tracker_helper.dart';
import 'package:demandium_serviceman/feature/auth/view/sign_up_screen.dart';

class AuthController extends GetxController implements GetxService {
  final AuthRepo authRepo;
  AuthController({required this.authRepo});

  bool? _isLoading = false;
  bool? get isLoading => _isLoading;

  bool _isZoneLoading = false;
  bool get isZoneLoading => _isZoneLoading;

  bool _isProviderLoading = false;
  bool get isProviderLoading => _isProviderLoading;

  bool _isActiveRememberMe = false;
  bool get isActiveRememberMe => _isActiveRememberMe;

  String _verificationCode = '';
  String get verificationCode => _verificationCode;

  bool _isWrongOtpSubmitted = false;
  bool get isWrongOtpSubmitted => _isWrongOtpSubmitted;


  Future<void> login(
      String phoneWithCountryCode,
      String countryCode,
      String phoneWithoutCountryCode,
      String password,
      ) async {
    _isLoading = true;
    update();

    try {
      final Response? response = await authRepo.login(
        phone: phoneWithCountryCode,
        password: password,
      );
      if (response == null) {
        showCustomSnackBar('Login failed. Please try again.');
        return;
      }
      final dynamic body = response.body;
      final String responseCode = body is Map
          ? (body['response_code']?.toString() ?? '')
          : '';

      if (response.statusCode == 200 && responseCode == 'auth_login_200') {
        await _saveDeviceTokenAndNavigate(
          response: response,
          phoneWithCountryCode: phoneWithCountryCode,
          password: password,
          countryCode: countryCode,
        );
      } else if (response.statusCode == 401 &&
          responseCode == 'account_disabled_401') {
        Get.offAll(() => AccountUnderReviewScreen());
      } else {
        final String message = body is Map
            ? (body['message']?.toString() ?? 'Login failed')
            : (response.statusText ?? 'Login failed');
        showCustomSnackBar(message);
      }
    } catch (e) {
      debugPrint('Login error: $e');
      showCustomSnackBar('Something went wrong. Please try again.');
    } finally {
      _isLoading = false;
      update();
    }
  }

  _saveDeviceTokenAndNavigate({required Response response, required String  phoneWithCountryCode, required String  password, required String countryCode }) async {
    if (_isActiveRememberMe) {
      authRepo.saveUserNumberAndPassword(phoneWithCountryCode, password,countryCode);
    } else {
      authRepo.clearUserNumberAndPassword();
    }
    authRepo.saveUserToken(response.body['content']['token']);
    await Get.find<UserController>().getUserInfo();
    authRepo.updateToken();
    Get.find<SplashController>().updateLanguage(true);
    showCustomSnackBar('successfully_logged_in'.tr, type : ToasterMessageType.success);
    Get.offNamed(RouteHelper.getInitialRoute());
  }

  Future<ResponseModel?> sendVerificationCode({required String identity, required String identityType,required  SendOtpType type, bool resendOtp = false}) async {
    ResponseModel? responseModel;
    if(type == SendOtpType.firebase){
      _sendOtpForFirebaseVerification(identity: identity,identityType:  identityType, resendOtp: resendOtp);
    } else{
      responseModel = await _sendOtpForForgetPassword(identity, identityType);
    }
    return responseModel;
  }


  Future<ResponseModel> _sendOtpForForgetPassword(String identity, String identityType) async {
    _isLoading = true;
    update();
    Response response = await authRepo.sendOtpForForgetPassword(identity,identityType);

    if (response.statusCode == 200 && response.body["response_code"]=="default_200") {
      _isLoading = false;
      update();
      return ResponseModel(true, "");
    } else {
      _isLoading = false;
      update();
      return ResponseModel(false, response.body["message"] ?? response.statusText);
    }
  }

  Future<void> _sendOtpForFirebaseVerification({required String identity, required  String identityType, required bool resendOtp }) async {
    _isLoading = true;
    update();

    FirebaseAuth.instance.verifyPhoneNumber(
      phoneNumber: identity,
      verificationCompleted: (PhoneAuthCredential credential) {},
      verificationFailed: (FirebaseAuthException e) {
        _isLoading = false;
        update();

        if(e.code == 'invalid-phone-number') {
          showCustomSnackBar('please_submit_a_valid_phone_number', type: ToasterMessageType.info);

        }else{
          showCustomSnackBar('${e.message}'.replaceAll('_', ' ').capitalizeFirst);
        }

      },
      codeSent: (String vId, int? resendToken) {
        _isLoading = false;
        update();
        if(resendOtp){

        }else{
          Get.toNamed(RouteHelper.getVerificationRoute(identity:identity, identityType : identityType, firebaseSession: vId));
        }

      },
      codeAutoRetrievalTimeout: (String verificationId) {},
    );

  }


  Future<ResponseModel> verifyOtpForForgetPasswordScreen(String identity, String identityType, String otp) async {
    _isLoading = true;
    update();
    Response response = await authRepo.verifyOtpForForgetPassword(identity, identityType, otp);
    ResponseModel responseModel;
    if (response.statusCode==200 &&  response.body['response_code'] == 'default_200') {
      _isLoading = false;
      update();
      responseModel = ResponseModel(true, "successfully_verified");
    }else{
      responseModel = _checkWrongOtp(response);
    }
    _isLoading = false;
    update();
    return responseModel;

  }

  Future<ResponseModel>  verifyOtpForFirebaseOtp({String? session, String? phone, String? code }) async {
    _isLoading = true;
    update();
    Response response = await authRepo.verifyOtpForFirebaseOtpLogin(session: session, phone: phone, code: code);

    ResponseModel responseModel;
    if (response.statusCode == 200) {

      responseModel =  ResponseModel(true, "successfully_verified");
    } else {
      responseModel = _checkWrongOtp(response);
    }
    _isLoading = false;
    update();
    return responseModel;
  }

  Future<void> resetPassword(String identity,String identityType, String otp, String password, String confirmPassword, int isFirebaseOtp) async {
    _isLoading = true;
    update();
    Response? response = await authRepo.resetPassword(identity,identityType, otp, password, confirmPassword, isFirebaseOtp);

    if (response!.statusCode == 200 && response.body['response_code']=="default_password_reset_200") {
      Get.offNamed(RouteHelper.signIn);
      showCustomSnackBar('password_changed_successfully'.tr,type : ToasterMessageType.success);
    } else {
      showCustomSnackBar(response.statusText);
    }
    _isLoading = false;
    update();
  }

  ResponseModel _checkWrongOtp (Response response){
    if (verificationCode.length == 6 && response.statusCode == 403){
      _isWrongOtpSubmitted = true;
    }
    String responseText = "";
    if(response.statusCode == 500){
      responseText = "Internal Server Error";
    }else{
      responseText = response.body["message"] ?? "verification_failed".tr ;
    }
    return ResponseModel(false, responseText);
  }


  void updateWrongVerificationCodeStatus({bool value = false, bool shouldUpdate = false}){
    _isWrongOtpSubmitted = value;
    if(shouldUpdate){
      update();
    }
  }


  void updateVerificationCode(String query) {
    _verificationCode = query;
    _isWrongOtpSubmitted = false;
    update();
  }


  void toggleRememberMe({bool shouldUpdate = true, bool? newValue}) {

    if(newValue!=null){
      _isActiveRememberMe = newValue;
    }else{
      _isActiveRememberMe = !_isActiveRememberMe;
    }
    if(shouldUpdate){
      update();
    }
  }

  void updateToken() async{
    await authRepo.updateToken();
  }

  void unsubscribeToken(){
    authRepo.unsubscribeToken();
  }

  bool isLoggedIn() {
    return authRepo.isLoggedIn();
  }

  bool clearSharedData() {
    LocationTrackerHelper.stopLocationUpdates();
    return authRepo.clearSharedData();
  }

  String getUserNumber() {
    return authRepo.getUserNumber();
  }

  String getUserCountryCode() {
    return authRepo.getUserCountryCode();
  }

  String getUserPassword() {
    return authRepo.getUserPassword();
  }

  List<ZoneModel>? _zoneList;
  List<ZoneModel>? get zoneList => _zoneList;
  List<SignUpProviderModel>? _providerList;
  List<SignUpProviderModel>? get providerList => _providerList;
  ZoneModel? _selectedZone;
  ZoneModel? get selectedZone => _selectedZone;
  SignUpProviderModel? _selectedProvider;
  SignUpProviderModel? get selectedProvider => _selectedProvider;
  /// Registration `identity_type` values the API accepts (`in` rule).
  /// Aadhaar is a national ID, so it is stored as `nid`. The API rejects `aadhaar`.
  static const String aadhaarIdentityType = 'nid';
  static const Set<String> acceptedIdentityTypes = {
    'passport',
    'driving_license',
    'nid',
  };

  String _selectedIdentityType = aadhaarIdentityType;
  String get selectedIdentityType => _selectedIdentityType;
  bool get hasAcceptedIdentityType =>
      acceptedIdentityTypes.contains(_selectedIdentityType);
  XFile? _profileImage;
  XFile? get profileImage => _profileImage;
  List<XFile> _identityImages = [];
  List<XFile> get identityImages => _identityImages;

  Future<void> getZoneList() async {
    _isZoneLoading = true;
    update();
    try {
      Response response = await authRepo.getZoneList();
      debugPrint('Zone response: ${response.statusCode} - ${response.body}');
      if (response.statusCode == 200) {
        _zoneList = [];
        // Laravel paginator wraps list inside 'data' key inside 'content'
        dynamic contentData = response.body['content'];
        List<dynamic> zoneData = [];
        if (contentData is Map && contentData.containsKey('data')) {
          zoneData = contentData['data'] ?? [];
        } else if (contentData is List) {
          zoneData = contentData;
        }
        for (var v in zoneData) {
          _zoneList!.add(ZoneModel.fromJson(v));
        }
        debugPrint('Zones loaded: ${_zoneList!.length}');
      } else {
        showCustomSnackBar(response.statusText ?? 'Failed to load zones');
      }
    } catch (e) {
      debugPrint('Error fetching zone list: $e');
    }
    _isZoneLoading = false;
    update();
  }

  Future<void> getProviderList(String zoneId) async {
    _isProviderLoading = true;
    update();
    try {
      Response response = await authRepo.getProviderList(zoneId);
      debugPrint('Provider response: ${response.statusCode} - ${response.body}');
      if (response.statusCode == 200) {
        _providerList = [];
        dynamic contentData = response.body['content'];
        List<dynamic> providerData = [];
        if (contentData is List) {
          providerData = contentData;
        } else if (contentData is Map && contentData.containsKey('data')) {
          providerData = contentData['data'] ?? [];
        }
        for (var v in providerData) {
          _providerList!.add(SignUpProviderModel.fromJson(v));
        }
        debugPrint('Providers loaded: ${_providerList!.length}');
      } else {
        showCustomSnackBar(response.statusText ?? 'Failed to load providers');
      }
    } catch (e) {
      debugPrint('Error fetching provider list: $e');
    }
    _isProviderLoading = false;
    update();
  }

  void setZone(ZoneModel zone) {
    _selectedZone = zone;
    _selectedProvider = null;
    _providerList = null;
    getProviderList(zone.id!);
  }

  void setProvider(SignUpProviderModel provider) {
    _selectedProvider = provider;
    update();
  }

  void setIdentityType(String type) {
    if (!acceptedIdentityTypes.contains(type)) return;
    _selectedIdentityType = type;
    update();
  }

  void pickImage(bool isProfile, bool isRemove) async {
    if (isRemove) {
      _profileImage = null;
    } else {
      _profileImage = await ImagePicker().pickImage(source: ImageSource.gallery);
    }
    update();
  }

  void pickIdentityImages() async {
    List<XFile>? picked = await ImagePicker().pickMultiImage();
    if (picked != null) {
      _identityImages.addAll(picked);
    }
    update();
  }

  void removeIdentityImage(int index) {
    _identityImages.removeAt(index);
    update();
  }

  void resetSignUpData() {
    _selectedZone = null;
    _selectedProvider = null;
    _zoneList = null;
    _providerList = null;
    _profileImage = null;
    _identityImages = [];
    _selectedIdentityType = aadhaarIdentityType;
    _isZoneLoading = false;
    _isProviderLoading = false;
  }

  Future<ResponseModel> registerServiceman(
      Map<String, String> body,
      List<MultipartBody> multipartBody,
      MultipartBody? profileImage,
      ) async {
    _isLoading = true;
    update();
    Response response = await authRepo.registerServiceman(body, multipartBody, profileImage);
    ResponseModel responseModel;
    if (response.statusCode == 200 && response.body['response_code'] == 'default_store_200') {
      responseModel = ResponseModel(true, 'registration_success');
    } else {
      String message=response.body['message'] ?? response.statusText;
      if(response.body['errors'] is List){
        message=response.body['errors'][0]["message"];
      }
      responseModel = ResponseModel(false, message);
    }
    _isLoading = false;
    update();
    return responseModel;
  }
}
