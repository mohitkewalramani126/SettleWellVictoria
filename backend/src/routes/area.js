const express = require('express');
const router = express.Router();
const { getAreaProfile } = require('../controllers/areaController');
const { validateSA2Code } = require('../middleware/validate');

router.get('/:sa2_code', validateSA2Code, getAreaProfile);

module.exports = router;
