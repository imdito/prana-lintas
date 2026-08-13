const { Router } = require('express');
const rateLimit = require('express-rate-limit');
const { validatePostSos } = require('../middleware/validator');
const {
  createSosEvent,
  listSosEvents,
  getSosEvent,
  getStatsHandler,
} = require('../controllers/sos.controller');

const router = Router();

// Rate limiter khusus untuk endpoint POST — mencegah spam dari relay device
const postRateLimiter = rateLimit({
  windowMs: 60 * 1000, // 1 menit
  max: 30,             // Max 30 POST per IP per menit (disesuaikan untuk field test)
  standardHeaders: true,
  legacyHeaders: false,
  message: {
    success: false,
    error: 'RATE_LIMIT_EXCEEDED',
    message: 'Terlalu banyak permintaan. Coba lagi dalam 1 menit.',
  },
});

// === ROUTES ===

// POST /api/v1/sos — Terima payload SOS dari relay
router.post('/', postRateLimiter, validatePostSos, createSosEvent);

// GET /api/v1/sos — List semua SOS events
router.get('/', listSosEvents);

// GET /api/v1/stats — Statistik monitoring
router.get('/stats', getStatsHandler);

// GET /api/v1/sos/:sosId — Detail satu SOS event
router.get('/:sosId', getSosEvent);

module.exports = router;
