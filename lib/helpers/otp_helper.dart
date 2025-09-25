import 'package:flutter/material.dart';
import 'package:sendotp_flutter_sdk/sendotp_flutter_sdk.dart';

class OtpHelper {
  String widgetId;
  String tokenAuth;
  OtpHelper({required this.widgetId, required this.tokenAuth}) {
    // Initialize SDK once when helper is created
    OTPWidget.initializeWidget(widgetId, tokenAuth);
    debugPrint("OTP Widget initialized with $widgetId");
  }

  Future<Map<String, dynamic>?> sendOTP({
    required String identifier,
    required BuildContext context,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    if (identifier.trim().isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text("Enter a valid mobile/email")),
      );
      return null;
    }

    final payload = {'identifier': identifier.trim()};
    final response = await OTPWidget.sendOTP(payload);
    debugPrint("Send OTP => $response");

    if (response != null && response['type'] == 'success') {
      if (response.containsKey('access-token')) {
        messenger.showSnackBar(
          const SnackBar(content: Text("Number already verified!")),
        );
      } else {
        messenger.showSnackBar(const SnackBar(content: Text("OTP Sent!")));
      }
    } else {
      messenger.showSnackBar(
        const SnackBar(content: Text("Failed to send OTP")),
      );
    }
    return response;
  }

  Future<Map<String, dynamic>?> verifyOTP({
    required String reqId,
    required String otp,
    required BuildContext context,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    if (otp.trim().isEmpty) {
      messenger.showSnackBar(const SnackBar(content: Text("Enter OTP")));
      return null;
    }

    final payload = {'reqId': reqId, 'otp': otp.trim()};
    final response = await OTPWidget.verifyOTP(payload);
    debugPrint("Verify OTP => $response");

    if (response != null && response['type'] == 'success') {
      messenger.showSnackBar(const SnackBar(content: Text("OTP Verified!")));
    } else {
      messenger.showSnackBar(
        const SnackBar(content: Text("OTP Verification Failed")),
      );
    }
    return response;
  }

  Future<Map<String, dynamic>?> resendOTP({
    required String reqId,
    required BuildContext context,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    final payload = {'reqId': reqId};
    final response = await OTPWidget.retryOTP(payload);
    debugPrint("Resend OTP => $response");

    if (response != null && response['type'] == 'success') {
      messenger.showSnackBar(const SnackBar(content: Text("OTP Resent!")));
    } else {
      messenger.showSnackBar(
        const SnackBar(content: Text("Failed to resend OTP")),
      );
    }
    return response;
  }
}
