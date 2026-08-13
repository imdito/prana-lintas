const { insertSosEvent, getAllSosEvents, getSosEventById, getStats } = require('../services/sos.service');

/**
 * POST /api/v1/sos
 * Menerima payload SOS dari HP B (relay) dan menyimpan ke database.
 */
async function createSosEvent(req, res, next) {
  try {
    const body = req.validatedBody;

    const recordId = insertSosEvent({
      originalPayload: body.original_payload,
      relayDeviceId: body.relay_device_id,
      relayTimestampUnix: body.relay_timestamp_unix,
      relayGps: body.relay_gps,
      bleRssi: body.ble_signal_strength_dbm,
    });

    console.log(
      `[SOS] Received: ${body.original_payload.sos_id} | ` +
      `Relay: ${body.relay_device_id ?? 'N/A'} | ` +
      `GPS: ${body.original_payload.gps.latitude}, ${body.original_payload.gps.longitude}`
    );

    return res.status(201).json({
      success: true,
      message: 'SOS payload berhasil diterima dan disimpan.',
      data: {
        sos_id: body.original_payload.sos_id,
        db_record_id: recordId,
        received_at_server: new Date().toISOString(),
      },
    });
  } catch (err) {
    if (err.code === 'DUPLICATE') {
      return res.status(409).json({
        success: false,
        error: 'DUPLICATE_SOS_ID',
        message: `SOS ID "${req.validatedBody?.original_payload?.sos_id}" sudah ada di database.`,
      });
    }
    return next(err);
  }
}

/**
 * GET /api/v1/sos
 * Mengambil daftar semua SOS events (dengan pagination dan filter status).
 */
function listSosEvents(req, res, next) {
  try {
    const page = Math.max(1, parseInt(req.query.page) || 1);
    const limit = Math.min(100, Math.max(1, parseInt(req.query.limit) || 20));
    const status = req.query.status || null;

    const result = getAllSosEvents({ page, limit, status });

    return res.status(200).json({
      success: true,
      data: result.events,
      pagination: {
        total: result.total,
        page: result.page,
        limit: result.limit,
        total_pages: Math.ceil(result.total / result.limit),
      },
    });
  } catch (err) {
    return next(err);
  }
}

/**
 * GET /api/v1/sos/:sosId
 * Mengambil detail satu SOS event berdasarkan sos_id.
 */
function getSosEvent(req, res, next) {
  try {
    const { sosId } = req.params;
    const event = getSosEventById(sosId);

    if (!event) {
      return res.status(404).json({
        success: false,
        error: 'NOT_FOUND',
        message: `SOS event dengan ID "${sosId}" tidak ditemukan.`,
      });
    }

    return res.status(200).json({
      success: true,
      data: event,
    });
  } catch (err) {
    return next(err);
  }
}

/**
 * GET /api/v1/stats
 * Statistik untuk monitoring field test.
 */
function getStatsHandler(req, res, next) {
  try {
    const stats = getStats();
    return res.status(200).json({
      success: true,
      data: {
        ...stats,
        uptime_seconds: Math.floor(process.uptime()),
        server_time: new Date().toISOString(),
      },
    });
  } catch (err) {
    return next(err);
  }
}

module.exports = { createSosEvent, listSosEvents, getSosEvent, getStatsHandler };
