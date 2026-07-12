/**
 * Application Configuration
 *
 * Loads environment variables from .env via dotenv and exports a validated
 * configuration object.  Critical variables (GEMINI_API_KEY, JWT_SECRET)
 * are checked at startup – a missing JWT_SECRET throws immediately, while
 * a missing API key emits a warning so the server can still boot for
 * non-AI work.
 */

require('dotenv').config();

const config = {
  /** Google Gemini API key for LLM / embedding calls */
  GEMINI_API_KEY: process.env.GEMINI_API_KEY,

  /** Secret used to sign and verify JSON Web Tokens */
  JWT_SECRET: process.env.JWT_SECRET,

  /** HTTP port the Express server listens on */
  PORT: parseInt(process.env.PORT, 10) || 8000,

  /** Path to the SQLite database file */
  DB_PATH: process.env.DB_PATH || './data/eduagent.db',

  /** Directory where HNSW vector-store indexes are persisted */
  VECTOR_STORE_PATH: process.env.VECTOR_STORE_PATH || './data/vectorstore',

  /** Directory where uploaded material files are stored */
  UPLOAD_PATH: process.env.UPLOAD_PATH || './data/uploads',

  /** Maximum upload size in megabytes */
  MAX_FILE_SIZE_MB: parseInt(process.env.MAX_FILE_SIZE_MB, 10) || 10,
};

// ---------------------------------------------------------------------------
// Validation – fail fast on missing critical configuration
// ---------------------------------------------------------------------------

if (!config.GEMINI_API_KEY || config.GEMINI_API_KEY === 'your_gemini_api_key_here') {
  console.warn('WARNING: GEMINI_API_KEY is not set. AI features will not work.');
}

if (!config.JWT_SECRET) {
  throw new Error('JWT_SECRET is required in .env');
}

module.exports = config;
