const express = require('express');
const router = express.Router();
const { searchAreas } = require('../controllers/searchController');

router.get('/', searchAreas);

module.exports = router;
