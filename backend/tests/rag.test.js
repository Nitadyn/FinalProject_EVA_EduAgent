/**
 * Test Suite for RAG and Content Database Operations
 * 
 * Verifies materials CRUD, chat session and message logging, content persistence
 * (summaries, flashcards, quizzes), and study activity log/streak calculation.
 */

const test = require('node:test');
const assert = require('node:assert');
const path = require('path');
const fs = require('fs');

// Set dummy env variables for test
process.env.DB_PATH = './data/test_rag_eduagent.db';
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
    if (fs.existsSync(`${dbPath}-wal`)) fs.unlinkSync(`${dbPath}-wal`);
    if (fs.existsSync(`${dbPath}-shm`)) fs.unlinkSync(`${dbPath}-shm`);
  } catch (e) {
    console.error('Could not delete old test database:', e);
  }
}

// Load models
const models = require('../src/database/models');

test('RAG & Study Activities Database Operations', async (t) => {
  let userId;
  let materialId;
  let sessionId;

  t.before(() => {
    // Insert a test user
    const user = models.createUser('Student A', 'student@example.com', 'hashedpassword');
    userId = user.id;
  });

  await t.test('1. Create and Fetch Materials', () => {
    const material = models.createMaterial(
      userId,
      'test_material.pdf',
      'Matematika Dasar.pdf',
      'pdf',
      12 // chunk count
    );

    materialId = material.id;
    assert.ok(materialId > 0);
    assert.strictEqual(material.filename, 'test_material.pdf');
    assert.strictEqual(material.chunkCount, 12);

    const materials = models.getMaterialsByUser(userId);
    assert.strictEqual(materials.length, 1);
    assert.strictEqual(materials[0].original_name, 'Matematika Dasar.pdf');

    const singleMaterial = models.getMaterialById(materialId, userId);
    assert.ok(singleMaterial);
    assert.strictEqual(singleMaterial.filename, 'test_material.pdf');
  });

  await t.test('2. Chat Sessions and Messages Logging', () => {
    const session = models.createChatSession(userId, materialId, 'Belajar Aljabar');
    sessionId = session.id;

    assert.ok(sessionId > 0);
    assert.strictEqual(session.title, 'Belajar Aljabar');

    const msgUser = models.addChatMessage(sessionId, 'user', 'Bagaimana menyelesaikan x + 5 = 10?');
    assert.strictEqual(msgUser.role, 'user');
    assert.strictEqual(msgUser.content, 'Bagaimana menyelesaikan x + 5 = 10?');

    const msgAI = models.addChatMessage(sessionId, 'assistant', 'x = 10 - 5 = 5.');
    assert.strictEqual(msgAI.role, 'assistant');

    const messages = models.getChatMessages(sessionId);
    assert.strictEqual(messages.length, 2);
    assert.strictEqual(messages[0].role, 'user');
    assert.strictEqual(messages[1].role, 'assistant');

    const history = models.getChatHistory(userId, materialId);
    assert.strictEqual(history.length, 1);
    assert.strictEqual(history[0].id, sessionId);
    assert.strictEqual(history[0].messages.length, 2);
  });

  await t.test('3. Save and Retrieve Educational Content', () => {
    // Test Summary
    const summaryText = '# Ringkasan Matematika\nAljabar adalah...';
    models.saveSummary(userId, materialId, summaryText);
    
    const summary = models.getSummaryByMaterial(userId, materialId);
    assert.ok(summary);
    assert.strictEqual(summary.content, summaryText);

    // Test Flashcards
    const flashcardsInput = [
      { front: 'Konstanta', back: 'Nilai tetap' },
      { front: 'Variabel', back: 'Simbol nilai yang tidak diketahui' }
    ];
    models.saveFlashcards(userId, materialId, flashcardsInput);

    const savedCards = models.getFlashcardsByMaterial(userId, materialId);
    assert.strictEqual(savedCards.length, 2);
    assert.strictEqual(savedCards[0].front, 'Konstanta');

    // Test Quiz
    const quizInput = [
      { question: '1+1=?', options: ['A. 1', 'B. 2', 'C. 3', 'D. 4'], correctAnswer: 'B' }
    ];
    models.saveQuiz(userId, materialId, quizInput);

    const savedQuiz = models.getQuizzesByMaterial(userId, materialId);
    assert.strictEqual(savedQuiz.length, 1);
    assert.strictEqual(savedQuiz[0].question, '1+1=?');
    assert.deepStrictEqual(savedQuiz[0].options, ['A. 1', 'B. 2', 'C. 3', 'D. 4']);
    assert.strictEqual(savedQuiz[0].correctAnswer, 'B');
  });

  await t.test('4. Streak and Study Activities Calculation', () => {
    // Log multiple activities
    models.logActivity(userId, 'chat', materialId);
    models.logActivity(userId, 'quiz', materialId);
    
    const stats = models.getStudyStats(userId);
    assert.strictEqual(stats.quizzesCompleted, 1);
    assert.strictEqual(stats.currentStreak, 1); // Done activity today
    
    const history = models.getActivityHistory(userId, 5);
    assert.ok(history.length >= 2);
  });

  await t.test('5. Delete Material cascades and cleans up', () => {
    const deletedCount = models.deleteMaterial(materialId, userId);
    assert.strictEqual(deletedCount, 1);

    // Verify chat sessions, messages, summaries, flashcards, quizzes are deleted (cascade ON DELETE CASCADE)
    const materials = models.getMaterialsByUser(userId);
    assert.strictEqual(materials.length, 0);

    const history = models.getChatHistory(userId, materialId);
    assert.strictEqual(history.length, 0);

    const summary = models.getSummaryByMaterial(userId, materialId);
    assert.strictEqual(summary, undefined);

    const cards = models.getFlashcardsByMaterial(userId, materialId);
    assert.strictEqual(cards.length, 0);

    const quizzes = models.getQuizzesByMaterial(userId, materialId);
    assert.strictEqual(quizzes.length, 0);
  });

  t.after(() => {
    const db = require('../src/database/init');
    db.close();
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
