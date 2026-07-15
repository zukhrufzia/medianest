const express = require("express");
const { exec } = require("child_process");
const http = require("http");
const { Server } = require("socket.io");
const ytDlp = require("yt-dlp-exec");
const fs = require("fs-extra");
const path = require("path");
require("dotenv").config();
const { GoogleGenAI } = require("@google/genai");

// Create folders FIRST
const DOWNLOAD_DIR = path.join(__dirname, "downloads");
const TEMP_DIR = path.join(__dirname, "temp");

fs.ensureDirSync(DOWNLOAD_DIR);
fs.ensureDirSync(TEMP_DIR);

// Initialize New Gemini SDK
const ai = new GoogleGenAI({
  apiKey: process.env.GEMINI_API_KEY,
});

// Create Express app
const app = express();
app.use(express.json());

// Serves downloads directly at: http://localhost:5000/downloads/filename.mp4
app.use("/downloads", express.static(DOWNLOAD_DIR));

// CORS configuration
app.use((req, res, next) => {
  res.header("Access-Control-Allow-Origin", "*");
  res.header("Access-Control-Allow-Methods", "GET, POST, PUT, DELETE, OPTIONS");
  res.header("Access-Control-Allow-Headers", "Content-Type, Authorization");

  if (req.method === "OPTIONS") {
    return res.sendStatus(200);
  }
  next();
});

// 1. Downloader Service Import
const downloaderService = require('./services/downloaderService');

// 2. Download Route
app.post('/api/download', async (req, res) => {
  try {
    const { url } = req.body;
    if (!url) {
      return res.status(400).json({ success: false, error: 'No URL provided' });
    }
    const jobId = await downloaderService.startDownload(url);
    res.json({ success: true, jobId: jobId });
  } catch (err) {
    console.error("Download trigger error:", err);
    res.status(500).json({ success: false, error: err.message });
  }
});

// Download endpoint to serve files directly via Query params if needed
app.get('/download', (req, res) => {
  const filePath = req.query.path;
  if (!filePath) {
    return res.status(400).send('No file path provided');
  }

  const fullPath = path.resolve(filePath);
  if (!fs.existsSync(fullPath)) {
    return res.status(404).send('File not found');
  }
  res.download(fullPath);
});

// Get all downloaded files
app.get('/api/vault-files', (req, res) => {
  try {
    const files = fs.readdirSync(DOWNLOAD_DIR);
    const vaultFiles = files.map(file => {
      const filePath = path.join(DOWNLOAD_DIR, file);
      const stats = fs.statSync(filePath);
      return {
        name: file,
        size: (stats.size / (1024 * 1024)).toFixed(2) + ' MB',
        date: stats.mtime.toISOString().split('T')[0],
        type: file.endsWith('.mp4') ? 'video' : 'image' // Fixed "unknown" to handle images too!
      };
    });
    res.json(vaultFiles);
  } catch (err) {
    res.status(500).json({ error: 'Failed to read vault files' });
  }
});

// Delete file from vault
app.delete('/api/vault-files/:filename', (req, res) => {
  try {
    const filename = req.params.filename;
    const filePath = path.join(DOWNLOAD_DIR, filename);

    if (fs.existsSync(filePath)) {
      fs.unlinkSync(filePath);
      res.json({ success: true, message: 'File deleted' });
    } else {
      res.status(404).json({ error: 'File not found' });
    }
  } catch (err) {
    res.status(500).json({ error: 'Failed to delete file' });
  }
});

// Settings API endpoints
app.get('/api/settings', (req, res) => {
  try {
    const settingsPath = path.join(__dirname, 'settings.json');
    if (fs.existsSync(settingsPath)) {
      const settings = JSON.parse(fs.readFileSync(settingsPath, 'utf8'));
      res.json(settings);
    } else {
      const defaultSettings = {
        downloadQuality: 'high',
        storageLocation: 'internal',
        language: 'en',
        darkMode: false,
        autoDownload: false,
      };
      res.json(defaultSettings);
    }
  } catch (err) {
    res.status(500).json({ error: 'Failed to load settings' });
  }
});

app.post('/api/settings', (req, res) => {
  try {
    const settings = req.body;
    const settingsPath = path.join(__dirname, 'settings.json');
    fs.writeFileSync(settingsPath, JSON.stringify(settings, null, 2));
    res.json({ success: true, message: 'Settings saved' });
  } catch (err) {
    res.status(500).json({ error: 'Failed to save settings' });
  }
});

// Clear cache endpoint
app.delete('/api/cache', (req, res) => {
  try {
    const tempDir = path.join(__dirname, 'temp');
    if (fs.existsSync(tempDir)) {
      fs.emptyDirSync(tempDir);
    }
    res.json({ success: true, message: 'Cache cleared' });
  } catch (err) {
    res.status(500).json({ error: 'Failed to clear cache' });
  }
});

// Caption Generator API endpoints
app.post('/api/captions/generate', (req, res) => {
  try {
    const { tone, keywords, includeHashtags } = req.body;
    const captions = {
      viral: [
        "POV: You found your new favorite escape. ☁️",
        "There's a specific kind of peace that only comes when the world is still waking up. 🌲✨",
        "This moment right here? This is what living feels like.",
      ],
      professional: [
        "Embracing the journey of continuous growth and innovation.",
        "Building meaningful connections through authentic experiences.",
        "Excellence is not a skill, it's an attitude.",
      ],
      funny: [
        "Me pretending I have my life together while actually just vibing.",
        "Plot twist: This is better than my original plan.",
        "Living my best life, one awkward moment at a time.",
      ],
      creative: [
        "In the garden of existence, every moment blooms with possibility.",
        "Whispers of dawn paint the sky in dreams yet to be written.",
        "Between the silence and the stars, magic finds its voice.",
      ],
    };

    const selectedCaptions = captions[tone] || captions.viral;
    const hashtags = includeHashtags ? ['#viral', '#trending', '#fyp', '#explore', '#instagood'] : [];

    setTimeout(() => {
      res.json({
        success: true,
        captions: selectedCaptions,
        hashtags: hashtags,
      });
    }, 1500);
  } catch (err) {
    res.status(500).json({ error: 'Failed to generate captions' });
  }
});

// OCR API setup
const multer = require('multer');
const upload = multer({ dest: 'uploads/' });
const Tesseract = require('tesseract.js');

// 🔄 UPDATED & FIXED OCR ROUTE (Corrected New Gemini SDK Syntax)
app.post('/api/ocr/scan', upload.single('file'), async (req, res) => {
  let imagePath = null;
  try {
    if (!req.file) {
      return res.status(400).json({ success: false, error: "No image uploaded" });
    }

    imagePath = req.file.path;

    const result = await Tesseract.recognize(
      imagePath,
      "eng",
      {
        logger: m => console.log(m),
        tessedit_pageseg_mode: Tesseract.PSM.AUTO,
        preserve_interword_spaces: "1",
        tessedit_char_whitelist: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.,!?;:'\"()@%/- \n\r",
        tessedit_do_invert: "0",
        textord_force_make_prop_words: "0",
        textord_heavy_nr: "1",
        textord_noise_hfract: "0.5",
        textord_noise_size: "2.5",
      }
    );
    let extractedText = result.data.text;

    // Advanced Text Cleaning
    function cleanOCRText(text) {
      return text
        .replace(/[\u200B-\u200D\uFEFF]/g, "")
        .replace(/[®©™✓✔◆◇■□●○◉•▪▫★☆¤§¶¢£¥€±÷×≈≠∞∆∑π]/g, "")
        .replace(/[<>`~^|\\]/g, "")
        .replace(/([.,:;!?]){2,}/g, "$1")
        .replace(/-{2,}/g, "-")
        .replace(/_{2,}/g, "")
        .replace(/[^\w\s.,!?():/%'"@\-]/g, "")
        .replace(/\s{2,}/g, " ")
        .replace(/\n{3,}/g, "\n\n")
        .trim();
    }

    extractedText = cleanOCRText(extractedText);
    
    // Additional cleaning for consistency
    extractedText = extractedText
      .replace(/[^\x20-\x7E\n\r]/g, '') 
      .replace(/[<>`~^|\\[\]{}©®™]/g, '') 
      .replace(/\s+/g, ' ') 
      .replace(/\n{3,}/g, '\n\n') 
      .trim();

    let translatedText = null;
    let reconstructedText = null;
    let geminiError = null;

    const { translate = false, reconstruct = false, targetLanguage = "English" } = req.body;

    try {
      // ---------------- Translation ----------------
      if ((translate === true || translate === "true") && extractedText.length > 0) {
        try {
          const langMap = {
            'English': 'en',
            'Urdu': 'ur',
            'Spanish': 'es',
            'French': 'fr',
            'German': 'de',
            'Chinese': 'zh'
          };
          const targetLangCode = langMap[targetLanguage] || 'en';
          
          if (targetLangCode === 'en') {
            translatedText = extractedText;
          } else {
            const myMemoryUrl = `https://api.mymemory.translated.net/get?q=${encodeURIComponent(extractedText)}&langpair=en|${targetLangCode}`;
            const translationResponse = await fetch(myMemoryUrl);
            const translationData = await translationResponse.json();
            
            if (translationData.responseStatus === 200 && translationData.responseData) {
              translatedText = translationData.responseData.translatedText;
            } else {
              throw new Error('Translation API failed');
            }
          }
        } catch (transErr) {
          console.error("Translation API Error, trying Gemini:", transErr.message);
          
          if (process.env.GEMINI_API_KEY && process.env.GEMINI_API_KEY !== "your_gemini_api_key_here") {
            const prompt = `Translate the following OCR text into ${targetLanguage}. Return ONLY translated text:\n\n${extractedText}`;
            
            // 🔥 FIXED: Sahi syntax for new @google/genai SDK
            const response = await ai.models.generateContent({
              model: "gemini-2.0-flash",
              contents: prompt,
            });
            translatedText = response.text.trim();
          } else {
            geminiError = "Translation failed. Configure Gemini API key in .env.";
          }
        }
      }

      // ---------------- Reconstruction ----------------
      if ((reconstruct === true || reconstruct === "true") && extractedText.length > 0) {
        try {
          if (process.env.GROQ_API_KEY && process.env.GROQ_API_KEY !== "your_groq_api_key_here") {
            const groqResponse = await fetch('https://api.groq.com/openai/v1/chat/completions', {
              method: 'POST',
              headers: {
                'Authorization': `Bearer ${process.env.GROQ_API_KEY}`,
                'Content-Type': 'application/json'
              },
              body: JSON.stringify({
                model: 'llama3-8b-8192',
                messages: [{
                  role: 'user',
                  content: `Correct OCR mistakes, remove random symbols, fix spelling, restore punctuation and formatting. Return ONLY corrected text:\n\n${extractedText}`
                }],
                temperature: 0.3
              })
            });
            
            const groqData = await groqResponse.json();
            if (groqData.choices && groqData.choices[0]) {
              reconstructedText = groqData.choices[0].message.content.trim();
            } else {
              throw new Error('Groq API failed');
            }
          } else {
            throw new Error('Groq API key not configured');
          }
        } catch (groqErr) {
          console.error("Groq API Error, trying Gemini:", groqErr.message);
          
          try {
            if (process.env.GEMINI_API_KEY && process.env.GEMINI_API_KEY !== "your_gemini_api_key_here") {
              const prompt = `Correct OCR mistakes, remove random symbols, fix spelling, restore punctuation. Return ONLY corrected text:\n\n${extractedText}`;
              
              // 🔥 FIXED: Sahi syntax for new @google/genai SDK
              const response = await ai.models.generateContent({
                model: "gemini-2.0-flash",
                contents: prompt,
              });
              reconstructedText = response.text.trim();
            } else {
              throw new Error('Gemini API key not configured');
            }
          } catch (geminiErr) {
            console.error("Gemini API Error, using local reconstruction:", geminiErr.message);
            
            reconstructedText = extractedText
              .replace(/\s+/g, ' ')
              .replace(/([a-z])([A-Z])/g, '$1 $2')
              .replace(/5/g, 'S')
              .replace(/0/g, 'O')
              .replace(/1/g, 'I')
              .replace(/([.,!?;:])\1+/g, '$1')
              .replace(/([.!?])\s*([a-z])/g, '$1 $2')
              .trim();
            
            geminiError = "Using local reconstruction. Configure APIs in .env for best AI output.";
          }
        }
      }
    } catch (apiErr) {
      console.error("AI API Error handled safely:", apiErr.message);
      geminiError = `AI features unavailable: ${apiErr.message}.`;
    }

    res.json({
      success: true,
      text: extractedText,
      confidence: result.data.confidence,
      translatedText,
      reconstructedText,
      aiError: geminiError 
    });

  } catch (err) {
    console.log(err);
    res.status(500).json({ success: false, error: err.message });
  } finally {
    if (imagePath && fs.existsSync(imagePath)) {
      try {
        fs.unlinkSync(imagePath);
      } catch (e) {
        console.error("Failed to delete temp file:", e);
      }
    }
  }
});

// AI Chat Endpoint
app.post("/api/chat", async (req, res) => {
  try {
    const { message } = req.body;
    
    if (!message) {
      return res.status(400).json({ success: false, error: "Message is required" });
    }

    let aiResponse = "";
    
    if (process.env.GROQ_API_KEY && process.env.GROQ_API_KEY !== "your_groq_api_key_here") {
      try {
        const groqResponse = await fetch('https://api.groq.com/openai/v1/chat/completions', {
          method: 'POST',
          headers: {
            'Authorization': `Bearer ${process.env.GROQ_API_KEY}`,
            'Content-Type': 'application/json'
          },
          body: JSON.stringify({
            model: 'llama3-8b-8192',
            messages: [
              {
                role: 'system',
                content: 'You are NestBot, a helpful AI assistant for a media management app called MediaNest. Help users with downloading media, converting files, OCR, and general questions. Be concise and helpful.'
              },
              {
                role: 'user',
                content: message
              }
            ],
            temperature: 0.7,
            max_tokens: 500
          })
        });
        
        const groqData = await groqResponse.json();
        if (groqData.choices && groqData.choices[0]) {
          aiResponse = groqData.choices[0].message.content.trim();
        } else {
          throw new Error('Groq API failed');
        }
      } catch (groqErr) {
        console.error("Groq API Error:", groqErr.message);
        aiResponse = "I apologize, but I'm having trouble connecting to my AI service. Please try again later.";
      }
    } else {
      aiResponse = "Please configure GROQ_API_KEY in backend/.env file for AI chat functionality.";
    }

    res.json({
      success: true,
      response: aiResponse
    });
  } catch (err) {
    console.error("Chat API Error:", err);
    res.status(500).json({ success: false, error: err.message });
  }
});

const server = http.createServer(app);
const io = new Server(server, {
  cors: {
    origin: "*",
    methods: ["GET", "POST"],
    credentials: true
  },
  transports: ['websocket', 'polling'],
  pingTimeout: 60000,
  pingInterval: 25000
});

const activeDownloads = new Map();

io.on("connection", (socket) => {
  console.log("Client connected:", socket.id);

  socket.onAny((event, data) => {
    console.log("EVENT RECEIVED:", event, data);
  });

  socket.on("start-download", async (data) => {
    const { url, jobId } = data;

    if (!jobId || !url) {
      console.log("❌ Invalid download request");
      return;
    }

    if (activeDownloads.has(jobId)) {
      console.log(`⚠️ Duplicate request rejected for JobId: ${jobId}`);
      return;
    }

    try {
      const timestamp = Date.now();
      const lowerUrl = url.toLowerCase();

      // Platform Detection
      const isPinterest = lowerUrl.includes("pinterest.com") || lowerUrl.includes("pin.it");
      const isRedditImage = lowerUrl.includes("reddit.com") && (lowerUrl.includes("/gallery/") || !lowerUrl.includes("/video/"));
      const isInstagramImage = lowerUrl.includes("instagram.com") && lowerUrl.includes("/p/") && !lowerUrl.includes("/reel");

      const isImagePlatform = isPinterest || isRedditImage || isInstagramImage;

      if (isImagePlatform) {
        console.log(`📸 Image platform detected. Triggering gallery-dl for: ${url}`);
        
        const filename = `${jobId}_${timestamp}.jpg`;
        const filePath = path.join(DOWNLOAD_DIR, filename);

        // 🔥 FIXED: Relative Windows path dynamic safety
        const galleryExe = path.join(__dirname, "gallery-dl.exe");
        const galleryCmd = `"${galleryExe}" -o directory.path="${DOWNLOAD_DIR}" -o filename="${jobId}_${timestamp}.{extension}" "${url}"`;

        socket.emit("download-progress", { jobId, percent: 15 });

        exec(galleryCmd, (error, stdout, stderr) => {
          if (error) {
            console.error("❌ gallery-dl execution error:", error.message);
            socket.emit("download-error", { jobId, message: "Failed to download image. Check gallery-dl.exe configuration." });
            return;
          }

          socket.emit("download-progress", { jobId, percent: 100 });
          console.log(`✅ Image downloaded successfully: ${filename}`);

          socket.emit("download-complete", {
            jobId,
            filePath: filePath,
            fileName: filename
          });
        });

      } else {
        // --- VIDEO WORKFLOW (yt-dlp) ---
        console.log(`🎥 Video platform detected. Triggering yt-dlp for: ${url}`);
        
        const filename = `${jobId}_${timestamp}.mp4`;
        const filePath = path.join(DOWNLOAD_DIR, filename);

        const downloadPromise = ytDlp.exec(url, {
          output: filePath,
          format: "bestvideo[ext=mp4]+bestaudio[ext=m4a]/best[ext=mp4]/best",
          noWarnings: true,
          noPlaylist: true,
          noCheckCertificates: true,
          newline: true,
          progress: true,
          addHeader: [
            "User-Agent: Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36",
            "Accept-Language: en-US,en;q=0.9",
            "Referer: https://www.google.com/"
          ],
          httpChunkSize: 10485760,
        });

        let isPaused = false;
        activeDownloads.set(jobId, { downloadPromise, isPaused });

        const childProcess = downloadPromise.subprocess;

        if (childProcess && childProcess.stdout) {
          let lastPercent = -1;

          childProcess.stdout.on("data", (chunk) => {
            const info = activeDownloads.get(jobId);
            if (info?.isPaused) return;

            const output = chunk.toString();
            const lines = output.split("\n");
            for (const line of lines) {
              const match = line.match(/\[download\]\s+(\d+(\.\d+)?)%/);
              if (match) {
                const percent = Math.round(parseFloat(match[1]));
                if (percent !== lastPercent && percent <= 100) {
                  lastPercent = percent;
                  socket.emit("download-progress", {
                    jobId,
                    percent: percent,
                  });
                }
              }
            }
          });
        } else {
          let progress = 0;
          const progressInterval = setInterval(() => {
            const info = activeDownloads.get(jobId);
            if (info?.isPaused) return;
            
            progress += 10;
            if (progress <= 100) {
              socket.emit("download-progress", { jobId, percent: progress });
            } else {
              clearInterval(progressInterval);
            }
          }, 2000);
        }

        try {
          await downloadPromise;
          activeDownloads.delete(jobId);

          console.log(`✅ Video Job ${jobId} finished!`);
          socket.emit("download-complete", {
            jobId,
            filePath: filePath,
            fileName: filename
          });
        } catch (downloadError) {
          activeDownloads.delete(jobId);
          console.error(`❌ Download failed for job ${jobId}:`, downloadError.message);
          socket.emit("download-error", {
            jobId,
            message: `Download failed: ${downloadError.message}`
          });
        }
      }

    } catch (err) {
      activeDownloads.delete(jobId);
      console.error("Download error inside backend:", err.message);
      socket.emit("download-error", {
        jobId,
        message: "An error occurred during downloading."
      });
    }
  });

socket.on("pause-download", (data) => {
    const { jobId } = data;
    const downloadInfo = activeDownloads.get(jobId);
    if (downloadInfo) {
      downloadInfo.isPaused = true;
      console.log(`Download paused: ${jobId}`); 
    }
  });

  socket.on("resume-download", (data) => {
    const { jobId } = data;
    const downloadInfo = activeDownloads.get(jobId);
    if (downloadInfo) {
      downloadInfo.isPaused = false;
      console.log(`Download resumed: ${jobId}`);
    }
  });
});

server.listen(5000, "0.0.0.0", () => {
  console.log("Server running on port 5000");
});