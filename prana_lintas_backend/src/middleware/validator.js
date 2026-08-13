const Joi = require('joi');

// Schema validasi untuk GPS data
const gpsSchema = Joi.object({
  latitude: Joi.number().min(-90).max(90).required(),
  longitude: Joi.number().min(-180).max(180).required(),
  accuracy_meters: Joi.number().positive().optional(),
  altitude_meters: Joi.number().optional(),
});

// Schema validasi untuk SOS data
const sosDataSchema = Joi.object({
  status: Joi.string().valid('ACTIVE', 'RESOLVED', 'EXPIRED').required(),
  message_code: Joi.string()
    .valid('SOS_GENERIC', 'SOS_INJURED', 'SOS_TRAPPED', 'SOS_FLOOD')
    .required(),
  hop_count: Joi.number().integer().min(0).max(20).required(),
  battery_level: Joi.number().integer().min(0).max(100).optional(),
});

// Schema payload asli dari HP A
const originalPayloadSchema = Joi.object({
  sos_id: Joi.string().pattern(/^PL-\d{8}-[A-F0-9]{4}$/).required()
    .messages({ 'string.pattern.base': 'sos_id harus berformat PL-YYYYMMDD-XXXX' }),
  version: Joi.number().integer().min(1).required(),
  sender_device_id: Joi.string().min(5).max(100).required(),
  timestamp_unix: Joi.number().integer().positive().required(),
  gps: gpsSchema.required(),
  sos: sosDataSchema.required(),
});

// Schema full request body dari HP B (relay)
const postSosSchema = Joi.object({
  relay_device_id: Joi.string().min(5).max(100).optional(),
  relay_timestamp_unix: Joi.number().integer().positive().optional(),
  relay_gps: Joi.object({
    latitude: Joi.number().min(-90).max(90).required(),
    longitude: Joi.number().min(-180).max(180).required(),
  }).optional(),
  ble_signal_strength_dbm: Joi.number().min(-120).max(0).optional(),
  original_payload: originalPayloadSchema.required(),
});

/**
 * Middleware validasi untuk POST /api/v1/sos
 */
function validatePostSos(req, res, next) {
  const { error, value } = postSosSchema.validate(req.body, {
    abortEarly: false, // Tampilkan semua error sekaligus
    stripUnknown: true, // Hapus field yang tidak dikenal
  });

  if (error) {
    return res.status(400).json({
      success: false,
      error: 'VALIDATION_ERROR',
      message: 'Request body tidak valid.',
      details: error.details.map((d) => ({
        field: d.path.join('.'),
        message: d.message,
      })),
    });
  }

  req.validatedBody = value;
  return next();
}

/**
 * Global error handler middleware (harus dipasang terakhir di app.js)
 */
function globalErrorHandler(err, req, res, _next) {
  console.error('[ERROR]', new Date().toISOString(), err.stack || err.message);

  const status = err.status || 500;
  return res.status(status).json({
    success: false,
    error: err.code || 'INTERNAL_SERVER_ERROR',
    message:
      process.env.NODE_ENV === 'development'
        ? err.message
        : 'Terjadi kesalahan pada server.',
  });
}

/**
 * 404 handler
 */
function notFoundHandler(req, res) {
  return res.status(404).json({
    success: false,
    error: 'NOT_FOUND',
    message: `Route ${req.method} ${req.path} tidak ditemukan.`,
  });
}

module.exports = { validatePostSos, globalErrorHandler, notFoundHandler };
