const express = require('express');
const router = express.Router();
const { postEligibility, getPrograms } = require('../controllers/renterSupportController');
const { validateRenterEligibility } = require('../middleware/validate');

router.post('/eligibility', validateRenterEligibility, postEligibility);
router.get('/programs', getPrograms);

module.exports = router;
