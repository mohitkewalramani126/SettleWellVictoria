const express = require('express');
const router = express.Router();
const { searchAreas } = require('../controllers/searchController');
const { validateSearchQuery } = require('../middleware/validate');

router.get('/', validateSearchQuery, searchAreas);

module.exports = router;
