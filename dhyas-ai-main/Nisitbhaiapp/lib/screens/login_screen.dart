import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart' show PhoneAuthCredential;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/api_config.dart';
import '../config/app_colors.dart';
import '../models/app_models.dart';
import '../services/api_service.dart';
import '../services/firebase_service.dart';
import 'main_nav_screen.dart';

class LoginScreen extends StatefulWidget {
  final ApiService? apiService;

  const LoginScreen({super.key, this.apiService});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _mobileController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  late final ApiService _apiService = widget.apiService ?? ApiService();
  final FirebaseService _firebaseService = FirebaseService();
  final Random _random = Random();

  bool _isLoading = false;
  bool _otpSent = false;
  String? _testOtp;
  String? _verificationId;
  int? _resendToken;

  @override
  void dispose() {
    _mobileController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  void _handleSendOtp({bool isResend = false}) {
    final mobile = _mobileController.text.trim();
    if (mobile.length != 10) {
      _showSnack('Please enter a valid 10-digit mobile number.');
      return;
    }

    FocusScope.of(context).unfocus();

    if (ApiConfig.isPlayStoreTestMobile(mobile)) {
      setState(() {
        _otpSent = true;
        _testOtp = ApiConfig.playStoreTestOtp;
        if (isResend) _otpController.clear();
      });
      _showSnack(
        ApiConfig.otpTestMode
            ? 'Test Mode OTP: ${ApiConfig.playStoreTestOtp}'
            : 'OTP sent to +91 $mobile',
      );
      return;
    }

    if (ApiConfig.otpTestMode) {
      final code = (100000 + _random.nextInt(900000)).toString();
      setState(() {
        _otpSent = true;
        _testOtp = code;
        if (isResend) _otpController.clear();
      });
      _showSnack('Test Mode OTP: $code');
      return;
    }

    _sendFirebaseOtp(mobile, isResend: isResend);
  }

  Future<void> _sendFirebaseOtp(String mobile, {bool isResend = false}) async {
    setState(() => _isLoading = true);
    await _firebaseService.sendOtp(
      mobileNo: mobile,
      resendToken: isResend ? _resendToken : null,
      onAutoVerified: (PhoneAuthCredential credential) async {
        try {
          await _firebaseService.signInWithCredential(credential);
          if (!mounted) return;
          await _completeApiLogin(mobile);
        } catch (_) {
          if (!mounted) return;
          setState(() => _isLoading = false);
          _showSnack('Automatic verification failed. Please enter the OTP.');
        }
      },
      onCodeSent: (String verificationId, int? forceResendingToken) {
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _otpSent = true;
          _verificationId = verificationId;
          _resendToken = forceResendingToken;
          if (isResend) _otpController.clear();
        });
        _showSnack('OTP sent to +91 $mobile');
      },
      onFailed: (String message) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        _showSnack(message);
      },
      onTimeout: (String verificationId) {
        _verificationId = verificationId;
      },
    );
  }

  Future<void> _handleVerifyOtp() async {
    final otp = _otpController.text.trim();
    final mobile = _mobileController.text.trim();
    if (otp.length != 6) {
      _showSnack('Please enter the 6-digit OTP.');
      return;
    }

    final isStaticTestUser = ApiConfig.isPlayStoreTestMobile(mobile);
    if (isStaticTestUser) {
      if (otp != ApiConfig.playStoreTestOtp) {
        _showSnack('Invalid OTP. Please check and try again.');
        return;
      }
    } else if (ApiConfig.otpTestMode) {
      if (otp != _testOtp) {
        _showSnack('Invalid OTP. Please check and try again.');
        return;
      }
    } else {
      if (_verificationId == null) {
        _showSnack('Please request a new OTP first.');
        return;
      }
      FocusScope.of(context).unfocus();
      setState(() => _isLoading = true);
      try {
        await _firebaseService.verifyOtpCode(
          verificationId: _verificationId!,
          smsCode: otp,
        );
      } catch (_) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        _showSnack('Invalid OTP. Please check and try again.');
        return;
      }
    }

    await _completeApiLogin(mobile);
  }

  Future<void> _completeApiLogin(String mobile) async {
    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    final result = await _apiService.login(mobileNo: mobile);

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result.success && result.data != null) {
      await _apiService.saveSession(result.data!);
      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      _navigateToHome(result.data!);
    } else {
      _showSnack(result.message);
    }
  }

  Future<void> _handleSkip() async {
    const guestSession = AppSessionData(isGuest: true);
    await _apiService.saveSession(guestSession);
    if (!mounted) return;
    _navigateToHome(guestSession);
  }

  void _navigateToHome(AppSessionData session) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => MainNavScreen(
          initialSession: session,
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
                        padding:
                            EdgeInsets.symmetric(horizontal: 20, vertical: 9),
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

                      if (_otpSent && ApiConfig.otpTestMode && _testOtp != null)
                        Container(
                          margin: const EdgeInsets.only(top: 14),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.subHeaderBg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.info_outline,
                                size: 18,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Test Mode OTP: $_testOtp',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primaryDark,
                                  ),
                                ),
                              ),
                              GestureDetector(
                                onTap: () {
                                  _otpController.text = _testOtp!;
                                },
                                child: const Text(
                                  'Auto-fill',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ],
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
                            border:
                                Border.all(color: AppColors.border, width: 1),
                          ),
                          child: Row(
                            children: [
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 12),
                                child: Row(
                                  children: [
                                    Text('🇮🇳',
                                        style: TextStyle(fontSize: 21)),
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
                                margin:
                                    const EdgeInsets.symmetric(vertical: 13),
                                color: AppColors.border,
                              ),
                              Expanded(
                                child: TextField(
                                  controller: _mobileController,
                                  keyboardType: TextInputType.phone,
                                  maxLength: 10,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                    LengthLimitingTextInputFormatter(10),
                                  ],
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w400,
                                    color: AppColors.textDark,
                                  ),
                                  decoration: const InputDecoration(
                                    counterText: '',
                                    border: InputBorder.none,
                                    contentPadding:
                                        EdgeInsets.fromLTRB(12, 0, 8, 0),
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
                            border:
                                Border.all(color: AppColors.border, width: 1),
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
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 15),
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
                                        _testOtp = null;
                                        _verificationId = null;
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
                            ApiConfig.otpTestMode
                                ? 'Test Mode enabled: 6-digit OTP is generated in-app'
                                : 'We will send you a One-Time Password',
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
