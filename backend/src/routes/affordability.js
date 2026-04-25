const express = require('express');
const router = express.Router();
const {
  calculateAffordability,
  listAffordableAreas,
} = require('../controllers/affordabilityController');

router.post('/calculate', calculateAffordability);
router.get('/areas', listAffordableAreas);

module.exports = router;
