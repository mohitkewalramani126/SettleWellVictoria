const express = require('express');
const router = express.Router();
const {
  getIsolationScore,
  compareIsolationScores,
} = require('../controllers/isolationController');
const { validateSA2Code } = require('../middleware/validate');

router.get('/compare', compareIsolationScores);
router.get('/:sa2_code', validateSA2Code, getIsolationScore);

module.exports = router;
