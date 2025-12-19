import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:math';
import 'constants.dart';

class Helpers {
  /// Format date to readable string
  static String formatDate(DateTime date) {
    return DateFormat(AppConstants.dateFormat, 'id_ID').format(date);
  }

  /// Format time to readable string
  static String formatTime(DateTime time) {
    return DateFormat(AppConstants.timeFormat).format(time);
  }

  /// Format datetime to readable string
  static String formatDateTime(DateTime dateTime) {
    return DateFormat(AppConstants.dateTimeFormat, 'id_ID').format(dateTime);
  }

  /// Check if time is late based on threshold
  static bool isLate(DateTime clockInTime) {
    final workStart = TimeOfDay(
      hour: int.parse(AppConstants.workStartTime.split(':')[0]),
      minute: int.parse(AppConstants.workStartTime.split(':')[1]),
    );

    final clockIn = TimeOfDay.fromDateTime(clockInTime);

    final startMinutes = workStart.hour * 60 + workStart.minute;
    final clockInMinutes = clockIn.hour * 60 + clockIn.minute;
    final diff = clockInMinutes - startMinutes;

    return diff > AppConstants.lateThresholdMinutes;
  }

  /// Calculate distance between two GPS coordinates using Haversine formula
  static double calculateDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const p = 0.017453292519943295;
    final a = 0.5 -
        cos((lat2 - lat1) * p) / 2 +
        cos(lat1 * p) *
            cos(lat2 * p) *
            (1 - cos((lon2 - lon1) * p)) /
            2;

    return 12742 * asin(sqrt(a)) * 1000; // in meters
  }

  /// Check if location is within valid radius of office
  static bool isWithinValidRadius(double userLat, double userLon) {
    final distance = calculateDistance(
      userLat,
      userLon,
      AppConstants.officeLatitude,
      AppConstants.officeLongitude,
    );
    return distance <= AppConstants.validRadiusMeters;
  }

  /// Get status color based on attendance status
  static Color getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'hadir':
      case 'success':
      case 'approved':
        return const Color(0xFF4CAF50);
      case 'izin':
      case 'pending':
        return const Color(0xFFFFA726);
      case 'alpha':
      case 'rejected':
        return const Color(0xFFEF5350);
      case 'terlambat':
        return const Color(0xFFFF9800);
      default:
        return Colors.grey;
    }
  }

  /// Show snackbar message
  static void showSnackBar(
    BuildContext context,
    String message, {
    bool isError = false,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : const Color(0xFF2E7D32),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  /// Show loading dialog
  static void showLoadingDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(),
      ),
    );
  }

  /// Generate greeting based on time of day
  static String getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return 'Selamat Pagi';
    } else if (hour < 15) {
      return 'Selamat Siang';
    } else if (hour < 18) {
      return 'Selamat Sore';
    } else {
      return 'Selamat Malam';
    }
  }

  /// Get month name in Indonesian
  static String getMonthName(int month) {
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return months[month - 1];
  }
}
