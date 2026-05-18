const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const { rateLimiter } = require('./middleware/rateLimiter');
const { errorHandler } = require('./middleware/errorHandler');
const areaRoutes = require('./routes/area');
const searchRoutes = require('./routes/search');
// Iteration 2 scaffolds - all return 501 until implemented.
const isolationRoutes = require('./routes/isolation');
const affordabilityRoutes = require('./routes/affordability');
const healthGapRoutes = require('./routes/healthGap');
const mapRoutes = require('./routes/map');
const careNavigatorRoutes = require('./routes/careNavigator');
// Iteration 3 endpoints.
const comparisonRoutes = require('./routes/comparison');
const safetyRoutes = require('./routes/safety');
const renterSupportRoutes = require('./routes/renterSupport');
const forecastRoutes = require('./routes/forecast');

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
app.use('/api/isolation', isolationRoutes);
app.use('/api/affordability', affordabilityRoutes);
app.use('/api/health-gap', healthGapRoutes);
app.use('/api/map', mapRoutes);
app.use('/api/care-navigator', careNavigatorRoutes);
app.use('/api/comparison', comparisonRoutes);
app.use('/api/safety', safetyRoutes);
app.use('/api/renter-support', renterSupportRoutes);
app.use('/api/forecast', forecastRoutes);

app.use(errorHandler);

module.exports = app;
