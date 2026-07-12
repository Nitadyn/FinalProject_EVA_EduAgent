/**
 * EduAgent Backend - Main Entry Point
 * 
 * Express.js server with RAG AI pipeline, authentication,
 * and educational content generation.
 */

const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const rateLimit = require('express-rate-limit');
const path = require('path');
const fs = require('fs');

// Load configuration
const config = require('./config');

// Initialize database (creates tables if not exist)
const db = require('./database/init');

// Import routes
const authRoutes = require('./routes/auth.routes');
const materiRoutes = require('./routes/materi.routes');
const chatRoutes = require('./routes/chat.routes');
const contentRoutes = require('./routes/content.routes');
const statsRoutes = require('./routes/stats.routes');

// Create Express app
const app = express();

// ======================
// Security Middleware
// ======================
app.use(helmet({
  crossOriginResourcePolicy: false,
  crossOriginEmbedderPolicy: false,
}));

// CORS - allow all origins for development
app.use(cors({
  origin: '*',
  methods: ['GET', 'POST', 'PUT', 'DELETE', 'OPTIONS'],
  allowedHeaders: ['Content-Type', 'Authorization'],
}));

// Rate limiting - 100 requests per 15 minutes per IP
const limiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  max: 100,
  message: {
    success: false,
    error: 'Too many requests. Please try again later.',
  },
  standardHeaders: true,
  legacyHeaders: false,
});
app.use(limiter);

// ======================
// Body Parsing Middleware
// ======================
app.use(express.json({ limit: '10mb' }));
app.use(express.urlencoded({ extended: true }));

// ======================
// Ensure required directories exist
// ======================
const directories = [
  path.resolve(config.UPLOAD_PATH),
  path.resolve(config.VECTOR_STORE_PATH),
  path.resolve('./data'),
];

directories.forEach(dir => {
  if (!fs.existsSync(dir)) {
    fs.mkdirSync(dir, { recursive: true });
    console.log(`📁 Created directory: ${dir}`);
  }
});

// ======================
// Health Check Route
// ======================
app.get('/', (req, res) => {
  res.json({
    success: true,
    message: 'EduAgent Backend API is running',
    version: '1.0.0',
    endpoints: {
      auth: '/auth (POST /register, POST /login)',
      materi: '/materi (POST /upload, GET /list, DELETE /:id)',
      chat: '/chat (POST /send, GET /history/:materialId, GET /sessions)',
      content: '/content (POST /generate/*, GET /saved/*)',
      stats: '/stats (POST /activity, GET /, GET /history)',
    },
  });
});

// ======================
// API Routes
// ======================
app.use('/auth', authRoutes);
app.use('/materi', materiRoutes);
app.use('/chat', chatRoutes);
app.use('/content', contentRoutes);
app.use('/stats', statsRoutes);

// ======================
// 404 Handler
// ======================
app.use((req, res) => {
  res.status(404).json({
    success: false,
    error: `Route ${req.method} ${req.originalUrl} not found`,
  });
});

// ======================
// Global Error Handler
// ======================
app.use((err, req, res, next) => {
  console.error('❌ Unhandled Error:', err);

  // Multer file size error
  if (err.code === 'LIMIT_FILE_SIZE') {
    return res.status(413).json({
      success: false,
      error: `File too large. Maximum size is ${config.MAX_FILE_SIZE_MB}MB.`,
    });
  }

  // Multer file type error
  if (err.message && err.message.includes('File type not allowed')) {
    return res.status(415).json({
      success: false,
      error: err.message,
    });
  }

  // Generic error
  res.status(err.status || 500).json({
    success: false,
    error: process.env.NODE_ENV === 'production'
      ? 'Internal server error'
      : err.message || 'Internal server error',
  });
});

// ======================
// Start Server
// ======================
const PORT = config.PORT;

app.listen(PORT, '0.0.0.0', () => {
  console.log('');
  console.log('═══════════════════════════════════════════');
  console.log('  🎓 EduAgent Backend Server Started');
  console.log('═══════════════════════════════════════════');
  console.log(`  🌐 URL:      http://localhost:${PORT}`);
  console.log(`  📦 Database: ${path.resolve(config.DB_PATH)}`);
  console.log(`  📁 Uploads:  ${path.resolve(config.UPLOAD_PATH)}`);
  console.log(`  🧠 Vectors:  ${path.resolve(config.VECTOR_STORE_PATH)}`);
  console.log(`  🔑 Gemini:   ${config.GEMINI_API_KEY ? '✅ Configured' : '❌ Not set'}`);
  console.log('═══════════════════════════════════════════');
  console.log('');
});

module.exports = app;
