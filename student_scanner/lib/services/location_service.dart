import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Enums
// ─────────────────────────────────────────────────────────────────────────────

/// Enumerates all distinct outcomes of a location request.
///
/// Used by [LocationResult] so callers can pattern-match without parsing
/// free-form error strings.
enum LocationFailureReason {
  /// The user tapped "Deny" on the system permission dialog.
  permissionDenied,

  /// The user tapped "Don't ask again" — the app must direct them to Settings.
  permissionDeniedForever,

  /// The device GPS / location services are switched off.
  serviceDisabled,

  /// A timeout or other unexpected error occurred while fetching the position.
  timeout,
}

// ─────────────────────────────────────────────────────────────────────────────
// Result wrapper
// ─────────────────────────────────────────────────────────────────────────────

/// Typed result returned by [LocationService.getCurrentLocation].
///
/// [success]    — `true` when a position was obtained.
/// [position]   — non-null only when [success] is `true`.
/// [failure]    — non-null only when [success] is `false`; describes the cause.
/// [message]    — human-readable description suitable for display in a dialog.
class LocationResult {
  final bool success;
  final Position? position;
  final LocationFailureReason? failure;
  final String message;

  const LocationResult._({
    required this.success,
    this.position,
    this.failure,
    required this.message,
  });

  /// Constructs a successful result carrying the device [Position].
  factory LocationResult.ok(Position position) {
    return LocationResult._(
      success: true,
      position: position,
      message: 'Location obtained successfully.',
    );
  }

  /// Constructs a failure result with a specific [reason] and [message].
  factory LocationResult.error({
    required LocationFailureReason reason,
    required String message,
  }) {
    return LocationResult._(
      success: false,
      failure: reason,
      message: message,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Service
// ─────────────────────────────────────────────────────────────────────────────

/// Handles all location-related operations for the attendance system.
///
/// Responsibilities:
/// 1. Check whether location services are enabled on the device.
/// 2. Check the current permission status via [permission_handler].
/// 3. Request location permission if not yet granted.
/// 4. Fetch the device current [Position] with high accuracy.
/// 5. Map every failure mode to a typed [LocationResult] — this method
///    never throws; all errors are surfaced as structured results.
///
/// Architecture note:
/// This is a static-only class (same pattern as [AttendanceService]) so no
/// dependency injection or instantiation is needed — callers simply call
/// [LocationService.getCurrentLocation()].
class LocationService {
  LocationService._(); // Static-only — prevent instantiation.

  /// Geolocator location settings for a high-accuracy single fix.
  static const LocationSettings _locationSettings = LocationSettings(
    accuracy: LocationAccuracy.high,
    timeLimit: Duration(seconds: 15),
  );

  /// Requests location permission (if needed) and returns the current device
  /// position, or a structured failure result.
  ///
  /// Flow:
  /// 1. If location services are disabled -> return [LocationFailureReason.serviceDisabled].
  /// 2. If permission is [PermissionStatus.permanentlyDenied] -> return
  ///    [LocationFailureReason.permissionDeniedForever] (must open Settings).
  /// 3. If permission is [PermissionStatus.denied] -> request it.
  ///    - Still denied after dialog -> [LocationFailureReason.permissionDenied].
  ///    - Denied forever after dialog -> [LocationFailureReason.permissionDeniedForever].
  /// 4. Permission granted -> call [Geolocator.getCurrentPosition].
  ///    - Success -> [LocationResult.ok] with lat/lng printed via [debugPrint].
  ///    - Timeout or error -> [LocationFailureReason.timeout].
  static Future<LocationResult> getCurrentLocation() async {
    // -- 1. Check whether GPS / location services are enabled ----------------
    final bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return LocationResult.error(
        reason: LocationFailureReason.serviceDisabled,
        message:
            'Location services are disabled on your device. '
            'Please enable GPS in your device settings and try again.',
      );
    }

    // -- 2. Check existing permission status ---------------------------------
    PermissionStatus status = await Permission.locationWhenInUse.status;

    // -- 3. Request if not yet granted ---------------------------------------
    if (status.isDenied) {
      status = await Permission.locationWhenInUse.request();
    }

    if (status.isPermanentlyDenied) {
      return LocationResult.error(
        reason: LocationFailureReason.permissionDeniedForever,
        message:
            'Location permission has been permanently denied. '
            'Please open app Settings and grant location access to mark attendance.',
      );
    }

    if (status.isDenied) {
      return LocationResult.error(
        reason: LocationFailureReason.permissionDenied,
        message:
            'Location permission is required to verify you are '
            'within the attendance zone. Please allow location access and try again.',
      );
    }

    // -- 4. Permission granted — fetch the position --------------------------
    try {
      final Position position = await Geolocator.getCurrentPosition(
        locationSettings: _locationSettings,
      );

      // Phase 4.1: print coordinates to debug console only.
      // The backend will be updated in a later phase to accept these values.
      debugPrint(
        '[LocationService] Latitude: ${position.latitude}, '
        'Longitude: ${position.longitude}',
      );

      return LocationResult.ok(position);
    } on LocationServiceDisabledException {
      // GPS was switched off between our check and the fetch — race condition.
      return LocationResult.error(
        reason: LocationFailureReason.serviceDisabled,
        message:
            'Location services were disabled during the request. '
            'Please enable GPS and try again.',
      );
    } catch (_) {
      // Catches TimeoutException (from timeLimit), PermissionDeniedException,
      // and any other platform-level errors.
      return LocationResult.error(
        reason: LocationFailureReason.timeout,
        message:
            'Could not obtain your location. '
            'Please ensure GPS is active and try again.',
      );
    }
  }
}
