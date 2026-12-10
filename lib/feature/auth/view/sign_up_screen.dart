import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:demandium_serviceman/utils/core_export.dart';
import 'package:demandium_serviceman/feature/service_details/controller/service_category_controller.dart';
import 'package:demandium_serviceman/feature/dashboard/model/sub_category_model.dart';
import 'package:demandium_serviceman/common/widgets/suvidha_logo.dart';
import 'package:demandium_serviceman/feature/auth/services/registration_verification_service.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

const Color _kBlue = Color(0xFF1746C8);
const Color _kBorder = Color(0xFFE3E6EC);

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
  TextEditingController();
  final TextEditingController _identityNumberController =
  TextEditingController();
  final TextEditingController _otpController = TextEditingController();

  bool _paymentVerified = false;
  bool _mobileVerified = false;
  bool _obscurePass = true;
  bool _obscureConfirm = true;
  String _paymentMethod = 'UPI';

  // Server-side verification session. Payment and mobile OTP are
  // verified by the Laravel backend; nothing here is trusted on its own.
  final RegistrationVerificationService _verify = RegistrationVerificationService();
  String? _sessionToken;
  String? _sessionPhone;
  bool _busy = false;
  bool _mobileOtpSent = false;
  Razorpay? _razorpay;
  // Paid at Razorpay but not yet confirmed by the server: retried without charging again.
  PaymentSuccessResponse? _pendingPayment;

  final FocusNode _firstNameFocus = FocusNode();
  final FocusNode _lastNameFocus = FocusNode();
  final FocusNode _phoneFocus = FocusNode();
  final FocusNode _emailFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();
  final FocusNode _confirmPasswordFocus = FocusNode();
  final FocusNode _identityNumberFocus = FocusNode();
  final FocusNode _otpFocus = FocusNode();

  String _countryDialCode = '+91';
  int _currentStep = 0;

  /// sub-category id -> sub-category name (names are used on the review step)
  final Map<String, String> _selectedSubCategories = {};

  // All sub-categories from every category, loaded for the signup checklist.
  List<ServiceSubCategoryModel> _allServiceSubCategories = [];
  bool _isLoadingAllServiceSubCategories = false;

  Timer? _resendTimer;
  int _resendSeconds = 30;

  @override
  void initState() {
    super.initState();
    Get.find<AuthController>().resetSignUpData();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      Get.find<AuthController>().getZoneList();
    });

    if (Get.find<SplashController>().configModel?.content != null) {
      if (Get.find<AuthController>().getUserCountryCode() != '') {
        _countryDialCode = Get.find<AuthController>().getUserCountryCode();
      } else {
        _countryDialCode = CountryCode.fromCountryCode(
          Get.find<SplashController>().configModel?.content?.countryCode ??
              "IN",
        ).dialCode!;
      }
    }
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _razorpay?.clear();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _identityNumberController.dispose();
    _otpController.dispose();

    _firstNameFocus.dispose();
    _lastNameFocus.dispose();
    _phoneFocus.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _confirmPasswordFocus.dispose();
    _identityNumberFocus.dispose();
    _otpFocus.dispose();
    super.dispose();
  }

  // ───────────────────────── BUILD ─────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        toolbarHeight: 48,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              size: 19, color: Colors.black87),
          onPressed: () {
            if (_currentStep > 0) {
              setState(() => _currentStep--);
            } else {
              Get.back();
            }
          },
        ),
        title: const SizedBox.shrink(),
        centerTitle: true,
      ),
      body: SafeArea(
        child: GetBuilder<AuthController>(
          builder: (authController) {
            return SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildStepHeader(context),
                  const SizedBox(height: 16),
                  if (_currentStep == 0)
                    _buildPersonalStep(context, authController),
                  if (_currentStep == 1)
                    _buildWorkStep(context, authController),
                  if (_currentStep == 2)
                    _buildCategorySubscriptionStep(context, authController),
                  if (_currentStep == 3) _buildRegistrationFeeStep(context),
                  if (_currentStep == 4) _buildMobileVerificationStep(context),
                  if (_currentStep == 5)
                    _buildReviewStep(context, authController),
                  const SizedBox(height: 18),
                  _buildBottomButton(authController),
                  if (_currentStep == 3) ...[
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.verified_user_outlined,
                            size: 14, color: Colors.black54),
                        const SizedBox(width: 5),
                        Text('Secure Payment  •  Powered by Razorpay',
                            style: robotoRegular.copyWith(
                                fontSize: 11, color: Colors.black54)),
                      ],
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildBottomButton(AuthController authController) {
    switch (_currentStep) {
      case 0:
        return _primaryButton('Continue', () {
          if (_validateFirstStep(authController)) {
            setState(() => _currentStep = 1);
          }
        });
      case 1:
        return _primaryButton('Continue', () {
          if (_validateSecondStep(authController)) {
            _loadCategorySubscriptionStep(authController);
            setState(() => _currentStep = 2);
          }
        });
      case 2:
        return _primaryButton('Continue', () {
          if (_selectedSubCategories.isEmpty) {
            showCustomSnackBar('Please select at least one service',
                type: ToasterMessageType.info);
            return;
          }
          setState(() => _currentStep = 3);
        });
      case 3:
        return _primaryButton(
          _paymentVerified ? 'Continue' : 'Pay ₹69',
          _paymentVerified ? _goToMobileStep : _startPayment,
          isLoading: _busy,
        );
      case 4:
        return _primaryButton(
          _mobileVerified ? 'Review details' : 'Verify OTP',
          _mobileVerified
              ? () => setState(() => _currentStep = 5)
              : _verifyMobileOtp,
          isLoading: _busy,
        );
      default:
        return _primaryButton(
          'Submit Registration',
              () {
            if (_paymentVerified && _mobileVerified) {
              _register(authController);
            } else {
              showCustomSnackBar(
                  'Please complete payment and mobile verification first.',
                  type: ToasterMessageType.info);
            }
          },
          isLoading: authController.isLoading ?? false,
        );
    }
  }

  // ───────────────────────── HEADER ─────────────────────────

  Widget _buildStepHeader(BuildContext context) {
    const titles = [
      'Personal',
      'Work',
      'Category',
      'Doc',
      'Mobile',
      'Submit',
    ];
    final blue = _kBlue;
    final last = titles.length - 1;

    Widget line(bool active) => Expanded(
      child: Container(
        height: 2,
        color: active ? blue : Colors.grey.shade300,
      ),
    );

    return SizedBox(
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: List.generate(titles.length, (index) {
              final isDone = index < _currentStep;
              final isCurrent = index == _currentStep;
              final filled = isDone || isCurrent;
              return Expanded(
                child: Column(
                  children: [
                    Row(
                      children: [
                        index > 0
                            ? line(index <= _currentStep)
                            : const Expanded(child: SizedBox()),
                        Container(
                          width: 22,
                          height: 22,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: filled ? blue : Colors.grey.shade200,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '${index + 1}',
                            style: robotoBold.copyWith(
                              fontSize: 10,
                              color: filled ? Colors.white : Colors.black54,
                            ),
                          ),
                        ),
                        index < last
                            ? line(index < _currentStep)
                            : const Expanded(child: SizedBox()),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      titles[index],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: (isCurrent ? robotoBold : robotoRegular).copyWith(
                        fontSize: 8.5,
                        color: isCurrent ? Colors.black : Colors.black54,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
          const SizedBox(height: 14),
          Text(
            _stepTitle(_currentStep),
            style: robotoBold.copyWith(
                fontSize: 19, color: Colors.black, height: 1.15),
          ),
          const SizedBox(height: 3),
          Text(
            _stepSubtitle(_currentStep),
            style: robotoRegular.copyWith(
                fontSize: 12, color: Colors.black54, height: 1.35),
          ),
        ],
      ),
    );
  }

  String _stepTitle(int step) {
    const values = [
      'Personal Details',
      'Work Details',
      'Select Service Categories',
      'Registration Fee',
      'Verify Mobile Number',
      'Review & Submit',
    ];
    return values[step];
  }

  String _stepSubtitle(int step) {
    switch (step) {
      case 0:
        return 'Add your basic information';
      case 1:
        return 'Add your work and verification details';
      case 2:
        return 'Choose the services you can provide';
      case 3:
        return 'Complete your registration by paying a one-time verification fee.';
      case 4:
        return 'Enter the 6-digit OTP sent to your mobile number $_maskedPhone.';
      default:
        return 'Please review your information before submitting.';
    }
  }

  String get _maskedPhone {
    final digits = _phoneController.text.trim();
    final last4 =
    digits.length >= 4 ? digits.substring(digits.length - 4) : digits;
    return '$_countryDialCode XXXXX$last4';
  }

  // ───────────────────────── REUSABLE WIDGETS ─────────────────────────

  Widget _primaryButton(String label, VoidCallback onPressed,
      {bool isLoading = false}) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: _kBlue,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        onPressed: isLoading ? null : onPressed,
        child: isLoading
            ? const SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
              strokeWidth: 2, color: Colors.white),
        )
            : Text(label,
            style: robotoBold.copyWith(fontSize: 15, color: Colors.white)),
      ),
    );
  }

  OutlineInputBorder _border([Color color = _kBorder]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(8),
    borderSide: BorderSide(color: color),
  );

  Widget _iconField({
    required IconData icon,
    required String hint,
    required TextEditingController controller,
    FocusNode? focus,
    FocusNode? next,
    TextInputType type = TextInputType.text,
    bool obscure = false,
    VoidCallback? onToggleObscure,
    int? maxLength,
    bool done = false,
    ValueChanged<String>? onChanged,
  }) {
    return TextField(
      controller: controller,
      focusNode: focus,
      keyboardType: type,
      obscureText: obscure,
      maxLength: maxLength,
      onChanged: onChanged,
      textInputAction: done ? TextInputAction.done : TextInputAction.next,
      onSubmitted: (_) => next?.requestFocus(),
      style: robotoRegular.copyWith(fontSize: 13, color: Colors.black87),
      decoration: InputDecoration(
        counterText: '',
        hintText: hint,
        hintStyle: robotoRegular.copyWith(fontSize: 13, color: Colors.black45),
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        contentPadding:
        const EdgeInsets.symmetric(vertical: 15, horizontal: 12),
        prefixIcon: Icon(icon, size: 20, color: Colors.black87),
        suffixIcon: onToggleObscure == null
            ? null
            : IconButton(
          icon: Icon(
            obscure
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
            size: 19,
            color: Colors.black87,
          ),
          onPressed: onToggleObscure,
        ),
        border: _border(),
        enabledBorder: _border(),
        focusedBorder: _border(_kBlue),
      ),
    );
  }

  Widget _selectBox({
    required IconData icon,
    String? label,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _kBorder),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.black87),
          const SizedBox(width: 10),
          Expanded(
            child: label == null
                ? child
                : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text(label,
                    style: robotoRegular.copyWith(
                        fontSize: 10, color: Colors.black54)),
                child,
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _loadingSpinner() => const Padding(
    padding: EdgeInsets.symmetric(vertical: 14),
    child: Center(
      child: SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
    ),
  );

  Widget _statusLine(IconData icon, String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(children: [
      Icon(icon, size: 16, color: Colors.green),
      const SizedBox(width: 9),
      Expanded(
          child: Text(text, style: robotoRegular.copyWith(fontSize: 12))),
    ]),
  );

  Widget _verifiedBanner(BuildContext context, String text) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(top: 12),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.green.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(children: [
      const Icon(Icons.check_circle, color: Colors.green, size: 18),
      const SizedBox(width: 8),
      Expanded(
        child: Text(text,
            style:
            robotoMedium.copyWith(color: Colors.green, fontSize: 12)),
      ),
    ]),
  );

  // ───────────────────────── STEP 1 : PERSONAL ─────────────────────────

  Widget _buildPersonalStep(
      BuildContext context, AuthController authController) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Stack(
            children: [
              ClipOval(
                child: authController.profileImage != null
                    ? Image.file(
                  File(authController.profileImage!.path),
                  width: 90,
                  height: 90,
                  fit: BoxFit.cover,
                )
                    : Image.asset(
                  Images.placeholder,
                  width: 90,
                  height: 90,
                  fit: BoxFit.cover,
                ),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: InkWell(
                  onTap: () => authController.pickImage(true, false),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: _kBlue,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: const Icon(Icons.camera_alt,
                        size: 15, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _iconField(
          icon: Icons.person_outline,
          hint: 'First Name',
          controller: _firstNameController,
          focus: _firstNameFocus,
          next: _lastNameFocus,
          type: TextInputType.name,
        ),
        const SizedBox(height: 12),
        _iconField(
          icon: Icons.person_outline,
          hint: 'Last Name',
          controller: _lastNameController,
          focus: _lastNameFocus,
          next: _emailFocus,
          type: TextInputType.name,
        ),
        const SizedBox(height: 12),
        _iconField(
          icon: Icons.mail_outline,
          hint: 'Email Address',
          controller: _emailController,
          focus: _emailFocus,
          next: _phoneFocus,
          type: TextInputType.emailAddress,
        ),
        const SizedBox(height: 12),
        // Mobile with country code
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: _kBorder),
          ),
          child: Row(
            children: [
              const Icon(Icons.phone_outlined, size: 20, color: Colors.black87),
              const SizedBox(width: 6),
              CountryCodePicker(
                onChanged: (CountryCode c) => _countryDialCode = c.dialCode!,
                initialSelection: _countryDialCode,
                padding: EdgeInsets.zero,
                flagWidth: 22,
                textStyle: robotoMedium.copyWith(fontSize: 13),
              ),
              Expanded(
                child: TextField(
                  controller: _phoneController,
                  focusNode: _phoneFocus,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) => _passwordFocus.requestFocus(),
                  style: robotoRegular.copyWith(fontSize: 13),
                  decoration: InputDecoration(
                    hintText: 'Mobile Number',
                    hintStyle: robotoRegular.copyWith(
                        fontSize: 13, color: Colors.black45),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _iconField(
          icon: Icons.lock_outline,
          hint: 'Create Password',
          controller: _passwordController,
          focus: _passwordFocus,
          next: _confirmPasswordFocus,
          type: TextInputType.visiblePassword,
          obscure: _obscurePass,
          onToggleObscure: () => setState(() => _obscurePass = !_obscurePass),
        ),
        const SizedBox(height: 12),
        _iconField(
          icon: Icons.lock_outline,
          hint: 'Confirm Password',
          controller: _confirmPasswordController,
          focus: _confirmPasswordFocus,
          type: TextInputType.visiblePassword,
          obscure: _obscureConfirm,
          done: true,
          onToggleObscure: () =>
              setState(() => _obscureConfirm = !_obscureConfirm),
        ),
      ],
    );
  }

  // ───────────────────────── STEP 2 : WORK ─────────────────────────

  Widget _buildWorkStep(BuildContext context, AuthController authController) {
    final zoneLoading = authController.isZoneLoading;
    final providerLoading = authController.isProviderLoading;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _selectBox(
          icon: Icons.location_on_outlined,
          child: zoneLoading
              ? _loadingSpinner()
              : DropdownButtonHideUnderline(
            child: DropdownButton<ZoneModel>(
              value: authController.selectedZone,
              isExpanded: true,
              hint: Text(
                authController.zoneList == null
                    ? 'loading_zones'.tr
                    : authController.zoneList!.isEmpty
                    ? 'no_zones_found'.tr
                    : 'Select Zone / City',
                style: robotoRegular.copyWith(fontSize: 13),
              ),
              items: authController.zoneList?.map((zone) {
                return DropdownMenuItem<ZoneModel>(
                  value: zone,
                  child: Text(zone.name ?? '',
                      style: robotoRegular.copyWith(fontSize: 13)),
                );
              }).toList(),
              onChanged: (zone) {
                if (zone != null) authController.setZone(zone);
              },
            ),
          ),
        ),
        const SizedBox(height: 12),
        _selectBox(
          icon: Icons.person_outline,
          child: providerLoading
              ? _loadingSpinner()
              : DropdownButtonHideUnderline(
            child: DropdownButton<SignUpProviderModel>(
              value: authController.selectedProvider,
              isExpanded: true,
              hint: Text(
                authController.selectedZone == null
                    ? 'Select Provider'
                    : authController.providerList == null
                    ? 'loading_providers'.tr
                    : authController.providerList!.isEmpty
                    ? 'no_providers_found'.tr
                    : 'Select Provider',
                style: robotoRegular.copyWith(fontSize: 13),
              ),
              items: authController.selectedZone == null
                  ? null
                  : authController.providerList?.map((provider) {
                return DropdownMenuItem<SignUpProviderModel>(
                  value: provider,
                  child: Text(provider.companyName ?? '',
                      style: robotoRegular.copyWith(fontSize: 13)),
                );
              }).toList(),
              onChanged: (provider) {
                if (provider != null) {
                  authController.setProvider(provider);
                }
              },
            ),
          ),
        ),

        _selectBox(
          icon: Icons.badge_outlined,
          label: 'ID Type',
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: AuthController.aadhaarIdentityType,
              isExpanded: true,
              isDense: true,
              items: [
                DropdownMenuItem<String>(
                  value: AuthController.aadhaarIdentityType,
                  child: Text('Aadhaar Card',
                      style: robotoMedium.copyWith(fontSize: 13)),
                ),
              ],
              onChanged: (value) {
                if (value != null) authController.setIdentityType(value);
              },
            ),
          ),
        ),

        _selectBox(
          icon: Icons.credit_card_outlined,
          label: 'ID Number',
          child: TextField(
            controller: _identityNumberController,
            focusNode: _identityNumberFocus,
            textInputAction: TextInputAction.done,
            style: robotoMedium.copyWith(fontSize: 13, color: Colors.black87),
            decoration: InputDecoration(
              isDense: true,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.only(top: 4, bottom: 10),
              hintText: 'Enter your Aadhaar number',
              hintStyle:
              robotoRegular.copyWith(fontSize: 13, color: Colors.black45),
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text('Upload ID Proof (Front & Back)',
            style: robotoBold.copyWith(fontSize: 13, color: Colors.black)),
        const SizedBox(height: 8),
        Row(
          children: [
            _uploadBox(authController, 0, 'Upload Front Side'),
            const SizedBox(width: 12),
            _uploadBox(authController, 1, 'Upload Back Side'),
          ],
        ),
      ],
    );
  }

  Widget _uploadBox(AuthController c, int index, String label) {
    final has = c.identityImages.length > index;
    return Expanded(
      child: InkWell(
        onTap: has ? null : () => c.pickIdentityImages(),
        child: DottedBorder(
          color: _kBlue.withValues(alpha: 0.35),
          strokeWidth: 1,
          dashPattern: const [4, 4],
          borderType: BorderType.RRect,
          radius: const Radius.circular(8),
          child: Container(
            height: 84,
            width: double.infinity,
            decoration: BoxDecoration(
              color: _kBlue.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(8),
            ),
            alignment: Alignment.center,
            child: has
                ? Stack(
              fit: StackFit.expand,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.file(File(c.identityImages[index].path),
                      fit: BoxFit.cover),
                ),
                Positioned(
                  top: 3,
                  right: 3,
                  child: InkWell(
                    onTap: () => c.removeIdentityImage(index),
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                          color: Colors.red, shape: BoxShape.circle),
                      child: const Icon(Icons.close,
                          size: 12, color: Colors.white),
                    ),
                  ),
                ),
              ],
            )
                : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.cloud_upload_outlined,
                    size: 26, color: Colors.black87),
                const SizedBox(height: 4),
                Text(label,
                    style: robotoRegular.copyWith(
                        fontSize: 10, color: Colors.black87)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ───────────────────────── STEP 3 : CATEGORY ─────────────────────────

  IconData _serviceIcon(String name) {
    final n = name.toLowerCase();
    if (n.contains('ac ') || n.startsWith('ac') || n.contains('air')) {
      return Icons.ac_unit;
    }
    if (n.contains('refrigerator') || n.contains('fridge')) {
      return Icons.kitchen;
    }
    if (n.contains('washing')) return Icons.local_laundry_service_outlined;
    if (n.contains('tv') || n.contains('led')) return Icons.tv;
    if (n.contains('microwave')) return Icons.microwave_outlined;
    if (n.contains('water') || n.contains('ro')) {
      return Icons.water_drop_outlined;
    }
    if (n.contains('geyser') || n.contains('heater')) {
      return Icons.thermostat_outlined;
    }
    if (n.contains('electric')) return Icons.electrical_services;
    if (n.contains('plumb')) return Icons.plumbing;
    if (n.contains('clean')) return Icons.cleaning_services_outlined;
    return Icons.build_outlined;
  }

  void _toggleSub(String id, String name, bool selected) {
    setState(() {
      if (selected) {
        _selectedSubCategories[id] = name;
      } else {
        _selectedSubCategories.remove(id);
      }
    });
  }

  Widget _buildCategorySubscriptionStep(
      BuildContext context,
      AuthController authController,
      ) {
    return GetBuilder<ServiceCategoryController>(
      builder: (serviceCategoryController) {
        final categoryList = serviceCategoryController.serviceCategoryList;

        if (categoryList == null || _isLoadingAllServiceSubCategories) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        if (categoryList.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
            child: Text(
              'No category found for selected provider',
              textAlign: TextAlign.center,
              style: robotoRegular,
            ),
          );
        }

        if (_allServiceSubCategories.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              'No services found for selected provider',
              textAlign: TextAlign.center,
              style: robotoRegular,
            ),
          );
        }

        final count = _selectedSubCategories.length;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _allServiceSubCategories.length,
              separatorBuilder: (_, __) => const SizedBox(height: 7),
              itemBuilder: (context, index) {
                final subCategory = _allServiceSubCategories[index];
                final id = subCategory.id?.toString() ?? '';
                final name = subCategory.name ?? '';
                final isSelected = _selectedSubCategories.containsKey(id);

                return InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: id.isEmpty
                      ? null
                      : () => _toggleSub(id, name, !isSelected),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(
                        color: isSelected ? _kBlue : _kBorder,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _serviceIcon(name),
                          size: 22,
                          color: Colors.black87,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            name,
                            style: robotoMedium.copyWith(
                              fontSize: 13,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 24,
                          height: 24,
                          child: Checkbox(
                            value: isSelected,
                            activeColor: _kBlue,
                            materialTapTargetSize:
                            MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(4),
                            ),
                            onChanged: id.isEmpty
                                ? null
                                : (value) => _toggleSub(
                              id,
                              name,
                              value ?? false,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            if (count > 0) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 11),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF0FF),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.check_circle,
                      size: 16,
                      color: Colors.green,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '$count ${count == 1 ? 'Category' : 'Categories'} Selected',
                      style: robotoMedium.copyWith(
                        fontSize: 12,
                        color: _kBlue,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  // ───────────────────────── STEP 4 : FEE ─────────────────────────

  Widget _buildRegistrationFeeStep(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF6F7F9),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: _kBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.receipt_long_outlined,
                      size: 24, color: Colors.black87),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text('Registration Fee',
                        style: robotoBold.copyWith(fontSize: 14)),
                  ),
                  Text('₹69', style: robotoBold.copyWith(fontSize: 24)),
                ],
              ),
              const SizedBox(height: 12),
              _statusLine(Icons.check_circle, 'Account verification'),
              _statusLine(Icons.check_circle, 'Identity & mobile verification'),
              _statusLine(Icons.check_circle, 'Start receiving service leads'),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text('Choose Payment Method', style: robotoBold.copyWith(fontSize: 14)),
        const SizedBox(height: 8),
        _paymentOption('UPI', 'PhonePe, Google Pay, Paytm',
            Icons.account_balance_wallet_outlined),
        _paymentOption('Debit / Credit Card', null, Icons.credit_card_outlined),
        _paymentOption('Net Banking', null, Icons.account_balance_outlined),
        if (_paymentVerified) _verifiedBanner(context, 'Payment successful'),
      ],
    );
  }

  Widget _paymentOption(String value, String? subtitle, IconData icon) {
    final selected = _paymentMethod == value;
    return InkWell(
      onTap: () => setState(() => _paymentMethod = value),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(
            color: selected ? _kBlue : _kBorder,
            width: selected ? 1.4 : 1,
          ),
          borderRadius: BorderRadius.circular(8),
          color: selected ? _kBlue.withValues(alpha: 0.04) : Colors.white,
        ),
        child: Row(
          children: [
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: selected ? _kBlue : Colors.grey,
              size: 19,
            ),
            const SizedBox(width: 10),
            Icon(icon, size: 21, color: Colors.black87),
            const SizedBox(width: 10),
            Expanded(
              child: Text.rich(
                TextSpan(
                  text: value,
                  style: robotoBold.copyWith(fontSize: 12.5),
                  children: [
                    if (subtitle != null)
                      TextSpan(
                        text: ' ($subtitle)',
                        style: robotoRegular.copyWith(
                            fontSize: 11, color: Colors.black54),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ───────────────────────── STEP 5 : MOBILE OTP ─────────────────────────

  Widget _buildMobileVerificationStep(BuildContext context) {
    final canResend = _resendSeconds == 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 6),
        Center(
          child: Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: _kBlue.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Icon(Icons.phone_android, size: 76, color: _kBlue),
                Positioned(
                  right: 22,
                  top: 30,
                  child: Container(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(
                      color: _kBlue,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text('***',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 11)),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        _otpBoxes(),
        const SizedBox(height: 16),
        Center(
          child: canResend
              ? InkWell(
            onTap: _busy ? null : () => _sendMobileOtp(),
            child: Text('Resend OTP',
                style: robotoBold.copyWith(fontSize: 13, color: _kBlue)),
          )
              : Text.rich(TextSpan(
            text: 'Resend OTP in ',
            style: robotoRegular.copyWith(fontSize: 13),
            children: [
              TextSpan(
                text:
                '00:${_resendSeconds.toString().padLeft(2, '0')}',
                style: robotoBold.copyWith(fontSize: 13, color: _kBlue),
              ),
            ],
          )),
        ),
        if (_mobileVerified) _verifiedBanner(context, 'Mobile number verified'),
      ],
    );
  }

  Widget _otpBoxes({TextEditingController? controller, FocusNode? focus}) {
    final otpController = controller ?? _otpController;
    final otpFocus = focus ?? _otpFocus;
    final text = otpController.text;
    return GestureDetector(
      onTap: () => otpFocus.requestFocus(),
      child: Stack(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(6, (i) {
              final active = i == text.length;
              return Container(
                width: 46,
                height: 50,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: active ? _kBlue : _kBorder,
                    width: active ? 1.6 : 1,
                  ),
                ),
                child: Text(i < text.length ? text[i] : '',
                    style: robotoBold.copyWith(fontSize: 18)),
              );
            }),
          ),
          Positioned.fill(
            child: Opacity(
              opacity: 0,
              child: TextField(
                controller: otpController,
                focusNode: otpFocus,
                keyboardType: TextInputType.number,
                maxLength: 6,
                enableInteractiveSelection: false,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(counterText: ''),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _startResendTimer({int seconds = 30}) {
    _resendTimer?.cancel();
    setState(() => _resendSeconds = seconds);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_resendSeconds <= 1) {
        t.cancel();
        setState(() => _resendSeconds = 0);
      } else {
        setState(() => _resendSeconds--);
      }
    });
  }

  // ───────────────────────── STEP 7 : REVIEW ─────────────────────────

  Widget _buildReviewStep(BuildContext context, AuthController authController) {
    final name =
    '${_firstNameController.text.trim()} ${_lastNameController.text.trim()}'
        .trim();
    final zone = authController.selectedZone?.name ?? '';
    final provider = authController.selectedProvider?.companyName ?? '';
    final count = _selectedSubCategories.length;
    final serviceNames = _selectedSubCategories.values
        .where((e) => e.isNotEmpty)
        .join(', ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _reviewRow(Icons.person_outline, 'Personal Details',
            '$name, ${_emailController.text.trim()}, $_maskedPhone'),
        _reviewRow(Icons.badge_outlined, 'Work Details',
            [zone, provider, 'ID Proof'].where((e) => e.isNotEmpty).join(', ')),
        _reviewRow(
            Icons.build_circle_outlined,
            'Service Categories',
            serviceNames.isNotEmpty
                ? serviceNames
                : '$count ${count == 1 ? 'service' : 'services'} selected'),
        _reviewRow(Icons.receipt_long_outlined, 'Registration Fee',
            _paymentVerified ? '₹69 (Paid)' : 'Pending',
            done: _paymentVerified, highlight: true),
        _reviewRow(Icons.phone_android, 'Mobile Number Verification',
            _mobileVerified ? 'Verified' : 'Pending',
            done: _mobileVerified, highlight: true),
        const SizedBox(height: 6),
        Text(
          'After submission, your profile will be reviewed by the Suvidha admin team.',
          style: robotoRegular.copyWith(fontSize: 12, color: Colors.black54),
        ),
      ],
    );
  }

  Widget _reviewRow(IconData icon, String title, String value,
      {bool done = true, bool highlight = false}) {
    final valueColor = highlight
        ? (done ? Colors.green : Colors.orange.shade800)
        : Colors.black54;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _kBorder),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(icon, size: 22, color: Colors.black87),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: robotoBold.copyWith(fontSize: 12.5)),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: (highlight ? robotoBold : robotoRegular)
                      .copyWith(fontSize: 11, color: valueColor),
                ),
              ],
            ),
          ),
          Icon(
            done ? Icons.check_circle : Icons.radio_button_unchecked,
            color: done ? Colors.green : Colors.grey,
            size: 20,
          ),
        ],
      ),
    );
  }

  // ───────────────────────── SERVER-SIDE VERIFICATION ─────────────────────────
  // Payment and mobile OTP are verified by the Laravel backend, which
  // also refuses registration unless both are done. No secrets live here.

  String get _fullPhone => ValidationHelper.getValidPhone(
    _countryDialCode + _phoneController.text.trim(),
    withCountryCode: true,
  );

  void _toast(String message) =>
      showCustomSnackBar(message, type: ToasterMessageType.info);

  /// Forgets the server session so the next payment attempt starts a new one.
  void _resetSession() {
    _sessionToken = null;
    _sessionPhone = null;
    _pendingPayment = null;
    _paymentVerified = false;
    _mobileVerified = false;
    _mobileOtpSent = false;
  }

  void _handleSessionExpired() {
    setState(() {
      _resetSession();
      _currentStep = 3;
    });
    _toast(
        'Your verification session expired. Please start again from the payment step. If you were charged, please contact support.');
  }

  /// Adopts whatever the server already knows (e.g. a resumed paid session).
  void _applyStatus(Map<String, dynamic> d) {
    if (d['payment_verified'] == true) _paymentVerified = true;
    if (d['phone_verified'] == true) _mobileVerified = true;
  }

  Future<bool> _ensureSession() async {
    final phone = _fullPhone;
    if (phone.isEmpty) {
      _toast('Please enter a valid mobile number');
      return false;
    }
    if (_sessionToken != null && _sessionPhone == phone) return true;
    if (_sessionToken != null) {
      // The mobile number was changed after the session started.
      setState(_resetSession);
    }
    final r = await _verify.startSession(phone);
    if (!mounted) return false;
    if (!r.ok) {
      _toast(r.message);
      return false;
    }
    final token = r.data['session_token']?.toString();
    if (token == null || token.isEmpty) {
      _toast('Could not start verification. Please try again.');
      return false;
    }
    setState(() {
      _sessionToken = token;
      _sessionPhone = phone;
      _applyStatus(r.data);
    });
    return true;
  }

  // ── Step 4: Rs 69 payment ──

  Future<void> _startPayment() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (!await _ensureSession()) return;
      final token = _sessionToken!;

      // A paid session was resumed: never charge twice.
      if (_paymentVerified) {
        _goToMobileStep();
        return;
      }
      // Paid already but the server confirmation failed: retry that, do not open checkout again.
      if (_pendingPayment != null) {
        await _confirmPayment(_pendingPayment!);
        return;
      }

      final order = await _verify.createPaymentOrder(token);
      if (!mounted) return;
      if (!order.ok) {
        if (order.sessionExpired) {
          _handleSessionExpired();
        } else {
          _toast(order.message);
        }
        return;
      }
      _openCheckout(order.data);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _openCheckout(Map<String, dynamic> order) {
    final key = order['key']?.toString() ?? '';
    final orderId = order['order_id']?.toString() ?? '';
    final amount = order['amount'];
    if (key.isEmpty || orderId.isEmpty || amount is! num) {
      _toast('Payment could not be started. Please try again.');
      return;
    }

    _razorpay?.clear();
    final razorpay = Razorpay();
    _razorpay = razorpay;

    razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS,
            (PaymentSuccessResponse response) => _confirmPayment(response));
    razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, (PaymentFailureResponse response) {
      if (!mounted) return;
      if (response.code == Razorpay.PAYMENT_CANCELLED) {
        _toast('Payment cancelled. You have not been charged.');
      } else {
        _toast('Payment failed. Please try again.');
      }
    });
    razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET,
            (ExternalWalletResponse response) {});

    try {
      razorpay.open({
        'key': key, // public Key ID from the server; the secret never leaves Laravel
        'amount': amount.toInt(), // paise, decided by the server
        'name': AppConstants.appName,
        'description': 'Registration fee',
        'order_id': orderId,
        'retry': {'enabled': true, 'max_count': 1},
        'prefill': {
          'contact': _phoneController.text.trim(),
          'email': _emailController.text.trim(),
        },
      });
    } catch (_) {
      _toast('Could not open the payment screen. Please try again.');
    }
  }

  Future<void> _confirmPayment(PaymentSuccessResponse r) async {
    final token = _sessionToken;
    if (token == null ||
        r.orderId == null ||
        r.paymentId == null ||
        r.signature == null) {
      _toast('Payment could not be confirmed. Please contact support.');
      return;
    }
    if (mounted) {
      setState(() {
        _busy = true;
        _pendingPayment = r;
      });
    }
    final res = await _verify.verifyPayment(
      token,
      orderId: r.orderId!,
      paymentId: r.paymentId!,
      signature: r.signature!,
    );
    if (!mounted) return;
    setState(() => _busy = false);

    if (res.ok) {
      setState(() {
        _paymentVerified = true;
        _pendingPayment = null;
      });
      _goToMobileStep();
      return;
    }
    if (res.sessionExpired) {
      _handleSessionExpired();
      return;
    }
    // Permanent rejections cannot be fixed by retrying; temporary ones can.
    const permanent = {
      'signature_invalid',
      'payment_mismatch',
      'order_mismatch',
      'duplicate_payment',
    };
    if (permanent.contains(res.code)) {
      setState(() => _pendingPayment = null);
      _toast('${res.message} Please contact support if money was deducted.');
    } else {
      _toast('${res.message} Tap "Pay ₹69" to retry confirming your payment.');
    }
  }

  // ── Step 5: mobile OTP (Airtel IQ, sent and verified by the server) ──

  void _goToMobileStep() {
    setState(() => _currentStep = 4);
    if (!_mobileVerified && !_mobileOtpSent) {
      _sendMobileOtp();
    }
  }

  Future<void> _sendMobileOtp() async {
    if (_busy) return;
    final token = _sessionToken;
    if (token == null) {
      _toast('Please complete the payment step first.');
      setState(() => _currentStep = 3);
      return;
    }

    setState(() => _busy = true);
    final r = await _verify.sendMobileOtp(token);
    if (!mounted) return;
    setState(() => _busy = false);

    if (r.ok) {
      if (r.data['phone_verified'] == true) {
        setState(() => _mobileVerified = true);
        return;
      }
      setState(() {
        _mobileOtpSent = true;
        _otpController.clear();
      });
      _startResendTimer();
      _otpFocus.requestFocus();
      _toast(r.message);
    } else if (r.sessionExpired) {
      _handleSessionExpired();
    } else {
      _toast(r.message);
      if (r.retryAfter != null) {
        _startResendTimer(seconds: r.retryAfter!);
      } else {
        // Nothing was sent: show "Resend OTP" straight away.
        _resendTimer?.cancel();
        setState(() => _resendSeconds = 0);
      }
    }
  }

  Future<void> _verifyMobileOtp() async {
    if (_busy) return;
    final otp = _otpController.text.trim();
    if (otp.length != 6) {
      _toast('Enter the 6-digit OTP');
      return;
    }
    final token = _sessionToken;
    if (token == null) {
      _toast('Please complete the payment step first.');
      setState(() => _currentStep = 3);
      return;
    }

    setState(() => _busy = true);
    final r = await _verify.verifyMobileOtp(token, otp);
    if (!mounted) return;
    setState(() => _busy = false);

    if (r.ok) {
      _resendTimer?.cancel();
      _otpController.clear();
      setState(() {
        _mobileVerified = true;
        _currentStep = 5;
      });
      return;
    }
    if (r.sessionExpired) {
      _handleSessionExpired();
      return;
    }
    _toast(r.message);
    if (r.code == 'otp_expired' || r.code == 'otp_locked') {
      // Needs a fresh OTP: surface the resend link immediately.
      _resendTimer?.cancel();
      setState(() => _resendSeconds = 0);
    }
  }

  // ───────────────────────── VALIDATION / REGISTER ─────────────────────────

  bool _validateFirstStep(AuthController authController) {
    String firstName = _firstNameController.text.trim();
    String lastName = _lastNameController.text.trim();
    String phone = ValidationHelper.getValidPhone(
      _countryDialCode + _phoneController.text.trim(),
      withCountryCode: true,
    );
    String email = _emailController.text.trim();
    String password = _passwordController.text.trim();
    String confirmPassword = _confirmPasswordController.text.trim();

    if (authController.profileImage == null) {
      showCustomSnackBar('please_upload_profile_image'.tr,
          type: ToasterMessageType.info);
      return false;
    } else if (firstName.isEmpty) {
      showCustomSnackBar('enter_first_name'.tr, type: ToasterMessageType.info);
      return false;
    } else if (lastName.isEmpty) {
      showCustomSnackBar('enter_last_name'.tr, type: ToasterMessageType.info);
      return false;
    } else if (_phoneController.text.isEmpty) {
      showCustomSnackBar('phone_hint'.tr, type: ToasterMessageType.info);
      return false;
    } else if (phone == "") {
      showCustomSnackBar('invalid_phone_number'.tr,
          type: ToasterMessageType.info);
      return false;
    } else if (email.isEmpty) {
      showCustomSnackBar('enter_email'.tr, type: ToasterMessageType.info);
      return false;
    } else if (!GetUtils.isEmail(email)) {
      showCustomSnackBar('invalid_email_address'.tr,
          type: ToasterMessageType.info);
      return false;
    } else if (password.isEmpty) {
      showCustomSnackBar('enter_password'.tr, type: ToasterMessageType.info);
      return false;
    } else if (password.length < 8) {
      showCustomSnackBar('password_should_be'.tr,
          type: ToasterMessageType.info);
      return false;
    } else if (confirmPassword.isEmpty) {
      showCustomSnackBar('enter_confirm_password'.tr,
          type: ToasterMessageType.info);
      return false;
    } else if (password != confirmPassword) {
      showCustomSnackBar('passwords_do_not_match'.tr,
          type: ToasterMessageType.info);
      return false;
    }

    return true;
  }

  bool _validateSecondStep(AuthController authController) {
    String identityNumber = _identityNumberController.text.trim();

    if (authController.selectedZone == null) {
      showCustomSnackBar('select_zone'.tr, type: ToasterMessageType.info);
      return false;
    } else if (authController.selectedProvider == null) {
      showCustomSnackBar('select_provider'.tr, type: ToasterMessageType.info);
      return false;
    } else if (identityNumber.isEmpty) {
      showCustomSnackBar('enter_identity_number'.tr,
          type: ToasterMessageType.info);
      return false;
    } else if (authController.identityImages.isEmpty) {
      showCustomSnackBar('please_upload_identity_images'.tr,
          type: ToasterMessageType.info);
      return false;
    }

    return true;
  }

  Future<void> _loadCategorySubscriptionStep(
      AuthController authController) async {
    final serviceCategoryController = Get.find<ServiceCategoryController>();

    setState(() {
      _isLoadingAllServiceSubCategories = true;
      _allServiceSubCategories = [];
    });

    serviceCategoryController.changeCategory(0, isUpdate: false);

    await serviceCategoryController.getCategoryList(
      reloadSubcategory: true,
      zoneId: authController.selectedZone?.id,
    );

    final categories = serviceCategoryController.serviceCategoryList ?? [];
    final List<ServiceSubCategoryModel> allSubCategories = [];
    final Set<String> seenIds = {};

    try {
      for (final category in categories) {
        final categoryId = category.id?.toString() ?? '';
        if (categoryId.isEmpty) continue;

        int page = 1;
        int lastPage = 1;

        do {
          final response =
          await serviceCategoryController.serviceRepo.getSubCategoryList(
            categoryId,
            page,
            zoneId: authController.selectedZone?.id,
          );

          if (response.statusCode != 200) {
            break;
          }

          final dynamic content = response.body['content'];
          List<dynamic> rows = [];

          if (content is Map) {
            final dynamic data = content['data'];
            if (data is List) rows = data;
            final dynamic pages = content['last_page'];
            if (pages is int) {
              lastPage = pages;
            } else if (pages != null) {
              lastPage = int.tryParse(pages.toString()) ?? 1;
            }
          } else if (content is List) {
            rows = content;
          }

          for (final row in rows) {
            if (row is Map) {
              final item = ServiceSubCategoryModel.fromJson(
                Map<String, dynamic>.from(row),
              );
              final id = item.id?.toString() ?? '';
              if (id.isNotEmpty && seenIds.add(id)) {
                allSubCategories.add(item);
              }
            }
          }

          page++;
        } while (page <= lastPage);
      }
    } catch (e) {
      debugPrint('Error loading all signup sub-categories: $e');
    }

    if (!mounted) return;

    setState(() {
      _allServiceSubCategories = allSubCategories;
      _isLoadingAllServiceSubCategories = false;
    });
  }

  void _register(AuthController authController) async {
    String firstName = _firstNameController.text.trim();
    String lastName = _lastNameController.text.trim();
    String phone = ValidationHelper.getValidPhone(
      _countryDialCode + _phoneController.text.trim(),
      withCountryCode: true,
    );
    String email = _emailController.text.trim();
    String password = _passwordController.text.trim();
    String confirmPassword = _confirmPasswordController.text.trim();
    String identityNumber = _identityNumberController.text.trim();

    if (authController.profileImage == null) {
      showCustomSnackBar('please_upload_profile_image'.tr,
          type: ToasterMessageType.info);
    } else if (firstName.isEmpty) {
      showCustomSnackBar('enter_first_name'.tr, type: ToasterMessageType.info);
    } else if (lastName.isEmpty) {
      showCustomSnackBar('enter_last_name'.tr, type: ToasterMessageType.info);
    } else if (_phoneController.text.isEmpty) {
      showCustomSnackBar('phone_hint'.tr, type: ToasterMessageType.info);
    } else if (phone == "") {
      showCustomSnackBar('invalid_phone_number'.tr,
          type: ToasterMessageType.info);
    } else if (email.isEmpty) {
      showCustomSnackBar('enter_email'.tr, type: ToasterMessageType.info);
    } else if (!GetUtils.isEmail(email)) {
      showCustomSnackBar('invalid_email_address'.tr,
          type: ToasterMessageType.info);
    } else if (password.isEmpty) {
      showCustomSnackBar('enter_password'.tr, type: ToasterMessageType.info);
    } else if (password.length < 8) {
      showCustomSnackBar('password_should_be'.tr,
          type: ToasterMessageType.info);
    } else if (confirmPassword.isEmpty) {
      showCustomSnackBar('enter_confirm_password'.tr,
          type: ToasterMessageType.info);
    } else if (password != confirmPassword) {
      showCustomSnackBar('passwords_do_not_match'.tr,
          type: ToasterMessageType.info);
    } else if (authController.selectedZone == null) {
      showCustomSnackBar('select_zone'.tr, type: ToasterMessageType.info);
    } else if (authController.selectedProvider == null) {
      showCustomSnackBar('select_provider'.tr, type: ToasterMessageType.info);
    } else if (identityNumber.isEmpty) {
      showCustomSnackBar('enter_identity_number'.tr,
          type: ToasterMessageType.info);
    } else if (authController.identityImages.isEmpty) {
      showCustomSnackBar('please_upload_identity_images'.tr,
          type: ToasterMessageType.info);
    } else if (_selectedSubCategories.isEmpty) {
      showCustomSnackBar('Please select at least one sub-category',
          type: ToasterMessageType.info);
    } else if (_sessionToken == null) {
      showCustomSnackBar(
          'Please complete payment and both verifications first.',
          type: ToasterMessageType.info);
    } else if (!authController.hasAcceptedIdentityType) {
      showCustomSnackBar('The selected identity type is invalid.',
          type: ToasterMessageType.info);
    } else {
      Map<String, String> body = {
        'registration_session_token': _sessionToken!,
        'first_name': firstName,
        'last_name': lastName,
        'phone': phone,
        'email': email,
        'password': password,
        'confirm_password': confirmPassword,
        'identity_type': authController.selectedIdentityType,
        'identity_number': identityNumber,
        'provider_id': authController.selectedProvider!.id!,
      };

      int subCategoryIndex = 0;
      for (final id in _selectedSubCategories.keys) {
        body['sub_category_ids[$subCategoryIndex]'] = id;
        subCategoryIndex++;
      }

      MultipartBody profileFile = MultipartBody(
        'profile_image',
        authController.profileImage!,
      );
      List<MultipartBody> identityFiles = [];
      for (var img in authController.identityImages) {
        identityFiles.add(MultipartBody('identity_images[]', img));
      }

      authController
          .registerServiceman(body, identityFiles, profileFile)
          .then((status) {
        if (status.isSuccess == true) {
          Get.offAll(() => const AccountUnderReviewScreen());
        } else {
          showCustomSnackBar(status.message);
        }
      });
    }
  }
}

/// Shown after a successful serviceman registration.
/// Admin approval is still controlled by the backend/admin panel.
class AccountUnderReviewScreen extends StatelessWidget {
  const AccountUnderReviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 36),
                Icon(
                  Icons.hourglass_top_rounded,
                  size: 88,
                  color: theme.primaryColor,
                ),
                const SizedBox(height: 24),
                const SizedBox.shrink(),
                const SizedBox(height: 24),
                Text(
                  'Registration Successful!',
                  textAlign: TextAlign.center,
                  style: robotoBold.copyWith(fontSize: 22),
                ),
                const SizedBox(height: 12),
                Text(
                  'Your Account Is Under Review',
                  textAlign: TextAlign.center,
                  style: robotoMedium.copyWith(
                    fontSize: 18,
                    color: theme.primaryColor,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Thank you for registering with Suvidha Partner. '
                      'Our admin team is verifying your profile and documents. '
                      'You will be able to log in after your account is approved.\n\n'
                      'Once approved, open the app and log in using the mobile '
                      'number you registered with and the password you created.',
                  textAlign: TextAlign.center,
                  style: robotoRegular.copyWith(
                    fontSize: Dimensions.fontSizeDefault,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Get.offAllNamed(RouteHelper.signIn),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                    child: const Text('Back to Login'),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

