const express = require("express");
const router = express.Router();

const { downloadMedia } = require("../controllers/downloadController");

router.post("/", downloadMedia);

module.exports = router;