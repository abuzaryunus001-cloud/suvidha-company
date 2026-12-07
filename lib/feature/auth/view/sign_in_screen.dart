import 'package:get/get.dart';
import 'package:demandium_serviceman/utils/core_export.dart';
import 'package:url_launcher/url_launcher.dart';

class SignInScreen extends StatefulWidget {
  final bool exitFromApp;

  const SignInScreen({super.key, required this.exitFromApp});

  @override
  SignInScreenState createState() => SignInScreenState();
}

class SignInScreenState extends State<SignInScreen> {
  final TextEditingController _phoneController =
  TextEditingController();

  final FocusNode _phoneFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();

  final TextEditingController _passwordController =
  TextEditingController();

  String _countryDialCode = '+880';
  bool _canExit = GetPlatform.isWeb ? true : false;

  @override
  void initState() {
    super.initState();

    if (Get.find<SplashController>().configModel?.content != null) {
      if (Get.find<AuthController>().getUserCountryCode() != '') {
        _countryDialCode =
            Get.find<AuthController>().getUserCountryCode();
      } else {
        _countryDialCode = CountryCode.fromCountryCode(
          Get.find<SplashController>()
              .configModel?.content?.countryCode ??
              "BD",
        ).dialCode!;
      }
    }

    _phoneController.text = Get.find<AuthController>()
        .getUserNumber()
        .replaceFirst(
      Get.find<AuthController>().getUserCountryCode(),
      '',
    );

    _passwordController.text =
        Get.find<AuthController>().getUserPassword();

    if (Get.find<AuthController>().getUserPassword() != "" &&
        Get.find<AuthController>().getUserNumber() != "") {
      Get.find<AuthController>().toggleRememberMe(
        newValue: true,
        shouldUpdate: false,
      );
    } else {
      Get.find<AuthController>().toggleRememberMe(
        newValue: false,
        shouldUpdate: false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    const Color suvidhaBlue = Color(0xFF1457C5);
    const Color pageBackground = Color(0xFFF5F7FB);
    const Color partnerGreen = Color(0xFF35A34A);

    return CustomPopScopeWidget(
      onPopInvoked: () {
        if (_canExit) {
          exit(0);
        } else {
          showCustomSnackBar(
            'back_press_again_to_exit'.tr,
            type: ToasterMessageType.info,
          );

          _canExit = true;

          Timer(const Duration(seconds: 2), () {
            _canExit = false;
          });
        }
      },
      child: Theme(
        data: Theme.of(context).copyWith(
          primaryColor: suvidhaBlue,
          colorScheme: Theme.of(context).colorScheme.copyWith(
            primary: suvidhaBlue,
            tertiary: suvidhaBlue,
          ),
        ),
        child: Scaffold(
          backgroundColor: pageBackground,
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 28,
                ),
                child: GetBuilder<SplashController>(
                  builder: (splashController) {
                    return GetBuilder<AuthController>(
                      builder: (authController) {
                        return ConstrainedBox(
                          constraints:
                          const BoxConstraints(maxWidth: 440),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // SC + SUVIDHA COMPANY LOGO
                              Row(
                                mainAxisAlignment:
                                MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 52,
                                    height: 52,
                                    decoration: BoxDecoration(
                                      color: Colors.black,
                                      borderRadius:
                                      BorderRadius.circular(10),
                                    ),
                                    alignment: Alignment.center,
                                    child: const Text(
                                      'SC',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 29,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: -1,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  const Flexible(
                                    child: Text(
                                      'SUVIDHA COMPANY',
                                      style: TextStyle(
                                        color: Colors.black,
                                        fontSize: 19,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 38),

                              // PHONE NUMBER
                              CustomTextField(
                                hintText: 'phone_hint'.tr,
                                controller: _phoneController,
                                focusNode: _phoneFocus,
                                nextFocus: _passwordFocus,
                                inputType: TextInputType.phone,
                                countryDialCode: _countryDialCode,
                                onCountryChanged:
                                    (CountryCode countryCode) {
                                  _countryDialCode =
                                  countryCode.dialCode!;
                                },
                              ),

                              const SizedBox(height: 22),

                              // PASSWORD
                              CustomTextField(
                                title: 'password'.tr,
                                hintText: 'enter_your_password'.tr,
                                controller: _passwordController,
                                focusNode: _passwordFocus,
                                inputType:
                                TextInputType.visiblePassword,
                                isPassword: true,
                                inputAction: TextInputAction.done,
                              ),

                              const SizedBox(height: 8),

                              // REMEMBER ME + FORGOT PASSWORD
                              Row(
                                children: [
                                  Expanded(
                                    child: InkWell(
                                      onTap: () => authController
                                          .toggleRememberMe(),
                                      borderRadius:
                                      BorderRadius.circular(6),
                                      child: Row(
                                        children: [
                                          SizedBox(
                                            width: 24,
                                            height: 42,
                                            child: Checkbox(
                                              activeColor: suvidhaBlue,
                                              value: authController
                                                  .isActiveRememberMe,
                                              onChanged: (bool? value) {
                                                authController
                                                    .toggleRememberMe();
                                              },
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Flexible(
                                            child: Text(
                                              'remember_me'.tr,
                                              style:
                                              robotoRegular.copyWith(
                                                fontSize: Dimensions
                                                    .fontSizeSmall,
                                                color: const Color(
                                                    0xFF424B57),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    style: TextButton.styleFrom(
                                      foregroundColor: suvidhaBlue,
                                      padding:
                                      const EdgeInsets.symmetric(
                                        horizontal: 4,
                                      ),
                                      minimumSize: const Size(1, 40),
                                    ),
                                    onPressed: () =>
                                        Get.to(const ForgetPassScreen()),
                                    child: Text(
                                      'forgot_password?'.tr,
                                      style: robotoMedium.copyWith(
                                        fontSize:
                                        Dimensions.fontSizeSmall,
                                        color: suvidhaBlue,
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 18),

                              // SIGN IN BUTTON
                              SizedBox(
                                width: double.infinity,
                                height: 48,
                                child: CustomButton(
                                  isLoading: authController.isLoading!,
                                  btnTxt: 'sign_in'.tr,
                                  onPressed: () => _login(
                                    authController,
                                    _countryDialCode,
                                  ),
                                ),
                              ),

                              const SizedBox(height: 18),

                              // BECOME A PARTNER + SIGN UP
                              InkWell(
                                borderRadius:
                                BorderRadius.circular(9),
                                onTap: () {
                                  authController.resetSignUpData();
                                  Get.toNamed(RouteHelper.signUp);
                                },
                                child: Container(
                                  width: double.infinity,
                                  padding:
                                  const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 17,
                                  ),
                                  decoration: BoxDecoration(
                                    color: partnerGreen,
                                    borderRadius:
                                    BorderRadius.circular(9),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0x1F000000),
                                        blurRadius: 9,
                                        offset: Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        'Become a Partner',
                                        textAlign: TextAlign.center,
                                        style: robotoBold.copyWith(
                                          fontSize:
                                          Dimensions.fontSizeLarge,
                                          color: Colors.white,
                                        ),
                                      ),
                                      const SizedBox(height: 15),
                                      Text(
                                        'sign_up'.tr,
                                        textAlign: TextAlign.center,
                                        style: robotoBold.copyWith(
                                          fontSize:
                                          Dimensions.fontSizeLarge,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              const SizedBox(height: 18),

                              // WHATSAPP SUPPORT
                              InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: _openWhatsAppSupport,
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEAF8EF),
                                    border: Border.all(
                                      color: const Color(0xFF9CCFAE),
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 38,
                                        height: 38,
                                        decoration: const BoxDecoration(
                                          color: Color(0xFF25D366),
                                          shape: BoxShape.circle,
                                        ),
                                        alignment: Alignment.center,
                                        child: const Icon(
                                          Icons.chat,
                                          color: Colors.white,
                                          size: 22,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Facing any issue in creating your ID?',
                                              style: robotoBold.copyWith(
                                                fontSize: 12,
                                                color: const Color(0xFF183A27),
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              'Send us a WhatsApp message for quick help.',
                                              style: robotoRegular.copyWith(
                                                fontSize: 10,
                                                color: const Color(0xFF456451),
                                              ),
                                            ),
                                            const SizedBox(height: 7),
                                            Container(
                                              padding:
                                              const EdgeInsets.symmetric(
                                                horizontal: 12,
                                                vertical: 6,
                                              ),
                                              decoration: BoxDecoration(
                                                color:
                                                const Color(0xFF128C4A),
                                                borderRadius:
                                                BorderRadius.circular(20),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  const Icon(
                                                    Icons.chat,
                                                    color: Colors.white,
                                                    size: 15,
                                                  ),
                                                  const SizedBox(width: 6),
                                                  Text(
                                                    '8766225575',
                                                    style: robotoBold.copyWith(
                                                      color: Colors.white,
                                                      fontSize: 14,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              const SizedBox(
                                height: Dimensions.paddingSizeDefault,
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Open WhatsApp chat with Suvidha support.
  Future<void> _openWhatsAppSupport() async {
    final uri = Uri.parse(
      'https://wa.me/918766225575?text=Hello%20Suvidha%20Support,%20I%20need%20help%20creating%20my%20ID.',
    );

    try {
      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!opened && mounted) {
        showCustomSnackBar(
          'Could not open WhatsApp. Please save 8766225575 and message us.',
          type: ToasterMessageType.info,
        );
      }
    } catch (_) {
      if (mounted) {
        showCustomSnackBar(
          'Could not open WhatsApp. Please save 8766225575 and message us.',
          type: ToasterMessageType.info,
        );
      }
    }
  }

  // EXISTING LOGIN API
  void _login(
      AuthController authController,
      String countryDialCode,
      ) async {
    String password = _passwordController.text.trim();

    String phone = ValidationHelper.getValidPhone(
      countryDialCode + _phoneController.text,
      withCountryCode: true,
    );

    if (_phoneController.text.isEmpty) {
      showCustomSnackBar(
        'phone_hint'.tr,
        type: ToasterMessageType.info,
      );
    } else if (phone == "") {
      showCustomSnackBar(
        'invalid_phone_number'.tr,
        type: ToasterMessageType.info,
      );
    } else if (password.isEmpty) {
      showCustomSnackBar(
        'enter_password'.tr,
        type: ToasterMessageType.info,
      );
    } else if (password.length < 8) {
      showCustomSnackBar(
        'password_should_be'.tr,
        type: ToasterMessageType.info,
      );
    } else {
      authController
          .login(phone, countryDialCode, phone, password)
          .then((status) async {});
    }
  }
}

