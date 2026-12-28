import 'package:flutter/foundation.dart';

class ApiConfig {
  static const String _envBaseUrl = String.fromEnvironment('BASE_URL', defaultValue: '');

  // Use 127.0.0.1 for Web and Desktop
  // Use 10.0.2.2 for Android Emulator to access host localhost
  static String get baseUrl {
    if (_envBaseUrl.isNotEmpty) {
      return _envBaseUrl;
    }
    if (kReleaseMode) {
      return 'https://api.kaadaikulam.org';
    }
    if (kIsWeb) {
      // If we are running on a local web server in debug mode, use localhost
      if (Uri.base.origin.contains('localhost') || Uri.base.origin.contains('127.0.0.1')) {
        return 'http://localhost:8000';
      }
      // Otherwise, use the live backend URL
      return 'https://api.kaadaikulam.org';
    } else {
      // Backend URL for Mobile Apps (https://api.kaadaikulam.org)
      return 'https://api.kaadaikulam.org';
    }
  }

  // Safe getter for origin that won't crash on mobile apps
  static String get webOrigin {
    if (kIsWeb) {
      return Uri.base.origin;
    }
    return 'https://kaadaikulam.netlify.app';
  }

  // Common endpoints
  static String get login => '$baseUrl/api/login';
  static String get register => '$baseUrl/api/register';
  static String get checkExistence => '$baseUrl/api/check-existence';
  static String get members => '$baseUrl/api/members';
  static String get dashboardStats => '$baseUrl/api/dashboard-stats';
  static String get pendingPayments => '$baseUrl/api/pending-payments';
  static String get eventYears => '$baseUrl/api/events/years';
  static String get eventsByYear => '$baseUrl/api/events/by-year';
  static String get updateApplicationStatus => '$baseUrl/api/update-application-status';
  static String get memberCoordinator => '$baseUrl/api/member-coordinator';
  static String get paymentMembers => '$baseUrl/api/payments/members';
  static String get filterPayments => '$baseUrl/api/payments/filter';
  static String get updateMember => '$baseUrl/api/update-member';
  static String get bulkUploadMembers => '$baseUrl/api/bulk-upload-members';
  static String get bulkUploadPayments => '$baseUrl/api/payments/bulk-upload';
  static String get paymentSummary => '$baseUrl/api/payments/event-summary';
  static String get saveReceipt => '$baseUrl/api/payments/save-receipt';
  static String approveUpdateRequest(int id) => '$baseUrl/api/update-requests/approve/$id';
  static String rejectUpdateRequest(int id) => '$baseUrl/api/update-requests/reject/$id';
  
  static String get getPaymentRequests => '$baseUrl/api/payment-requests';
  static String approvePaymentRequest(int id) => '$baseUrl/api/payment-requests/approve/$id';
  static String rejectPaymentRequest(int id) => '$baseUrl/api/payment-requests/reject/$id';

  // Donations
  static String get submitDonation => '$baseUrl/api/donations/submit';
  static String myDonations(dynamic userId) => '$baseUrl/api/donations/my/$userId';
  static String get donationRequests => '$baseUrl/api/donations/requests';
  static String approveDonation(int id) => '$baseUrl/api/donations/approve/$id';
  static String rejectDonation(int id) => '$baseUrl/api/donations/reject/$id';
  
  static String get sendWhatsappInvitations => '$baseUrl/api/send-whatsapp-invitations';
  static String sendIndividualInvite(String id) => '$baseUrl/api/send-individual-invite/$id';
  static String get toggleMemberDisabledStatus => '$baseUrl/api/toggle-member-disabled-status';
  static String verifyMemberData(dynamic memberId) => '$baseUrl/api/members/$memberId/verify-data';
  static String get updateMemberRole => '$baseUrl/api/update-member-role';
  static String downloadIdCard(dynamic userId) => '$baseUrl/api/download-id-card/$userId?origin=$webOrigin';
  static String get downloadBulkIdCards => '$baseUrl/api/download-bulk-id-cards';

  // Attendance Scanning Module
  static String checkScannerPermission(dynamic userId) => '$baseUrl/api/attendance/check-permission/$userId';
  static String get toggleScannerPermission => '$baseUrl/api/attendance/toggle-permission';
  static String get attendanceScanners => '$baseUrl/api/attendance/scanners';
  static String get attendanceScan => '$baseUrl/api/attendance/scan';
  static String attendanceEvent(dynamic eventId) => '$baseUrl/api/attendance/event/$eventId';
  static String deleteAttendance(dynamic attendanceId) => '$baseUrl/api/attendance/$attendanceId';

  // Community Professionals (Doctors & Lawyers)
  static String get professionals => '$baseUrl/api/professionals';
  static String professional(dynamic id) => '$baseUrl/api/professionals/$id';
}

