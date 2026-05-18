const express = require('express');
const router = express.Router();
const { getAreaForecast, getForecastCsv } = require('../controllers/forecastController');
const { validateSA2Code } = require('../middleware/validate');

// export.csv route is registered before :sa2_code so the literal
// segment wins. Otherwise express would route the .csv request into
// the area handler with sa2_code="export.csv".
router.get('/export.csv', getForecastCsv);
router.get('/:sa2_code', validateSA2Code, getAreaForecast);

module.exports = router;
