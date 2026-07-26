'use strict';

// ─────────────────────────────────────────────────────────────────────────────
// Classroom geofence constants
// ─────────────────────────────────────────────────────────────────────────────

/** Fixed latitude of the classroom. Replace with a DB lookup in a later phase. */
const CLASSROOM_LAT = 19.045300;

/** Fixed longitude of the classroom. Replace with a DB lookup in a later phase. */
const CLASSROOM_LNG = 72.889800;

/** Maximum distance (in metres) a student may be from the classroom. */
const ALLOWED_RADIUS_METERS = 50;

// ─────────────────────────────────────────────────────────────────────────────
// Haversine distance formula
// ─────────────────────────────────────────────────────────────────────────────

/**
 * Calculates the great-circle distance between two points on Earth using the
 * Haversine formula.
 *
 * The Haversine formula accounts for Earth's spherical shape by computing the
 * central angle between two lat/lng pairs and multiplying by Earth's radius.
 * It is accurate to within ~0.3 % for distances relevant to geofencing.
 *
 * Formula:
 *   a = sin²(Δlat/2) + cos(lat1) · cos(lat2) · sin²(Δlng/2)
 *   c = 2 · atan2(√a, √(1−a))
 *   d = R · c
 *
 * where R = 6,371,000 metres (mean Earth radius).
 *
 * @param {number} lat1 - Latitude of point 1 in decimal degrees.
 * @param {number} lon1 - Longitude of point 1 in decimal degrees.
 * @param {number} lat2 - Latitude of point 2 in decimal degrees.
 * @param {number} lon2 - Longitude of point 2 in decimal degrees.
 * @returns {number} Distance between the two points in metres.
 */
function haversineDistance(lat1, lon1, lat2, lon2) {
  const R = 6_371_000; // Earth's mean radius in metres

  // Convert degrees to radians
  const toRad = (deg) => (deg * Math.PI) / 180;

  const dLat = toRad(lat2 - lat1);
  const dLon = toRad(lon2 - lon1);

  const a =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(toRad(lat1)) * Math.cos(toRad(lat2)) * Math.sin(dLon / 2) ** 2;

  const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));

  return R * c; // distance in metres
}

// ─────────────────────────────────────────────────────────────────────────────
// Public API
// ─────────────────────────────────────────────────────────────────────────────

/**
 * Returns `true` if the student's coordinates are within [ALLOWED_RADIUS_METERS]
 * of the classroom; `false` otherwise.
 *
 * Keeping the classroom coordinates inside this service means the controller
 * never needs to know about them — a single change here updates every endpoint
 * that calls this function.
 *
 * @param {number} studentLat - Student's latitude in decimal degrees.
 * @param {number} studentLng - Student's longitude in decimal degrees.
 * @returns {boolean} Whether the student is inside the geofence.
 */
function isWithinGeofence(studentLat, studentLng) {
  const distance = haversineDistance(
    CLASSROOM_LAT,
    CLASSROOM_LNG,
    studentLat,
    studentLng
  );
  return distance <= ALLOWED_RADIUS_METERS;
}

module.exports = { haversineDistance, isWithinGeofence, ALLOWED_RADIUS_METERS };
