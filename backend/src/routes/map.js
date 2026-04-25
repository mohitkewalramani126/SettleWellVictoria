const express = require('express');
const router = express.Router();
const {
  getSa2Boundaries,
  getLayerValues,
  getFacilities,
} = require('../controllers/mapController');

router.get('/sa2-boundaries', getSa2Boundaries);
router.get('/facilities', getFacilities);
router.get('/layer/:layer', getLayerValues);

module.exports = router;
