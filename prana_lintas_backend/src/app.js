require('dotenv').config();

const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const morgan = require('morgan');

const { initializeDatabase, db } = require('./models/db');
const sosRoutes = require('./routes/sos.routes');
const { globalErrorHandler, notFoundHandler } = require('./middleware/validator');

const app = express();

// ============================================================
// MIDDLEWARE GLOBAL
// ============================================================

// Security headers
app.use(helmet());

// CORS — izinkan semua origin untuk kemudahan field test MVP
app.use(cors({
  origin: '*',
  methods: ['GET', 'POST', 'OPTIONS'],
  allowedHeaders: ['Content-Type', 'Authorization'],
}));

// Parse JSON body
app.use(express.json({ limit: '1mb' }));
app.use(express.urlencoded({ extended: true }));

// HTTP request logging
app.use(morgan(process.env.NODE_ENV === 'development' ? 'dev' : 'combined'));

// ============================================================
// HEALTH CHECK
// ============================================================

app.get('/health', (req, res) => {
  let dbStatus = 'connected';
  try {
    db.prepare('SELECT 1').get();
  } catch {
    dbStatus = 'error';
  }

  return res.status(200).json({
    status: 'ok',
    service: 'Prana Lintas Backend',
    version: '1.0.0',
    timestamp: new Date().toISOString(),
    uptime_seconds: Math.floor(process.uptime()),
    db_status: dbStatus,
  });
});

const { getStatsHandler } = require('./controllers/sos.controller');

// ============================================================
// API ROUTES
// ============================================================

app.get('/api/v1/stats', getStatsHandler);
app.use('/api/v1/sos', sosRoutes);

// ============================================================
// ERROR HANDLERS (harus di akhir)
// ============================================================

app.use(notFoundHandler);
app.use(globalErrorHandler);

module.exports = app;
