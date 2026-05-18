const service = require('../services/forecastService');

async function getAreaForecast(req, res, next) {
  try {
    const { sa2_code } = req.params;
    const data = await service.getAreaForecast(sa2_code);
    if (!data) {
      return res.status(404).json({ error: 'Forecast not found for that area' });
    }
    res.json(data);
  } catch (err) {
    next(err);
  }
}

async function getForecastCsv(req, res, next) {
  try {
    const csv = await service.buildForecastCsv();
    res.setHeader('Content-Type', 'text/csv; charset=utf-8');
    res.setHeader(
      'Content-Disposition',
      'attachment; filename="settlewell_health_service_forecast_2026.csv"'
    );
    res.send(csv);
  } catch (err) {
    next(err);
  }
}

module.exports = { getAreaForecast, getForecastCsv };
