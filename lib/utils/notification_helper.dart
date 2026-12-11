import 'package:flutter/material.dart';
import 'package:toastification/toastification.dart';

class NotificationHelper {
  static void showSuccess(BuildContext context, String message) {
    final isMobile = MediaQuery.of(context).size.width < 700;
    toastification.show(
      context: context,
      type: ToastificationType.success,
      style: ToastificationStyle.flatColored,
      title: Text(message, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
      alignment: isMobile ? Alignment.topCenter : Alignment.topRight,
      autoCloseDuration: const Duration(seconds: 3),
      showProgressBar: false,
      dragToClose: true,
      margin: isMobile
          ? const EdgeInsets.symmetric(horizontal: 12, vertical: 8)
          : const EdgeInsets.only(top: 16, right: 16),
    );
  }

  static void showError(BuildContext context, String message) {
    final isMobile = MediaQuery.of(context).size.width < 700;
    toastification.show(
      context: context,
      type: ToastificationType.error,
      style: ToastificationStyle.flatColored,
      title: Text(message, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
      alignment: isMobile ? Alignment.topCenter : Alignment.topRight,
      autoCloseDuration: const Duration(seconds: 4),
      showProgressBar: false,
      dragToClose: true,
      margin: isMobile
          ? const EdgeInsets.symmetric(horizontal: 12, vertical: 8)
          : const EdgeInsets.only(top: 16, right: 16),
    );
  }

  static void showPushNotificationBanner(
    BuildContext context, {
    required String title,
    required String body,
    VoidCallback? onTap,
  }) {
    final isMobile = MediaQuery.of(context).size.width < 700;
    final lowerTitle = title.toLowerCase();

    final ToastificationType toastType;
    final Color accentColor;
    final IconData iconData;
    if (lowerTitle.contains('approv')) {
      toastType = ToastificationType.success;
      accentColor = const Color(0xFF15803D);
      iconData = Icons.check_circle_rounded;
    } else if (lowerTitle.contains('reject')) {
      toastType = ToastificationType.error;
      accentColor = const Color(0xFFB91C1C);
      iconData = Icons.cancel_rounded;
    } else {
      toastType = ToastificationType.info;
      accentColor = const Color(0xFF5D1712);
      iconData = Icons.notifications_active_rounded;
    }

    toastification.show(
      context: context,
      type: toastType,
      style: ToastificationStyle.flat,
      primaryColor: accentColor,
      backgroundColor: Colors.white,
      foregroundColor: const Color(0xFF1E293B),
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: accentColor.withValues(alpha: 0.25), width: 1),
      boxShadow: lowModeShadow,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      icon: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: accentColor.withValues(alpha: 0.12),
          shape: BoxShape.circle,
        ),
        child: Icon(iconData, color: accentColor, size: 18),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 13.5,
          color: Color(0xFF1E293B),
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      description: body.trim().isNotEmpty
          ? Text(
              body.trim(),
              style: const TextStyle(
                fontSize: 12.5,
                color: Color(0xFF475569),
                height: 1.3,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            )
          : null,
      alignment: isMobile ? Alignment.topCenter : Alignment.topRight,
      autoCloseDuration: const Duration(seconds: 4),
      showProgressBar: false,
      dragToClose: true,
      closeButton: const ToastCloseButton(showType: CloseButtonShowType.always),
      callbacks: ToastificationCallbacks(
        onTap: (toastItem) {
          toastification.dismiss(toastItem);
          onTap?.call();
        },
      ),
      margin: isMobile
          ? const EdgeInsets.symmetric(horizontal: 12, vertical: 8)
          : const EdgeInsets.only(top: 16, right: 16),
    );
  }
}
