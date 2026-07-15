const { v4: uuidv4 } = require("uuid");
const { addJob } = require("../services/queueService");
const { startDownload } = require("../services/downloaderService");

exports.downloadMedia = async (req, res) => {
  console.log("DOWNLOAD REQUEST RECEIVED");
console.log(req.body);
  const io = req.app.get("io");

  const job = {
    id: uuidv4(),
    url: req.body.url,
  };

  addJob(job, startDownload, io);

  res.json({
    success: true,
    jobId: job.id,
  });
};