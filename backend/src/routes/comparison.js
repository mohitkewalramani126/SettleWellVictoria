const express = require('express');
const router = express.Router();
const { getComparison } = require('../controllers/comparisonController');
const { validateComparisonCodes } = require('../middleware/validate');

router.get('/', validateComparisonCodes, getComparison);

module.exports = router;
