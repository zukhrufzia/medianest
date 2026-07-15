const { spawn } = require("child_process");
const path = require("path");
const fs = require("fs");
const config = require('../config');

exports.startDownload = (job, io) => {
  return new Promise((resolve, reject) => {
    const outputDir = path.join(__dirname, "../downloads");

    if (!fs.existsSync(outputDir)) {
      fs.mkdirSync(outputDir, { recursive: true });
    }

    const outputTemplate = path.join(
      outputDir,
      `${job.id}.%(ext)s`
    );

    const yt = spawn(
      "yt-dlp",
      [
        job.url,
        "-f",
        "bestvideo+bestaudio/best",
        "--merge-output-format",
        "mp4",
        "--newline",
        "--no-playlist",
        "-o",
        outputTemplate,
      ],
      {
        shell: false,
      }
    );

    let lastError = "";

    yt.stdout.on("data", (data) => {
      const str = data.toString();

      console.log(str);

      const match = str.match(/(\d+(?:\.\d+)?)%/);

      if (match) {
        const progress = Math.min(
          100,
          parseFloat(match[1])
        );

        io.emit("progress", {
          jobId: job.id,
          progress,
          status: "downloading",
        });
      }
    });

    yt.stderr.on("data", (data) => {
      const err = data.toString();

      console.log("yt-dlp:", err);

      lastError += err;
    });

    yt.on("error", (err) => {
      console.log("Spawn Error:", err);
      reject(err);
    });

    yt.on("close", (code) => {
      console.log("yt-dlp closed with code:", code);

      if (code !== 0) {
        io.emit("progress", {
          jobId: job.id,
          progress: 0,
          status: "error",
          error: lastError,
        });

        return reject(
          new Error(lastError || "Download failed")
        );
      }

      const files = fs.readdirSync(outputDir);

      const downloadedFile = files.find((f) =>
        f.startsWith(job.id + ".")
      );

      if (!downloadedFile) {
        return reject(
          new Error("Downloaded file not found")
        );
      }

      const filePath = path.join(
        outputDir,
        downloadedFile
      );

const downloadUrl = `${config.baseUrl}/downloads/${downloadedFile}`;

io.emit("progress", {
  jobId: job.id,
  progress: 100,
  status: "completed",
  fileName: downloadedFile,
  filePath,
  downloadUrl,
});

resolve({
  success: true,
  fileName: downloadedFile,
  filePath,
  downloadUrl,
});
    });
  });
};