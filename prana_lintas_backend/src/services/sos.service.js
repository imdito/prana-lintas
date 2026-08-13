const { db } = require('../models/db');

/**
 * Simpan SOS event baru ke database.
 * Melempar error dengan code 'DUPLICATE' jika sos_id sudah ada.
 */
function insertSosEvent(data) {
  const { originalPayload, relayDeviceId, relayTimestampUnix, relayGps, bleRssi } = data;
  const { sos_id, sender_device_id, timestamp_unix, gps, sos } = originalPayload;

  const stmt = db.prepare(`
    INSERT INTO sos_events (
      sos_id, sender_device_id, timestamp_unix,
      latitude, longitude, accuracy_meters, altitude_meters,
      sos_status, message_code, hop_count, battery_level,
      relay_device_id, relay_timestamp_unix,
      relay_latitude, relay_longitude,
      ble_rssi, raw_payload_json
    ) VALUES (
      @sos_id, @sender_device_id, @timestamp_unix,
      @latitude, @longitude, @accuracy_meters, @altitude_meters,
      @sos_status, @message_code, @hop_count, @battery_level,
      @relay_device_id, @relay_timestamp_unix,
      @relay_latitude, @relay_longitude,
      @ble_rssi, @raw_payload_json
    )
  `);

  try {
    const result = stmt.run({
      sos_id,
      sender_device_id,
      timestamp_unix,
      latitude: gps.latitude,
      longitude: gps.longitude,
      accuracy_meters: gps.accuracy_meters ?? null,
      altitude_meters: gps.altitude_meters ?? null,
      sos_status: sos.status,
      message_code: sos.message_code,
      hop_count: sos.hop_count,
      battery_level: sos.battery_level ?? null,
      relay_device_id: relayDeviceId ?? null,
      relay_timestamp_unix: relayTimestampUnix ?? null,
      relay_latitude: relayGps?.latitude ?? null,
      relay_longitude: relayGps?.longitude ?? null,
      ble_rssi: bleRssi ?? null,
      raw_payload_json: JSON.stringify(originalPayload),
    });
    return result.lastInsertRowid;
  } catch (err) {
    if (err.code === 'SQLITE_CONSTRAINT_UNIQUE') {
      const dupError = new Error('SOS ID already exists');
      dupError.code = 'DUPLICATE';
      throw dupError;
    }
    throw err;
  }
}

/**
 * Ambil semua SOS events dengan pagination.
 */
function getAllSosEvents({ page = 1, limit = 20, status = null } = {}) {
  const offset = (page - 1) * limit;

  let query = `SELECT * FROM sos_events`;
  const params = [];

  if (status) {
    query += ` WHERE sos_status = ?`;
    params.push(status);
  }

  query += ` ORDER BY created_at DESC LIMIT ? OFFSET ?`;
  params.push(limit, offset);

  const events = db.prepare(query).all(...params);
  const total = db.prepare(
    `SELECT COUNT(*) as count FROM sos_events${status ? ' WHERE sos_status = ?' : ''}`
  ).get(...(status ? [status] : [])).count;

  return { events, total, page, limit };
}

/**
 * Ambil satu SOS event berdasarkan sos_id.
 */
function getSosEventById(sosId) {
  return db.prepare('SELECT * FROM sos_events WHERE sos_id = ?').get(sosId);
}

/**
 * Statistik dasar untuk monitoring.
 */
function getStats() {
  const total = db.prepare('SELECT COUNT(*) as count FROM sos_events').get().count;
  const active = db.prepare("SELECT COUNT(*) as count FROM sos_events WHERE sos_status = 'ACTIVE'").get().count;
  const lastEvent = db.prepare('SELECT created_at FROM sos_events ORDER BY created_at DESC LIMIT 1').get();

  return {
    total_sos: total,
    active_sos: active,
    last_received_at: lastEvent?.created_at ?? null,
  };
}

module.exports = { insertSosEvent, getAllSosEvents, getSosEventById, getStats };
