const express = require('express');
const router = express.Router();
const {
  getLgaBoundaries,
  getLayerValues,
  getFacilities,
} = require('../controllers/mapController');

router.get('/lga-boundaries', getLgaBoundaries);
router.get('/facilities', getFacilities);
router.get('/layer/:layer', getLayerValues);

module.exports = router;
