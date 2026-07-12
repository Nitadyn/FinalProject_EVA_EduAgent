/**
 * Database Initialization Module (Pure JS JSON Database)
 * 
 * Bypasses native SQLite compilation issues on newer Node.js versions
 * by using a lightweight JSON-file-based database.
 */

const path = require('path');
const fs = require('fs');
const config = require('../config');

// Resolve JSON DB file path (e.g., ./data/eduagent_db.json)
const dbPath = path.resolve(config.DB_PATH.endsWith('.db') 
  ? config.DB_PATH.replace('.db', '_db.json') 
  : config.DB_PATH);
const dbDir = path.dirname(dbPath);

// Ensure the data directory exists
if (!fs.existsSync(dbDir)) {
  fs.mkdirSync(dbDir, { recursive: true });
  console.log(`📁 Created database directory: ${dbDir}`);
}

// Initial Database Structure
const initialDb = {
  users: [],
  materials: [],
  chat_sessions: [],
  chat_messages: [],
  generated_flashcards: [],
  generated_quizzes: [],
  generated_summaries: [],
  study_activities: []
};

// Initialize database file if it doesn't exist
if (!fs.existsSync(dbPath)) {
  fs.writeFileSync(dbPath, JSON.stringify(initialDb, null, 2), 'utf-8');
  console.log(`📦 Created new JSON database file at: ${dbPath}`);
} else {
  // Validate existing database structure
  try {
    const data = JSON.parse(fs.readFileSync(dbPath, 'utf-8'));
    let updated = false;
    
    // Ensure all tables exist in the JSON
    for (const key of Object.keys(initialDb)) {
      if (!data[key]) {
        data[key] = [];
        updated = true;
      }
    }
    
    if (updated) {
      fs.writeFileSync(dbPath, JSON.stringify(data, null, 2), 'utf-8');
      console.log('📦 Updated JSON database structure with missing tables');
    }
  } catch (error) {
    console.error('❌ Error reading database file. Reinitializing...', error);
    fs.writeFileSync(dbPath, JSON.stringify(initialDb, null, 2), 'utf-8');
  }
}

console.log(`📦 Database loaded: ${dbPath}`);

/**
 * Reads the database state from disk.
 */
function readDb() {
  try {
    return JSON.parse(fs.readFileSync(dbPath, 'utf-8'));
  } catch (error) {
    console.error('❌ Error reading JSON database:', error);
    return initialDb;
  }
}

/**
 * Writes the database state to disk.
 */
function writeDb(data) {
  try {
    fs.writeFileSync(dbPath, JSON.stringify(data, null, 2), 'utf-8');
    return true;
  } catch (error) {
    console.error('❌ Error writing JSON database:', error);
    return false;
  }
}

// Helper mock close method for unit tests compatibility
function close() {
  console.log('📦 Database connection closed (mock)');
}

module.exports = {
  readDb,
  writeDb,
  close,
  dbPath
};
