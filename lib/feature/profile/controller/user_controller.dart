
import 'package:get/get.dart';
import 'package:demandium_serviceman/utils/core_export.dart';

class UserController extends GetxController implements GetxService {

  @override
  void onInit() {
    super.onInit();

    passController = TextEditingController();
    confirmPassController = TextEditingController();
    emailController = TextEditingController();
    firstNameController = TextEditingController();
    lastNameController = TextEditingController();
  }

  final UserRepo userRepo;

  UserController({required this.userRepo});

  User _user = User();
  User get userInfo => _user;

  ProfileContent? _contents;
  ProfileContent? get contents => _contents;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  XFile? _pickedFile;
  XFile? get pickedFile => _pickedFile;

  int? _days;
  int? get totalDays => _days;

  String? _zoneId;
  String? get zoneId => _zoneId;

  String? password;

  TabController? tabController;

  var editProfilePageCurrentState =
      EditProfileTabControllerState.generalInfo;

  TextEditingController? passController,
      confirmPassController,
      emailController,
      firstNameController,
      lastNameController;

  final GlobalKey<FormState> passUpdateKey = GlobalKey<FormState>();

  void updatePageCurrentState(
      EditProfileTabControllerState editProfileTabControllerState,
      ) {
    editProfilePageCurrentState = editProfileTabControllerState;
    update();
  }

  String? validatePassword(String value) {
    if (value.length < 8) {
      password = value;
      return "password_should_be".tr;
    }
    return null;
  }

  String? confirmPassword(String value) {
    if (value.length < 8) {
      return "password_should_be".tr;
    }
    return null;
  }

  Future<ResponseModel> getUserInfo() async {
    _isLoading = true;
    update();

    ResponseModel responseModel;

    try {
      Response response = await userRepo.getUserInfo();

      if (response.statusCode == 200) {
        final dynamic rawContent = response.body['content'];

        if (rawContent is! Map) {
          throw Exception('Profile API content is missing or invalid');
        }

        final Map<String, dynamic> content =
        Map<String, dynamic>.from(rawContent);

        // API response debugging
        print('========== PROFILE API DEBUG ==========');
        print('PROFILE CONTENT KEYS: ${content.keys}');
        print('API SUB CATEGORIES: ${content['sub_categories']}');

        if (content['user'] != null) {
          _user = User.fromJson(
            Map<String, dynamic>.from(content['user']),
          );
        }

        _contents = ProfileContent.fromJson(content);

        print('FLUTTER SUB CATEGORIES: ${_contents?.subCategories}');
        print('=======================================');

        _days = DateConverter.countDays(
          DateTime.tryParse(_contents?.createdAt ?? ""),
        );

        _zoneId = _contents?.provider?.zoneId;

        emailController?.text = _user.email ?? "";
        firstNameController?.text = _user.firstName ?? "";
        lastNameController?.text = _user.lastName ?? "";

        responseModel = ResponseModel(true, 'successful');
      } else {
        responseModel = ResponseModel(false, response.statusText);
        ApiChecker.checkApi(response);
      }
    } catch (e) {
      print('PROFILE API ERROR: $e');
      responseModel = ResponseModel(false, e.toString());
    }

    _isLoading = false;
    update();

    return responseModel;
  }

  Future<void> updateProfile() async {
    _isLoading = true;
    update();

    Response response = await userRepo.updateProfile(
      firstNameController!.text.toString(),
      lastNameController!.text.toString(),
      emailController!.text.toString(),
      _pickedFile,
    );

    if (response.statusCode == 200) {
      await getUserInfo();

      showCustomSnackBar(
        "profile_updated_successfully".tr,
        type: ToasterMessageType.success,
      );
    } else {
      showCustomSnackBar(response.statusText);
    }

    _isLoading = false;
    update();
  }

  Future<void> updatePassword() async {
    Map<String, String> body = {
      'password': passController!.text,
      'confirm_password': confirmPassController!.text,
    };

    _isLoading = true;
    update();

    Response response = await userRepo.updatePassword(body);

    if (response.statusCode == 200) {
      showCustomSnackBar(
        "password_successfully_updated".tr,
        type: ToasterMessageType.success,
      );

      passController!.text = "";
      confirmPassController!.text = "";
    } else {
      ApiChecker.checkApi(response);
    }

    _isLoading = false;
    update();
  }

  void pickImage({
    bool removePickedProfileImage = false,
    bool shouldUpdate = true,
  }) async {
    if (removePickedProfileImage) {
      _pickedFile = null;
    } else {
      _pickedFile = await ImagePicker().pickImage(
        source: ImageSource.gallery,
      );
    }

    if (shouldUpdate) {
      update();
    }
  }
}
