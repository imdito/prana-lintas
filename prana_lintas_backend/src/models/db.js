const Database = require('better-sqlite3');
const path = require('path');
const fs = require('fs');

const dbPath = process.env.DB_PATH || './database/prana_lintas.db';

// Pastikan direktori database ada
const dbDir = path.dirname(dbPath);
if (!fs.existsSync(dbDir)) {
  fs.mkdirSync(dbDir, { recursive: true });
}

// Buka koneksi database
const db = new Database(dbPath, {
  verbose: process.env.NODE_ENV === 'development' ? console.log : null,
});

// Aktifkan WAL mode untuk performa write yang lebih baik
db.pragma('journal_mode = WAL');
db.pragma('foreign_keys = ON');

/**
 * Inisialisasi schema database.
 * Dijalankan sekali saat server startup.
 */
function initializeDatabase() {
  db.exec(`
    CREATE TABLE IF NOT EXISTS sos_events (
      id                    INTEGER PRIMARY KEY AUTOINCREMENT,
      sos_id                TEXT    UNIQUE NOT NULL,
      sender_device_id      TEXT    NOT NULL,
      timestamp_unix        INTEGER NOT NULL,
      latitude              REAL    NOT NULL,
      longitude             REAL    NOT NULL,
      accuracy_meters       REAL,
      altitude_meters       REAL,
      sos_status            TEXT    NOT NULL DEFAULT 'ACTIVE',
      message_code          TEXT    NOT NULL DEFAULT 'SOS_GENERIC',
      hop_count             INTEGER NOT NULL DEFAULT 0,
      battery_level         INTEGER,
      relay_device_id       TEXT,
      relay_timestamp_unix  INTEGER,
      relay_latitude        REAL,
      relay_longitude       REAL,
      ble_rssi              INTEGER,
      raw_payload_json      TEXT,
      created_at            TEXT    NOT NULL DEFAULT (datetime('now'))
    );

    CREATE INDEX IF NOT EXISTS idx_sos_id
      ON sos_events(sos_id);

    CREATE INDEX IF NOT EXISTS idx_created_at
      ON sos_events(created_at);

    CREATE INDEX IF NOT EXISTS idx_sos_status
      ON sos_events(sos_status);
  `);

  console.log('[DB] Schema initialized. Database ready at:', dbPath);
}

module.exports = { db, initializeDatabase };
