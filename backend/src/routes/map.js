const express = require('express');
const router = express.Router();
const {
  getLgaBoundaries,
  getSa2Boundaries,
  getLayerValues,
  getFacilities,
} = require('../controllers/mapController');

router.get('/lga-boundaries', getLgaBoundaries);
router.get('/sa2-boundaries', getSa2Boundaries);
router.get('/facilities', getFacilities);
router.get('/layer/:layer', getLayerValues);

module.exports = router;
