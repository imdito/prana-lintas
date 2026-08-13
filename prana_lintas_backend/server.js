require('dotenv').config();

const app = require('./src/app');
const { initializeDatabase } = require('./src/models/db');

const PORT = process.env.PORT || 3000;

// Inisialisasi database sebelum menjalankan server
initializeDatabase();

const server = app.listen(PORT, '0.0.0.0', () => {
  console.log('');
  console.log('╔══════════════════════════════════════════════╗');
  console.log('║     🆘  PRANA LINTAS BACKEND  🆘              ║');
  console.log('╠══════════════════════════════════════════════╣');
  console.log(`║  Status  : Running                           ║`);
  console.log(`║  Port    : ${PORT}                              ║`);
  console.log(`║  Env     : ${(process.env.NODE_ENV || 'development').padEnd(33)} ║`);
  console.log(`║  Health  : http://localhost:${PORT}/health       ║`);
  console.log(`║  SOS API : http://localhost:${PORT}/api/v1/sos   ║`);
  console.log('╚══════════════════════════════════════════════╝');
  console.log('');
});

// Graceful shutdown
process.on('SIGTERM', () => {
  console.log('[SERVER] SIGTERM received. Shutting down gracefully...');
  server.close(() => {
    console.log('[SERVER] HTTP server closed.');
    process.exit(0);
  });
});

process.on('SIGINT', () => {
  console.log('\n[SERVER] SIGINT received. Shutting down...');
  server.close(() => {
    process.exit(0);
  });
});
