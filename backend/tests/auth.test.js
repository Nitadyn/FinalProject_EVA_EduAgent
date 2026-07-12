/**
 * Test Suite for Authentication Routes & Functions
 * 
 * Tests user registration, password hashing verification, JWT generation,
 * and duplicate registration prevention.
 */

const test = require('node:test');
const assert = require('node:assert');
const path = require('path');
const fs = require('fs');

// Set dummy env variables for test
process.env.DB_PATH = './data/test_eduagent.db';
process.env.JWT_SECRET = 'test_secret_key_12345';
process.env.GEMINI_API_KEY = 'test_gemini_key';

const dbPath = path.resolve(process.env.DB_PATH.endsWith('.db') 
  ? process.env.DB_PATH.replace('.db', '_db.json') 
  : process.env.DB_PATH);
const dbDir = path.dirname(dbPath);

// Ensure test db directory exists
if (!fs.existsSync(dbDir)) {
  fs.mkdirSync(dbDir, { recursive: true });
}

// Clean up test DB before requiring models
if (fs.existsSync(dbPath)) {
  try {
    fs.unlinkSync(dbPath);
    // Also remove WAL files if they exist
    if (fs.existsSync(`${dbPath}-wal`)) fs.unlinkSync(`${dbPath}-wal`);
    if (fs.existsSync(`${dbPath}-shm`)) fs.unlinkSync(`${dbPath}-shm`);
  } catch (e) {
    console.error('Could not delete old test database:', e);
  }
}

// Load configurations and models
const models = require('../src/database/models');
const { hashPassword, verifyPassword } = require('../src/utils/helpers');
const jwt = require('jsonwebtoken');

test('Authentication Flow', async (t) => {
  const testUser = {
    name: 'Jane Doe',
    email: 'jane@example.com',
    password: 'password123'
  };

  await t.test('1. Register New User & Hash Password', async () => {
    const hashedPassword = hashPassword(testUser.password);
    
    const user = models.createUser(testUser.name, testUser.email, hashedPassword);
    
    assert.strictEqual(user.name, testUser.name);
    assert.strictEqual(user.email, testUser.email);
    assert.ok(user.id > 0);
    
    // Fetch from database and verify password hashing works
    const dbUser = models.findUserByEmail(testUser.email);
    assert.ok(dbUser);
    assert.strictEqual(dbUser.name, testUser.name);
    assert.ok(dbUser.password !== testUser.password); // Ensure it is hashed
    
    const isPasswordValid = verifyPassword(testUser.password, dbUser.password);
    assert.strictEqual(isPasswordValid, true);
  });

  await t.test('2. Prevent Duplicate Email Registration', async () => {
    assert.throws(() => {
      models.createUser('Jane Copy', testUser.email, 'somehash');
    }, /UNIQUE constraint failed/);
  });

  await t.test('3. Find User by ID', async () => {
    const dbUser = models.findUserByEmail(testUser.email);
    const user = models.findUserById(dbUser.id);
    
    assert.ok(user);
    assert.strictEqual(user.name, testUser.name);
    assert.strictEqual(user.email, testUser.email);
    assert.strictEqual(user.password, undefined); // Password should be excluded in findUserById
  });

  await t.test('4. JWT Generation & Verification', async () => {
    const dbUser = models.findUserByEmail(testUser.email);
    
    const token = jwt.sign(
      { id: dbUser.id, email: dbUser.email, name: dbUser.name },
      process.env.JWT_SECRET,
      { expiresIn: '1h' }
    );
    
    assert.ok(token);
    
    const decoded = jwt.verify(token, process.env.JWT_SECRET);
    assert.strictEqual(decoded.id, dbUser.id);
    assert.strictEqual(decoded.email, dbUser.email);
    assert.strictEqual(decoded.name, dbUser.name);
  });
  
  // Final clean up test database
  t.after(() => {
    const db = require('../src/database/init');
    db.close(); // Close database connection first
    if (fs.existsSync(dbPath)) {
      try {
        fs.unlinkSync(dbPath);
        if (fs.existsSync(`${dbPath}-wal`)) fs.unlinkSync(`${dbPath}-wal`);
        if (fs.existsSync(`${dbPath}-shm`)) fs.unlinkSync(`${dbPath}-shm`);
      } catch (e) {
        console.error('Clean up error:', e);
      }
    }
  });
});
