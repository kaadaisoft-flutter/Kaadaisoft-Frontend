import 'package:provider/provider.dart';
import '../../providers/locale_provider.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../utils/api_config.dart';
import '../../l10n/app_localizations.dart';
import 'custom_dialog.dart';
import 'custom_phone_field.dart';

class ForgotPasswordDialog extends StatefulWidget {
  const ForgotPasswordDialog({super.key});

  @override
  State<ForgotPasswordDialog> createState() => _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends State<ForgotPasswordDialog> {
  int _step = 1;
  bool _isLoading = false;
  
  final _mobileController = TextEditingController();
  final _otpController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _isPasswordVisible = false;
  bool _isConfirmPasswordVisible = false;
  int _selectedMinLength = 10;
  int _selectedMaxLength = 10;

  @override
  void dispose() {
    _mobileController.dispose();
    _otpController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _requestOTP() async {
    final mobile = _mobileController.text.trim();
    if (mobile.length < _selectedMinLength || mobile.length > _selectedMaxLength) {
      String digitMsg = _selectedMinLength == _selectedMaxLength 
          ? '$_selectedMinLength-digit' 
          : '$_selectedMinLength to $_selectedMaxLength digit';
      showStatusDialog(context, title: 'Invalid Input', message: 'Please enter a valid $digitMsg mobile number.', type: DialogType.warning);
      return;
    }

    setState(() => _isLoading = true);
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/auth/forgot-password'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'mobile': mobile}),
      );
      
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        setState(() {
          _step = 2;
          _isLoading = false;
        });
        if (mounted) {
          showStatusDialog(context, title: 'OTP Sent', message: data['message'] ?? 'Check your email for the OTP.', type: DialogType.success, autoDismiss: false);
        }
      } else {
        setState(() => _isLoading = false);
        if (mounted) {
          final isTa = isTamilLocale(context);
          final detailMsg = (data['detail'] ?? 'Failed to request OTP.').toString();
          final isRej = detailMsg.toLowerCase().contains('rejected');
          final isDis = detailMsg.toLowerCase().contains('account has been disabled') || detailMsg.toLowerCase().contains('disabled');
          
          String title = isTa ? 'பிழை' : 'Error';
          String displayMsg = detailMsg;
          String? actionUrl;
          String? actionUrlLabel;

          if (isDis) {
            title = isTa ? 'கணக்கு முடக்கப்பட்டுள்ளது' : 'Account Disabled';
            actionUrl = 'https://kaadaikulam.org/contact';
            actionUrlLabel = isTa ? 'தொடர்பு கொள்ள: kaadaikulam.org/contact' : 'Contact: kaadaikulam.org/contact';

            String reason = '';
            String coordInfo = '';
            for (final line in detailMsg.split('\n')) {
              final trimmed = line.trim();
              if (trimmed.startsWith('Reason:')) {
                reason = trimmed.substring('Reason:'.length).trim();
              } else if (trimmed.startsWith('Coordinator:')) {
                coordInfo = trimmed.substring('Coordinator:'.length).trim();
              }
            }

            if (isTa) {
              final buf = StringBuffer('உங்கள் உறுப்பினர் கணக்கு முடக்கப்பட்டுள்ளது.');
              if (reason.isNotEmpty) buf.write('\nகாரணம்: $reason');
              buf.write('\n\nதொடர்பு விவரங்கள்:');
              if (coordInfo.isNotEmpty) buf.write('\nஒருங்கிணைப்பாளர்: $coordInfo');
              displayMsg = buf.toString();
            } else {
              final buf = StringBuffer('Your member account has been disabled.');
              if (reason.isNotEmpty) buf.write('\nReason: $reason');
              buf.write('\n\nContact Details:');
              if (coordInfo.isNotEmpty) buf.write('\nCoordinator: $coordInfo');
              displayMsg = buf.toString();
            }
          } else if (isRej) {
            title = isTa ? 'பதிவு நிராகரிக்கப்பட்டது' : 'Registration Rejected';
            actionUrl = 'https://kaadaikulam.org/contact';
            actionUrlLabel = isTa ? 'தொடர்பு கொள்ள: kaadaikulam.org/contact' : 'kaadaikulam.org/contact';
            if (isTa) {
              String reason = '';
              if (detailMsg.contains('Reason:')) {
                final parts = detailMsg.split('Reason:');
                if (parts.length > 1) {
                  reason = parts[1].split('\n')[0].trim();
                }
              }
              if (reason.toLowerCase().contains('duplicate')) {
                reason = 'ஏற்கனவே உள்ள உறுப்பினர் அல்லது நகல் விண்ணப்பம்';
              }
              displayMsg = 'உங்கள் உறுப்பினர் பதிவு விண்ணப்பம் நிராகரிக்கப்பட்டது.${reason.isNotEmpty ? '\nகாரணம்: $reason' : ''}\n\nதொடர்பு கொள்ள அல்லது கூடுதல் விவரங்களுக்கு இணையதளத்தைப் பார்வையிடவும்:\nhttps://kaadaikulam.org/contact';
            }
          } else if (detailMsg.toLowerCase().contains('pending')) {
            title = isTa ? 'கணக்கு சரிபார்ப்பு நிலுவையில் உள்ளது' : 'Account Pending Approval';
            if (isTa) {
              displayMsg = 'உங்கள் கணக்கு தற்போது ஒப்புதலுக்காக நிலுவையில் உள்ளது. கடவுச்சொல்லை மீட்டமைக்க முன் நிர்வாகி அல்லது ஒருங்கிணைப்பாளர் உங்கள் பதிவை சரிபார்த்து அங்கீகரிக்கும் வரை காத்திருக்கவும்.';
            }
          }

          showStatusDialog(
            context,
            title: title,
            message: displayMsg,
            type: DialogType.error,
            actionUrl: actionUrl,
            actionUrlLabel: actionUrlLabel,
          );
        }
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        showStatusDialog(context, title: 'Connection Error', message: 'Could not connect to the server.', type: DialogType.error);
      }
    }
  }

  Future<void> _resetPassword() async {
    final mobile = _mobileController.text.trim();
    final otp = _otpController.text.trim();
    final newPassword = _newPasswordController.text.trim();
    final confirmPassword = _confirmPasswordController.text.trim();

    if (otp.length != 6) {
      showStatusDialog(context, title: 'Invalid OTP', message: 'Please enter a valid 6-digit OTP.', type: DialogType.warning);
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

    if (newPassword.isEmpty) {
      showStatusDialog(context, title: 'Validation Error', message: 'New Password is required.', type: DialogType.warning);
      return;
    }

    if (!isValidPassword(newPassword)) {
      showStatusDialog(
        context, 
        title: 'Invalid Password', 
        message: 'Password must be at least 8 characters long, contain an uppercase letter, a lowercase letter, a number, a special character, and no spaces.', 
        type: DialogType.warning
      );
      return;
    }
    if (newPassword != confirmPassword) {
      showStatusDialog(context, title: 'Password Mismatch', message: 'Passwords do not match.', type: DialogType.warning);
      return;
    }

    setState(() => _isLoading = true);
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/auth/reset-password'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'mobile': mobile,
          'otp': otp,
          'new_password': newPassword
        }),
      );
      
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        if (mounted) {
          Navigator.of(context).pop();
          showStatusDialog(context, title: 'Success', message: 'Your password has been reset successfully. You can now login.', type: DialogType.success);
        }
      } else {
        setState(() => _isLoading = false);
        if (mounted) {
          showStatusDialog(context, title: 'Error', message: data['detail'] ?? 'Failed to reset password.', type: DialogType.error);
        }
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        showStatusDialog(context, title: 'Connection Error', message: 'Could not connect to the server.', type: DialogType.error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      elevation: 5,
      backgroundColor: Colors.white,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 400),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    _step == 1 
                        ? (localizations?.forgotPasswordTitle ?? 'Forgot Password') 
                        : (localizations?.resetPasswordTitle ?? 'Reset Password'),
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF2D1B18)),
                  ),
                ),
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: const Icon(Icons.close, color: Colors.grey),
                  onPressed: () => Navigator.of(context).pop(),
                )
              ],
            ),
            const SizedBox(height: 16),
            if (_step == 1) ...[
              Text(
                localizations?.forgotPasswordInstruction ?? 'Enter your registered mobile number. We will send an OTP to your WhatsApp number and email address.',
                style: const TextStyle(color: Colors.black87, fontSize: 14),
              ),
              const SizedBox(height: 20),
              CustomPhoneField(
                label: '',
                hint: localizations?.mobileNumber ?? 'Mobile Number',
                controller: _mobileController,
                onCountryChanged: (country) {
                  setState(() {
                    _selectedMinLength = country.minLength;
                    _selectedMaxLength = country.maxLength;
                  });
                },
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _requestOTP,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5D1712),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: _isLoading 
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Text(localizations?.sendOtp ?? 'Send OTP', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ] else ...[
              Text(
                localizations?.resetPasswordInstruction ?? 'Please enter the 6-digit OTP sent to your WhatsApp/Email and your new password.',
                style: const TextStyle(color: Colors.black87, fontSize: 14),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _otpController,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: InputDecoration(
                  labelText: localizations?.otpHint ?? 'OTP',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  prefixIcon: const Icon(Icons.password),
                  counterText: "",
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _newPasswordController,
                obscureText: !_isPasswordVisible,
                decoration: InputDecoration(
                  labelText: localizations?.newPasswordHint ?? 'New Password',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  prefixIcon: const Icon(Icons.lock),
                  suffixIcon: IconButton(
                    icon: Icon(_isPasswordVisible ? Icons.visibility : Icons.visibility_off),
                    onPressed: () => setState(() => _isPasswordVisible = !_isPasswordVisible),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _confirmPasswordController,
                obscureText: !_isConfirmPasswordVisible,
                decoration: InputDecoration(
                  labelText: 'Confirm Password',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(_isConfirmPasswordVisible ? Icons.visibility : Icons.visibility_off),
                    onPressed: () => setState(() => _isConfirmPasswordVisible = !_isConfirmPasswordVisible),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _resetPassword,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5D1712),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: _isLoading 
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Text(localizations?.resetPasswordButton ?? 'Reset Password', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
