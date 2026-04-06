const express = require('express');
const router = express.Router();
const { getAreaProfile } = require('../controllers/areaController');

router.get('/:sa2_code', getAreaProfile);

module.exports = router;
