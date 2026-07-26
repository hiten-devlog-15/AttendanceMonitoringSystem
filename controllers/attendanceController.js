'use strict';

const { verifySessionToken } = require('../services/tokenService');
const { getSession, hasStudentScanned, recordAttendance } = require('../services/attendanceStore');
const { isWithinGeofence } = require('../services/geofenceService');

/**
 * POST /api/attendance/scan
 *
 * Accepts a scanned QR token, the student's ID, and the student's current
 * GPS coordinates. Runs the following validation pipeline (in order):
 *
 * 1. Required-field check  — token, studentId, latitude, longitude must be present.
 * 2. JWT verification      — token must be signed and not expired.
 * 3. Session lookup        — sessionId inside the JWT must match a live session.
 * 4. Duplicate scan check  — a student may only mark attendance once per session.
 * 5. Geofence check        — student must be within 50 m of the classroom.
 * 6. Record attendance     — write the record and return it to the client.
 *
 * No existing step has been removed or reordered.
 */
async function scanQR(req, res) {
  const { token, studentId, latitude, longitude } = req.body;

  // ── 1. Required-field validation ──────────────────────────────────────────
  if (!token || !studentId) {
    return res.status(400).json({ success: false, message: 'token and studentId are required' });
  }

  if (latitude === undefined || latitude === null || longitude === undefined || longitude === null) {
    return res.status(400).json({ success: false, message: 'latitude and longitude are required' });
  }

  const studentLat = Number(latitude);
  const studentLng = Number(longitude);

  if (!Number.isFinite(studentLat) || !Number.isFinite(studentLng)) {
    return res.status(400).json({ success: false, message: 'latitude and longitude must be valid numbers' });
  }

  // ── 2. JWT verification ───────────────────────────────────────────────────
  let decoded;
  try {
    decoded = verifySessionToken(token);
  } catch (err) {
    if (err.name === 'TokenExpiredError') {
      return res.status(410).json({ success: false, message: 'QR code has expired' });
    }
    return res.status(401).json({ success: false, message: 'Invalid QR code' });
  }

  // ── 3. Session lookup ─────────────────────────────────────────────────────
  const { sessionId } = decoded;
  const session = getSession(sessionId);

  if (!session) {
    return res.status(404).json({ success: false, message: 'Session not found' });
  }

  // ── 4. Duplicate scan check ───────────────────────────────────────────────
  if (hasStudentScanned(sessionId, studentId)) {
    return res.status(409).json({ success: false, message: 'Attendance already marked for this session' });
  }

  // ── 5. Geofence check ─────────────────────────────────────────────────────
  if (!isWithinGeofence(studentLat, studentLng)) {
    return res.status(403).json({ success: false, message: 'Outside allowed area' });
  }

  // ── 6. Record attendance ──────────────────────────────────────────────────
  const record = recordAttendance({ sessionId, studentId, classId: session.classId });
  return res.status(200).json({ success: true, message: 'Attendance marked', record });
}

module.exports = { scanQR };
