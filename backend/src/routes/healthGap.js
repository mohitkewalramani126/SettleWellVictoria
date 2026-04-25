const express = require('express');
const router = express.Router();
const {
  getHealthGap,
  filterHealthGap,
} = require('../controllers/healthGapController');
const { validateSA2Code } = require('../middleware/validate');

router.get('/filter', filterHealthGap);
router.get('/:sa2_code', validateSA2Code, getHealthGap);

module.exports = router;
