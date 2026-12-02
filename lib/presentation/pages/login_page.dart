import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/locale_provider.dart';
import '../widgets/custom_phone_field.dart';
import '../../utils/api_config.dart';

import 'admin_dashboard.dart';
import '../widgets/custom_dialog.dart';
import '../widgets/registration_form.dart';
import '../widgets/forgot_password_dialog.dart';
import 'terms_and_conditions_page.dart';
import 'privacy_policy_page.dart';
import '../../services/fcm_service.dart';
import '../../services/session_manager.dart';

class LoginPage extends StatefulWidget {
  final String? redirectMemberId;
  final bool showSessionExpiredMessage;

  const LoginPage({
    super.key,
    this.redirectMemberId,
    this.showSessionExpiredMessage = false,
  });

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _mobileController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isPasswordVisible = false;
  bool _isLoading = false;
  int _selectedMinLength = 10;
  int _selectedMaxLength = 10;
  String _selectedDialCode = '+91';

  @override
  void initState() {
    super.initState();
    if (widget.showSessionExpiredMessage) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final bool isTa = Localizations.localeOf(context).languageCode == 'ta';
        showStatusDialog(
          context,
          title: isTa ? 'அமர்வு காலாவதியானது' : 'Session Expired',
          message: isTa
              ? 'பாதுகாப்பு காரணங்களுக்காக 1 மணி நேரத்திற்குப் பிறகு உங்கள் அமர்வு காலாவதியானது. தயவுசெய்து மீண்டும் உள்நுழையவும்.'
              : 'Your session has expired after 1 hour of inactivity for security reasons. Please log in again.',
          type: DialogType.warning,
        );
      });
    }
  }

  Future<void> _handleLogin() async {
    final mobile = _mobileController.text.trim();
    final password = _passwordController.text.trim();

    if (mobile.isEmpty || password.isEmpty) {
      showStatusDialog(
        context,
        title: 'Fields Required',
        message: 'Please enter your Mobile number and Password to continue.',
        type: DialogType.warning,
      );
      return;
    }

    if (mobile.length < _selectedMinLength || mobile.length > _selectedMaxLength) {
      String digitMsg = _selectedMinLength == _selectedMaxLength 
          ? '$_selectedMinLength-digit' 
          : '$_selectedMinLength to $_selectedMaxLength digit';

      showStatusDialog(
        context,
        title: 'Invalid Number',
        message: 'Please enter a valid $digitMsg Mobile number.',
        type: DialogType.warning,
      );
      return;
    }

    if (password.length < 8) {
      showStatusDialog(
        context,
        title: 'Invalid Password',
        message: 'Password must be at least 8 characters long.',
        type: DialogType.warning,
      );
      return;
    }

    setState(() { _isLoading = true; });

    try {
      // Connect to the local Python FastAPI backend
      // Note: Use http://10.0.2.2:8000/api/login if running on an Android emulator
      final response = await http.post(
        Uri.parse(ApiConfig.login),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'mobile': mobile,
          'password': password,
          'mobile_country_code': _selectedDialCode,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (mounted) {
          if (data['user']['is_first_login'] == true) {
            showStatusDialog(
              context,
              title: 'First Time Login',
              message: 'Welcome! Since this is your first time logging in, please change your password first.',
              type: DialogType.info,
              buttonText: 'Change Password',
              onOk: () {
                _handleFirstLoginOTP(data['user'], mobile);
              },
            );
            return;
          }

          // Save session data with login/activity timestamps
          await SessionManager.saveLoginSession(
            userId: data['user']['id'],
            userName: data['user']['name'] ?? 'User',
            userRole: data['user']['role'] ?? 3,
          );

          // Register device FCM token for push notifications
          FcmService.updateTokenForUser(data['user']['id']);

          Navigator.pushReplacement(
            context, 
            MaterialPageRoute(
              builder: (_) => AdminDashboard(
                showLoginSuccess: true,
                userName: data['user']['name'] ?? 'User',
                userRole: data['user']['role'] ?? 3,
                userId: data['user']['id'],
                initialViewMemberId: widget.redirectMemberId,
              ),
            ),
          );
        }
      } else {
        final bool isTa = isTamilLocale(context);
        String errorMsg = isTa
            ? 'நீங்கள் உள்ளிட்ட அலைபேசி எண் அல்லது கடவுச்சொல் தவறானது.'
            : 'The mobile number or password you entered is incorrect.';
        String dialogTitle = isTa ? 'உள்நுழைவு தோல்வியடைந்தது' : 'Login Failed';
        DialogType dialogType = DialogType.error;
        String? actionUrl;
        String? actionUrlLabel;
        try {
          final data = jsonDecode(response.body);
          if (data['detail'] != null) {
            final rawDetail = data['detail'].toString();
            errorMsg = rawDetail;
            final lower = rawDetail.toLowerCase();
            if (lower.contains('account has been disabled') || lower.contains('disabled')) {
              dialogTitle = isTa ? 'கணக்கு முடக்கப்பட்டுள்ளது' : 'Account Disabled';
              dialogType = DialogType.warning;
              actionUrl = 'https://kaadaikulam.org/contact';
              actionUrlLabel = isTa ? 'தொடர்பு கொள்ள: kaadaikulam.org/contact' : 'Contact: kaadaikulam.org/contact';

              String reason = '';
              String coordInfo = '';
              for (final line in rawDetail.split('\n')) {
                final trimmed = line.trim();
                if (trimmed.startsWith('Reason:')) {
                  reason = trimmed.substring('Reason:'.length).trim();
                } else if (trimmed.startsWith('Coordinator:')) {
                  coordInfo = trimmed.substring('Coordinator:'.length).trim();
                }
              }

              if (isTa) {
                final buf = StringBuffer('உங்கள் உறுப்பினர் கணக்கு முடக்கப்பட்டுள்ளது.');
                if (reason.isNotEmpty) {
                  buf.write('\nகாரணம்: $reason');
                }
                buf.write('\n\nதொடர்பு விவரங்கள்:');
                if (coordInfo.isNotEmpty) {
                  buf.write('\nஒருங்கிணைப்பாளர்: $coordInfo');
                }
                errorMsg = buf.toString();
              } else {
                final buf = StringBuffer('Your member account has been disabled.');
                if (reason.isNotEmpty) {
                  buf.write('\nReason: $reason');
                }
                buf.write('\n\nContact Details:');
                if (coordInfo.isNotEmpty) {
                  buf.write('\nCoordinator: $coordInfo');
                }
                errorMsg = buf.toString();
              }
            } else if (lower.contains('rejected')) {
              dialogTitle = isTa ? 'பதிவு நிராகரிக்கப்பட்டது' : 'Registration Rejected';
              actionUrl = 'https://kaadaikulam.org/contact';
              actionUrlLabel = isTa ? 'தொடர்பு கொள்ள: kaadaikulam.org/contact' : 'kaadaikulam.org/contact';

              if (isTa) {
                String reason = '';
                if (rawDetail.contains('Reason:')) {
                  final parts = rawDetail.split('Reason:');
                  if (parts.length > 1) {
                    reason = parts[1].split('\n')[0].trim();
                  }
                }
                if (reason.toLowerCase().contains('duplicate')) {
                  reason = 'ஏற்கனவே உள்ள உறுப்பினர் அல்லது நகல் விண்ணப்பம்';
                }
                errorMsg = 'உங்கள் உறுப்பினர் பதிவு விண்ணப்பம் நிராகரிக்கப்பட்டது.${reason.isNotEmpty ? '\nகாரணம்: $reason' : ''}\n\nதொடர்பு கொள்ள அல்லது கூடுதல் விவரங்களுக்கு இணையதளத்தைப் பார்வையிடவும்:\nhttps://kaadaikulam.org/contact';
              }
            } else if (lower.contains('pending')) {
              dialogTitle = isTa ? 'கணக்கு சரிபார்ப்பு நிலுவையில் உள்ளது' : 'Account Pending Approval';
              dialogType = DialogType.warning;
              if (isTa) {
                errorMsg = 'உங்கள் கணக்கு தற்போது ஒப்புதலுக்காக நிலுவையில் உள்ளது. நீங்கள் உள்நுழைவதற்கு முன் நிர்வாகி அல்லது ஒருங்கிணைப்பாளர் உங்கள் பதிவை சரிபார்த்து அங்கீகரிக்கும் வரை காத்திருக்கவும்.';
              }
            }
          }
        } catch (_) {}

        showStatusDialog(
          context,
          title: dialogTitle,
          message: errorMsg,
          type: dialogType,
          actionUrl: actionUrl,
          actionUrlLabel: actionUrlLabel,
        );
      }
    } catch (e) {
      showStatusDialog(
        context,
        title: 'Connection Error',
        message: 'Could not connect to the server. Please check your internet or if the backend is running.',
        type: DialogType.error,
      );
    } finally {
      setState(() { _isLoading = false; });
    }
  }

  @override
  void dispose() {
    _mobileController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleFirstLoginOTP(Map<String, dynamic> user, String mobile) async {
    setState(() { _isLoading = true; });
    try {
      final res = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/auth/forgot-password'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'mobile': mobile}),
      );
      
      setState(() { _isLoading = false; });
      
      if (res.statusCode == 200) {
        if (mounted) _showResetPasswordDialog(user, mobile);
      } else {
        String errorMsg = 'Could not send OTP.';
        try {
          final data = jsonDecode(res.body);
          if (data['detail'] != null) errorMsg = data['detail'];
        } catch (_) {}
        if (mounted) {
          showStatusDialog(context, title: 'Verification Error', message: errorMsg, type: DialogType.error);
        }
      }
    } catch (e) {
      setState(() { _isLoading = false; });
      if (mounted) {
        showStatusDialog(context, title: 'Connection Error', message: 'Could not connect to server to send OTP.', type: DialogType.error);
      }
    }
  }

  void _showResetPasswordDialog(Map<String, dynamic> user, String mobile) {
    final TextEditingController otpController = TextEditingController();
    final TextEditingController newPasswordController = TextEditingController();
    final TextEditingController confirmPasswordController = TextEditingController();
    bool isResetting = false;
    String errorMsg = '';
    bool isNewPasswordVisible = false;
    bool isConfirmPasswordVisible = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Text('Set New Password', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF5D1712))),
              content: SizedBox(
                width: 400,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Welcome! Since this is your first time logging in, please set a new password for your account. An OTP has been sent to your registered WhatsApp number and email address.',
                        style: TextStyle(color: Colors.black87),
                      ),
                      const SizedBox(height: 20),
                      TextField(
                        controller: otpController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Enter OTP',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.password),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: newPasswordController,
                        obscureText: !isNewPasswordVisible,
                        decoration: InputDecoration(
                          labelText: 'New Password',
                          border: const OutlineInputBorder(),
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            icon: Icon(isNewPasswordVisible ? Icons.visibility : Icons.visibility_off),
                            onPressed: () {
                              setDialogState(() {
                                isNewPasswordVisible = !isNewPasswordVisible;
                              });
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: confirmPasswordController,
                        obscureText: !isConfirmPasswordVisible,
                        enableInteractiveSelection: false,
                        decoration: InputDecoration(
                          labelText: 'Confirm Password',
                          border: const OutlineInputBorder(),
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            icon: Icon(isConfirmPasswordVisible ? Icons.visibility : Icons.visibility_off),
                            onPressed: () {
                              setDialogState(() {
                                isConfirmPasswordVisible = !isConfirmPasswordVisible;
                              });
                            },
                          ),
                        ),
                      ),
                      if (errorMsg.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(errorMsg, style: const TextStyle(color: Colors.red, fontSize: 13)),
                      ]
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isResetting ? null : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
                ),
                ElevatedButton(
                  onPressed: isResetting ? null : () async {
                    if (otpController.text.trim().isEmpty) {
                      setDialogState(() => errorMsg = 'Please enter the OTP sent to your email.');
                      return;
                    }
                    bool isValidPassword(String p) {
                      if (p.length < 8) return false;
                      if (p.contains(' ')) return false;
                      if (!p.contains(RegExp(r'[A-Z]'))) return false;
                      if (!p.contains(RegExp(r'[a-z]'))) return false;
                      if (!p.contains(RegExp(r'[0-9]'))) return false;
                      if (!p.contains(RegExp(r'[^A-Za-z0-9\s]'))) return false;
                      return true;
                    }

                    if (!isValidPassword(newPasswordController.text)) {
                      setDialogState(() => errorMsg = 'Password must be at least 8 characters long, contain an uppercase letter, a lowercase letter, a number, a special character, and no spaces.');
                      return;
                    }
                    if (newPasswordController.text != confirmPasswordController.text) {
                      setDialogState(() => errorMsg = 'Passwords do not match.');
                      return;
                    }

                    setDialogState(() {
                      isResetting = true;
                      errorMsg = '';
                    });

                    try {
                      final res = await http.post(
                        Uri.parse('${ApiConfig.baseUrl}/api/auth/reset-password'),
                        headers: {'Content-Type': 'application/json'},
                        body: jsonEncode({
                          'mobile': mobile,
                          'otp': otpController.text.trim(),
                          'new_password': newPasswordController.text,
                        }),
                      );

                      if (res.statusCode == 200) {
                        Navigator.pop(dialogContext); // Close dialog
                        
                        // Proceed to login completion
                        if (mounted) {
                          await SessionManager.saveLoginSession(
                            userId: user['id'],
                            userName: user['name'] ?? 'User',
                            userRole: user['role'] ?? 3,
                          );

                          Navigator.pushReplacement(
                            context, 
                            MaterialPageRoute(
                              builder: (_) => AdminDashboard(
                                showLoginSuccess: true,
                                userName: user['name'] ?? 'User',
                                userRole: user['role'] ?? 3,
                                userId: user['id'],
                                initialViewMemberId: widget.redirectMemberId,
                              ),
                            ),
                          );
                        }
                      } else {
                        try {
                          final errData = jsonDecode(res.body);
                          if (errData['detail'] != null) {
                            setDialogState(() => errorMsg = errData['detail']);
                          } else {
                            setDialogState(() => errorMsg = 'Failed to reset password. Please try again.');
                          }
                        } catch (_) {
                          setDialogState(() => errorMsg = 'Failed to reset password. Please try again.');
                        }
                      }
                    } catch (e) {
                      setDialogState(() => errorMsg = 'Connection error. Check your internet.');
                    } finally {
                      if (mounted) {
                        setDialogState(() => isResetting = false);
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5D1712),
                    foregroundColor: Colors.white,
                  ),
                  child: isResetting
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('Save & Continue'),
                ),
              ],
            );
          }
        );
      }
    );
  }

  Widget _buildLanguageSwitcher(BuildContext context) {
    final localeProvider = Provider.of<LocaleProvider>(context);
    final isEnglish = localeProvider.locale.languageCode == 'en';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          localeProvider.setLocale(Locale(isEnglish ? 'ta' : 'en'));
        },
        borderRadius: BorderRadius.circular(20),
        mouseCursor: SystemMouseCursors.click,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.45),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(0.3)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.language, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Text(
                isEnglish ? 'தமிழ்' : 'English',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final size = MediaQuery.of(context).size;
    final isMobile = size.width < 600;

    return Scaffold(
      body: Stack(
        children: [
          // Background Image
          Container(
            width: double.infinity,
            height: double.infinity,
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage('assets/images/Kovil.jpeg'),
                fit: BoxFit.cover,
                alignment: Alignment.center,
              ),
            ),
          ),
          // Dark overlay
          Container(
            width: double.infinity,
            height: double.infinity,
            color: Colors.black.withOpacity(0.25),
          ),
          // Main Content
          SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return SingleChildScrollView(
                        physics: const ClampingScrollPhysics(),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight,
                            minWidth: constraints.maxWidth,
                          ),
                          child: Center(
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: isMobile ? 20 : 40,
                                vertical: 20,
                              ),
                              child: Container(
                        constraints: const BoxConstraints(maxWidth: 420),
                        padding: EdgeInsets.symmetric(
                          horizontal: isMobile ? 24 : 40,
                          vertical: isMobile ? 24 : 32,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(32),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.2),
                            width: 1.5,
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Logo
                            CircleAvatar(
                              radius: isMobile ? 40 : 48,
                              backgroundColor: Colors.transparent,
                              backgroundImage: const AssetImage(
                                'assets/images/poondurai kaadaikulam image.png',
                              ),
                            ),
                            SizedBox(height: isMobile ? 12 : 16),
                            Text(
                              localizations?.appTitle ?? 'Poondurai Kaadai Kulam',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: isMobile ? 20 : 22,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.5,
                              ),
                            ),
                            SizedBox(height: isMobile ? 20 : 24),
                            // Mobile Number Field
                            Container(
                              height: 52,
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.5),
                                borderRadius: BorderRadius.circular(30),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.3),
                                  width: 1,
                                ),
                              ),
                              child: Theme(
                                data: Theme.of(context).copyWith(
                                  inputDecorationTheme: InputDecorationTheme(
                                    filled: false,
                                    fillColor: Colors.transparent,
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    errorBorder: InputBorder.none,
                                    focusedErrorBorder: InputBorder.none,
                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: isMobile ? 20 : 25,
                                      vertical: isMobile ? 15 : 18,
                                    ),
                                    hintStyle: TextStyle(
                                      color: Colors.white,
                                      fontSize: isMobile ? 14 : 16,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                child: CustomPhoneField(
                                  label: '',
                                  controller: _mobileController,
                                  hint: localizations?.mobileNumber ?? 'Mobile Number',
                                  isDarkTheme: true,
                                  showDropdownOnRight: true,
                                  onCountryChanged: (country) {
                                    setState(() {
                                      _selectedMinLength = country.minLength;
                                      _selectedMaxLength = country.maxLength;
                                      _selectedDialCode = '+${country.dialCode}';
                                      _mobileController.clear();
                                      _passwordController.clear();
                                    });
                                  },
                                ),
                              ),
                            ),
                            SizedBox(height: isMobile ? 12 : 16),
                            // Password Field
                            _buildTextField(
                              controller: _passwordController,
                              hint: localizations?.password ?? 'Password',
                              isPassword: true,
                              isPasswordVisible: _isPasswordVisible,
                              onToggleVisibility: () {
                                setState(() {
                                  _isPasswordVisible = !_isPasswordVisible;
                                });
                              },
                              isMobile: isMobile,
                              onSubmitted: (_) {
                                if (!_isLoading) {
                                  _handleLogin();
                                }
                              },
                            ),
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: () {
                                  showDialog(
                                    context: context,
                                    barrierDismissible: false,
                                    builder: (context) => const ForgotPasswordDialog(),
                                  );
                                },
                                style: TextButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                ),
                                child: Text(
                                  localizations?.forgotPassword ?? 'Forgot password?',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(height: isMobile ? 12 : 16),
                            // Login Button
                            SizedBox(
                              width: double.infinity,
                              height: isMobile ? 54 : 58,
                              child: ElevatedButton(
                                onPressed: _isLoading ? null : _handleLogin,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: Colors.black,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(30),
                                  ),
                                  elevation: 2,
                                ),
                                child: _isLoading 
                                  ? const SizedBox(
                                      height: 24,
                                      width: 24,
                                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                    )
                                  : Text(
                                      localizations?.login ?? 'Login',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.8,
                                      ),
                                    ),
                              ),
                            ),
                            SizedBox(height: isMobile ? 16 : 20),
                            // Register Link
                            Wrap(
                              alignment: WrapAlignment.center,
                              children: [
                                Text(
                                  "${localizations?.registerPrompt ?? "Don't have an account?"} ",
                                  style: TextStyle(color: Colors.white, fontSize: 14),
                                ),
                                MouseRegion(
                                  cursor: SystemMouseCursors.click,
                                  child: GestureDetector(
                                    onTap: () {
                                      showDialog(
                                        context: context,
                                        builder: (context) => const RegistrationForm(),
                                      );
                                    },
                                    child: Text(
                                      localizations?.register ?? 'Register',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        decoration: TextDecoration.underline,
                                      ),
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
                        ),
                      );
                    },
                  ),
                ),
                _buildFooter(localizations),
                const SizedBox(height: 16),
              ],
            ),
          ),
          // Language Switcher (placed on top of main content to receive click/touch events)
          Positioned(
            top: 20,
            right: 20,
            child: SafeArea(
              child: _buildLanguageSwitcher(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(AppLocalizations? localizations) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _footerLink(localizations?.termsAndConditions ?? 'Terms & Conditions', isTerms: true),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4.0),
              child: Text('|', style: TextStyle(color: Colors.white70)),
            ),
            _footerLink(localizations?.privacyPolicy ?? 'Privacy Policy', isTerms: false),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          localizations?.copyrightText ?? '© 2026 Poondurai Kaadai Kulam. All rights reserved.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontSize: 12,
            shadows: [
              Shadow(
                blurRadius: 4,
                color: Colors.black45,
                offset: Offset(0, 1),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    IconData? suffixIcon,
    bool isPassword = false,
    bool isPasswordVisible = false,
    VoidCallback? onToggleVisibility,
    bool isMobile = false,
    int? maxLength,
    TextInputType? keyboardType,
    String? prefixText,
    ValueChanged<String>? onSubmitted,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.5),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: Colors.white.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: TextField(
        controller: controller,
        obscureText: isPassword && !isPasswordVisible,
        style: TextStyle(
          color: Colors.white,
          fontSize: isMobile ? 14 : 16,
          fontWeight: FontWeight.w500,
        ),
        cursorColor: Colors.white,
        keyboardType: keyboardType,
        onSubmitted: onSubmitted,
        maxLength: maxLength,
        inputFormatters: maxLength != null ? [FilteringTextInputFormatter.digitsOnly] : null,
        decoration: InputDecoration(
          counterText: "", // Hide character counter
          hintText: hint,
          prefixText: prefixText,
          prefixStyle: TextStyle(
            color: Colors.white,
            fontSize: isMobile ? 14 : 16,
            fontWeight: FontWeight.bold,
          ),
          hintStyle: TextStyle(
            color: Colors.white,
            fontSize: isMobile ? 14 : 16,
            fontWeight: FontWeight.w500,
          ),
          suffixIcon: isPassword
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: Icon(
                        isPasswordVisible ? Icons.visibility : Icons.visibility_off,
                        color: Colors.white,
                        size: isMobile ? 18 : 20,
                      ),
                      onPressed: onToggleVisibility,
                    ),
                    Padding(
                      padding: EdgeInsets.only(right: isMobile ? 12 : 15),
                      child: Icon(Icons.lock, color: Colors.white, size: isMobile ? 20 : 22),
                    ),
                  ],
                )
              : Padding(
                  padding: EdgeInsets.only(right: isMobile ? 12 : 15),
                  child: Icon(suffixIcon, color: Colors.white, size: isMobile ? 20 : 22),
                ),
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(
            horizontal: isMobile ? 20 : 25,
            vertical: isMobile ? 15 : 18,
          ),
        ),
      ),
    );
  }

  Widget _footerLink(String text, {required bool isTerms}) {
    return TextButton(
      onPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => isTerms 
                ? const TermsAndConditionsPage() 
                : const PrivacyPolicyPage(),
          ),
        );
      },
      style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          decoration: TextDecoration.underline,
          decorationColor: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w500,
          shadows: [
            Shadow(
              blurRadius: 4,
              color: Colors.black45,
              offset: Offset(0, 1),
            ),
          ],
        ),
      ),
    );
  }
}
