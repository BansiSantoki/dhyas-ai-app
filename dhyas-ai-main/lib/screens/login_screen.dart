import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/app_colors.dart';
import '../models/app_models.dart';
import '../services/api_service.dart';
import '../services/firebase_service.dart';
import 'main_nav_screen.dart';

class LoginScreen extends StatefulWidget {
  final ApiService? apiService;
  final PhoneAuthService? phoneAuthService;
  final String? firebaseInitializationError;

  const LoginScreen({
    super.key,
    this.apiService,
    this.phoneAuthService,
    this.firebaseInitializationError,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _mobileController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  late final ApiService _apiService = widget.apiService ?? ApiService();
  late final PhoneAuthService _phoneAuthService =
      widget.phoneAuthService ?? FirebaseService();

  bool _isLoading = false;
  bool _otpSent = false;
  bool _isAuthenticating = false;
  bool _automaticVerificationReceived = false;
  String? _verificationId;
  String? _verifiedVerificationId;
  int? _resendToken;

  @override
  void dispose() {
    _mobileController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _handleSendOtp({bool isResend = false}) async {
    if (_isLoading || _isAuthenticating) return;

    if (widget.firebaseInitializationError case final error?) {
      _showSnack(error);
      return;
    }

    final mobile = normalizeIndianPhoneNumber(_mobileController.text);
    if (!RegExp(r'^\d{10}$').hasMatch(mobile)) {
      _showSnack('Please enter a valid 10-digit mobile number.');
      return;
    }

    FocusScope.of(context).unfocus();
    _mobileController.value = TextEditingValue(
      text: mobile,
      selection: TextSelection.collapsed(offset: mobile.length),
    );

    _automaticVerificationReceived = false;
    _verifiedVerificationId = null;
    setState(() => _isLoading = true);
    await _phoneAuthService.sendOtp(
      mobileNo: mobile,
      resendToken: isResend ? _resendToken : null,
      // Require codeSent and user-entered OTP; do not authenticate from this callback.
      onAutoVerified: (_) {
        _automaticVerificationReceived = true;
      },
      onCodeSent: (verificationId, resendToken) {
        if (!mounted || _isAuthenticating) return;
        setState(() {
          _verificationId = verificationId;
          _resendToken = resendToken;
          _otpSent = true;
          _isLoading = false;
          if (isResend) _otpController.clear();
        });
        _showSnack('OTP sent successfully.');
      },
      onFailed: (message) {
        if (!mounted || _isAuthenticating) return;
        setState(() => _isLoading = false);
        _showSnack(message);
      },
      onTimeout: (verificationId) {
        if (!mounted || _isAuthenticating) return;
        final automaticVerificationOnly =
            _automaticVerificationReceived && !_otpSent;
        setState(() {
          _verificationId = verificationId;
          _isLoading = false;
        });
        if (automaticVerificationOnly) {
          _showSnack(
            'Firebase completed automatic verification, but no SMS code was available for manual entry. No login occurred; request a new OTP.',
          );
        }
      },
    );
  }

  Future<void> _handleVerifyOtp() async {
    if (_isLoading || _isAuthenticating) return;

    final otp = _otpController.text.trim();
    if (otp.length != 6) {
      _showSnack('Please enter the 6-digit OTP.');
      return;
    }

    final verificationId = _verificationId;
    if (verificationId == null || verificationId.isEmpty) {
      _showSnack('Request a new OTP before verifying.');
      return;
    }

    FocusScope.of(context).unfocus();
    final alreadyVerified = _verifiedVerificationId == verificationId;
    await _completePhoneAuthentication(
      () async {
        if (alreadyVerified) return;
        await _phoneAuthService.verifyOtpCode(
          verificationId: verificationId,
          smsCode: otp,
        );
        _verifiedVerificationId = verificationId;
      },
    );
  }

  Future<void> _completePhoneAuthentication(
    Future<void> Function() authenticate,
  ) async {
    if (!mounted || _isAuthenticating) return;
    _isAuthenticating = true;
    final mobile = normalizeIndianPhoneNumber(_mobileController.text);
    setState(() => _isLoading = true);
    try {
      await authenticate();
      final result = await _apiService.fetchCustomerDashboard(
        identifier: mobile,
      );
      if (!mounted) return;
      if (!result.success || result.data == null) {
        setState(() => _isLoading = false);
        _showSnack(result.message);
        return;
      }

      final session = result.data!.customer.toSessionData(identifier: mobile);
      await _apiService.saveSession(session);
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      _navigateToHome(session, dashboard: result.data);
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showSnack(
        'Firebase Auth error [${error.code}]: '
        '${error.message ?? 'Phone authentication failed.'}',
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showSnack('Phone verification failed: $error');
    } finally {
      _isAuthenticating = false;
    }
  }

  Future<void> _handleSkip() async {
    const guestSession = AppSessionData(isGuest: true);
    await _apiService.saveSession(guestSession);
    if (!mounted) return;
    _navigateToHome(guestSession);
  }

  void _navigateToHome(
    AppSessionData session, {
    CustomerDashboardResponse? dashboard,
  }) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => MainNavScreen(
          initialSession: session,
          initialDashboard: dashboard,
          apiService: _apiService,
        ),
      ),
    );
  }

  void _showTermsDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Terms & Conditions',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
        content: const Text(
          'By continuing with DHYAS.Ai, you agree to receive One-Time Password (OTP) authentication alerts on your mobile number and abide by our service usage terms.',
          style: TextStyle(fontSize: 13, color: AppColors.textMedium),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text(
              'OK',
              style: TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      body: SafeArea(
        child: Column(
          children: [
            // ================= TOP HEADER =================
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Welcome',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMedium,
                    ),
                  ),
                  Material(
                    color: AppColors.subHeaderBg,
                    borderRadius: BorderRadius.circular(20),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: _isLoading ? null : _handleSkip,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 9,
                        ),
                        child: Text(
                          'Skip',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ================= MAIN CONTENT =================
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(28, 15, 28, 25),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 10),
                      Center(
                        child: Image.asset(
                          'assets/images/mainlogo.png',
                          height: 200,
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(height: 13),
                      const Center(
                        child: Text(
                          'Connect. Discover. Experience.',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                            color: AppColors.textLight,
                          ),
                        ),
                      ),
                      const SizedBox(height: 45),

                      // ================= LOGIN HEADING =================
                      Text(
                        _otpSent ? 'Verify OTP' : 'Login',
                        style: const TextStyle(
                          fontSize: 29,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        _otpSent
                            ? 'Enter the 6-digit OTP for +91 ${_mobileController.text.trim()}'
                            : 'Enter your mobile number to get started',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                          color: AppColors.textMedium,
                        ),
                      ),

                      const SizedBox(height: 28),

                      // ================= INPUT LABEL =================
                      Padding(
                        padding: const EdgeInsets.only(left: 2, bottom: 10),
                        child: Text(
                          _otpSent ? 'One-Time Password' : 'Mobile Number',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textDark,
                          ),
                        ),
                      ),

                      if (!_otpSent)
                        // ================= MOBILE NUMBER INPUT =================
                        Container(
                          height: 65,
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: AppColors.border,
                              width: 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 12),
                                child: Row(
                                  children: [
                                    Text(
                                      '🇮🇳',
                                      style: TextStyle(fontSize: 21),
                                    ),
                                    SizedBox(width: 7),
                                    Text(
                                      '+91',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textDark,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                width: 1,
                                margin: const EdgeInsets.symmetric(
                                  vertical: 13,
                                ),
                                color: AppColors.border,
                              ),
                              Expanded(
                                child: TextField(
                                  controller: _mobileController,
                                  keyboardType: TextInputType.phone,
                                  maxLength: 12,
                                  onChanged: (value) {
                                    final normalized =
                                        normalizeIndianPhoneNumber(value);
                                    final digits = value.replaceAll(
                                      RegExp(r'\D'),
                                      '',
                                    );
                                    if (digits.length == 12 &&
                                        normalized.length == 10) {
                                      _mobileController.value =
                                          TextEditingValue(
                                            text: normalized,
                                            selection: TextSelection.collapsed(
                                              offset: normalized.length,
                                            ),
                                          );
                                    }
                                  },
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                    LengthLimitingTextInputFormatter(12),
                                  ],
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w400,
                                    color: AppColors.textDark,
                                  ),
                                  decoration: const InputDecoration(
                                    counterText: '',
                                    border: InputBorder.none,
                                    contentPadding: EdgeInsets.fromLTRB(
                                      12,
                                      0,
                                      8,
                                      0,
                                    ),
                                    hintText: 'Enter mobile number',
                                    hintStyle: TextStyle(
                                      fontSize: 14,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        // ================= OTP INPUT =================
                        Container(
                          height: 65,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: AppColors.border,
                              width: 1,
                            ),
                          ),
                          child: Center(
                            child: TextField(
                              controller: _otpController,
                              keyboardType: TextInputType.number,
                              maxLength: 6,
                              textAlign: TextAlign.center,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(6),
                              ],
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 8,
                                color: AppColors.textDark,
                              ),
                              decoration: const InputDecoration(
                                counterText: '',
                                border: InputBorder.none,
                                hintText: '------',
                                hintStyle: TextStyle(
                                  fontSize: 18,
                                  letterSpacing: 8,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ),
                          ),
                        ),

                      const SizedBox(height: 28),

                      // ================= ACTION BUTTON =================
                      Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(16),
                        child: Ink(
                          height: 60,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            gradient: const LinearGradient(
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                              colors: [
                                AppColors.primary,
                                AppColors.primaryGradientEnd,
                              ],
                            ),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: _isLoading
                                ? null
                                : (_otpSent
                                      ? _handleVerifyOtp
                                      : () => _handleSendOtp()),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 15,
                              ),
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  if (_isLoading)
                                    const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: AppColors.white,
                                      ),
                                    )
                                  else
                                    Text(
                                      _otpSent ? 'Verify OTP' : 'Send OTP',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.white,
                                      ),
                                    ),
                                  const Align(
                                    alignment: Alignment.centerRight,
                                    child: Text(
                                      '→',
                                      style: TextStyle(
                                        fontSize: 23,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),

                      if (_otpSent) ...[
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            TextButton(
                              onPressed: _isLoading
                                  ? null
                                  : () {
                                      _otpController.clear();
                                      setState(() {
                                        _otpSent = false;
                                        _verificationId = null;
                                        _verifiedVerificationId = null;
                                        _resendToken = null;
                                      });
                                    },
                              child: const Text(
                                'Change Number',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textMedium,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: _isLoading
                                  ? null
                                  : () => _handleSendOtp(isResend: true),
                              child: const Text(
                                'Resend OTP',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],

                      const SizedBox(height: 23),

                      // ================= INFORMATION =================
                      Column(
                        children: [
                          Text(
                            'We will send you a One-Time Password',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w400,
                              color: AppColors.textLight,
                            ),
                          ),
                          const SizedBox(height: 5),
                          GestureDetector(
                            onTap: _showTermsDialog,
                            child: const Text(
                              'T&C Apply',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // ================= BOTTOM FOOTER =================
            const Padding(
              padding: EdgeInsets.fromLTRB(15, 12, 15, 18),
              child: Column(
                children: [
                  Text(
                    'Powered by DHYAS.Ai',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textLight,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Your digital experience starts here',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w400,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
