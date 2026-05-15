const express = require('express');
const router = express.Router();
const { getAreaSafety } = require('../controllers/safetyController');
const { validateSA2Code } = require('../middleware/validate');

router.get('/:sa2_code', validateSA2Code, getAreaSafety);

module.exports = router;
