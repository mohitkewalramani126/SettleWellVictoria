const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const { rateLimiter } = require('./middleware/rateLimiter');
const { errorHandler } = require('./middleware/errorHandler');
const areaRoutes = require('./routes/area');
const searchRoutes = require('./routes/search');

const app = express();

app.use(helmet());

// FRONTEND_URL can be a comma-separated list for multiple deployments,
// e.g. "https://settlewellvictoria.dev,https://settlewellvictoria.live"
const allowedOrigins = (process.env.FRONTEND_URL || 'http://localhost:5173')
  .split(',')
  .map(s => s.trim())
  .filter(Boolean);

app.use(cors({
  origin: allowedOrigins.length === 1 ? allowedOrigins[0] : allowedOrigins,
  optionsSuccessStatus: 200,
}));

app.use(express.json());
app.use(rateLimiter);

app.get('/health', (req, res) => {
  res.json({ status: 'ok' });
});

app.use('/api/area', areaRoutes);
app.use('/api/search', searchRoutes);

app.use(errorHandler);

module.exports = app;
