const express = require('express');
const router = express.Router();
const {
  getQuestions,
  matchServices,
  getCarerSupport,
} = require('../controllers/careNavigatorController');

router.get('/questions', getQuestions);
router.post('/match', matchServices);
router.get('/carer-support', getCarerSupport);

module.exports = router;
