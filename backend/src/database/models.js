/**
 * Database Models and Query Functions (Pure JS JSON Database version)
 * 
 * Bypasses SQLite completely, utilizing a lightweight JSON file as the storage backend.
 * Provides identical function signatures and return types as the original SQLite version.
 */

const { readDb, writeDb } = require('./init');

// ==========================================
// 1. Users Queries
// ==========================================

function createUser(name, email, hashedPassword) {
  const db = readDb();
  
  // Check uniqueness (uniqueness constraint simulation)
  const exists = db.users.some(u => u.email.toLowerCase() === email.toLowerCase());
  if (exists) {
    throw new Error('UNIQUE constraint failed: users.email');
  }

  const newUser = {
    id: db.users.length > 0 ? Math.max(...db.users.map(u => u.id)) + 1 : 1,
    name,
    email,
    password: hashedPassword,
    created_at: new Date().toISOString()
  };

  db.users.push(newUser);
  writeDb(db);

  return {
    id: newUser.id,
    name: newUser.name,
    email: newUser.email
  };
}

function findUserByEmail(email) {
  const db = readDb();
  return db.users.find(u => u.email.toLowerCase() === email.toLowerCase()) || null;
}

function findUserById(id) {
  const db = readDb();
  const user = db.users.find(u => u.id === id);
  if (!user) return null;
  // Exclude password in the returned user object
  const { password, ...userWithoutPassword } = user;
  return userWithoutPassword;
}

// ==========================================
// 2. Materials Queries
// ==========================================

function createMaterial(userId, filename, originalName, fileType, chunkCount) {
  const db = readDb();
  
  const newMaterial = {
    id: db.materials.length > 0 ? Math.max(...db.materials.map(m => m.id)) + 1 : 1,
    user_id: userId,
    filename,
    original_name: originalName,
    file_type: fileType,
    chunk_count: chunkCount,
    uploaded_at: new Date().toISOString()
  };

  db.materials.push(newMaterial);
  writeDb(db);

  // Return formatted object matching sqlite properties
  return {
    id: newMaterial.id,
    userId: newMaterial.user_id,
    filename: newMaterial.filename,
    originalName: newMaterial.original_name,
    fileType: newMaterial.file_type,
    chunkCount: newMaterial.chunk_count
  };
}

function getMaterialsByUser(userId) {
  const db = readDb();
  return db.materials
    .filter(m => m.user_id === userId)
    .sort((a, b) => new Date(b.uploaded_at) - new Date(a.uploaded_at));
}

function getMaterialById(id, userId) {
  const db = readDb();
  const parsedId = typeof id === 'string' ? parseInt(id, 10) : id;
  
  const material = db.materials.find(m => m.id === parsedId) || null;
  if (!material) return null;
  
  if (userId !== undefined && userId !== null) {
    const parsedUserId = typeof userId === 'string' ? parseInt(userId, 10) : userId;
    if (material.user_id !== parsedUserId) return null;
  }
  
  return {
    ...material,
    userId: material.user_id,
    originalName: material.original_name,
    fileType: material.file_type,
    chunkCount: material.chunk_count
  };
}

function updateMaterial(id, updates) {
  const db = readDb();
  const materialIndex = db.materials.findIndex(m => m.id === id);
  if (materialIndex !== -1) {
    db.materials[materialIndex] = { ...db.materials[materialIndex], ...updates };
    writeDb(db);
    return true;
  }
  return false;
}

function deleteMaterial(id, userId) {
  const db = readDb();
  
  const initialLength = db.materials.length;
  db.materials = db.materials.filter(m => !(m.id === id && m.user_id === userId));
  
  const changes = initialLength - db.materials.length;
  
  if (changes > 0) {
    // Simulate CASCADE ON DELETE by deleting associated records
    db.chat_sessions = db.chat_sessions.filter(cs => !(cs.material_id === id && cs.user_id === userId));
    db.generated_flashcards = db.generated_flashcards.filter(f => !(f.material_id === id && f.user_id === userId));
    db.generated_quizzes = db.generated_quizzes.filter(q => !(q.material_id === id && q.user_id === userId));
    db.generated_summaries = db.generated_summaries.filter(s => !(s.material_id === id && s.user_id === userId));
    
    writeDb(db);
  }
  
  return changes;
}

// ==========================================
// 3. Chat Sessions & Messages Queries
// ==========================================

function createChatSession(userId, materialId, title) {
  const db = readDb();
  
  const newSession = {
    id: db.chat_sessions.length > 0 ? Math.max(...db.chat_sessions.map(s => s.id)) + 1 : 1,
    user_id: userId,
    material_id: materialId,
    title,
    created_at: new Date().toISOString(),
    updated_at: new Date().toISOString()
  };

  db.chat_sessions.push(newSession);
  writeDb(db);

  return newSession;
}

function getChatSessionsByMaterial(userId, materialId) {
  const db = readDb();
  return db.chat_sessions
    .filter(s => s.user_id === userId && s.material_id === materialId)
    .sort((a, b) => new Date(b.updated_at) - new Date(a.updated_at));
}

function getChatSessionsByUser(userId) {
  const db = readDb();
  return db.chat_sessions
    .filter(s => s.user_id === userId)
    .map(session => {
      const material = db.materials.find(m => m.id === session.material_id);
      return {
        ...session,
        material_name: material ? material.original_name : 'Unknown Material'
      };
    })
    .sort((a, b) => new Date(b.updated_at) - new Date(a.updated_at));
}

function addChatMessage(sessionId, role, content) {
  const db = readDb();
  
  const newMessage = {
    id: db.chat_messages.length > 0 ? Math.max(...db.chat_messages.map(m => m.id)) + 1 : 1,
    session_id: sessionId,
    role,
    content,
    created_at: new Date().toISOString()
  };

  db.chat_messages.push(newMessage);

  // Update chat session timestamp
  const session = db.chat_sessions.find(s => s.id === sessionId);
  if (session) {
    session.updated_at = new Date().toISOString();
  }

  writeDb(db);
  return { role, content, created_at: newMessage.created_at };
}

function getChatMessages(sessionId) {
  const db = readDb();
  return db.chat_messages
    .filter(m => m.session_id === sessionId)
    .sort((a, b) => new Date(a.created_at) - new Date(b.created_at))
    .map(m => ({
      role: m.role,
      content: m.content,
      created_at: m.created_at
    }));
}

function getChatSessionById(id, userId) {
  const db = readDb();
  return db.chat_sessions.find(s => s.id === id && s.user_id === userId) || null;
}

function getChatHistory(userId, materialId) {
  const sessions = getChatSessionsByMaterial(userId, materialId);
  return sessions.map(session => {
    const messages = getChatMessages(session.id);
    return {
      id: session.id,
      title: session.title,
      created_at: session.created_at,
      updated_at: session.updated_at,
      messages
    };
  });
}

// ==========================================
// 4. Flashcards Queries
// ==========================================

function saveFlashcards(userId, materialId, flashcardsArray) {
  const db = readDb();
  
  // Delete existing first
  db.generated_flashcards = db.generated_flashcards.filter(
    f => !(f.user_id === userId && f.material_id === materialId)
  );

  let nextId = db.generated_flashcards.length > 0 
    ? Math.max(...db.generated_flashcards.map(f => f.id)) + 1 
    : 1;

  for (const card of flashcardsArray) {
    db.generated_flashcards.push({
      id: nextId++,
      user_id: userId,
      material_id: materialId,
      front: card.front,
      back: card.back,
      created_at: new Date().toISOString()
    });
  }

  writeDb(db);
  return getFlashcardsByMaterial(userId, materialId);
}

function getFlashcardsByMaterial(userId, materialId) {
  const db = readDb();
  return db.generated_flashcards
    .filter(f => f.user_id === userId && f.material_id === materialId)
    .map(f => ({
      id: f.id,
      front: f.front,
      back: f.back,
      created_at: f.created_at
    }));
}

function deleteFlashcardsByMaterial(userId, materialId) {
  const db = readDb();
  const initialLength = db.generated_flashcards.length;
  db.generated_flashcards = db.generated_flashcards.filter(
    f => !(f.user_id === userId && f.material_id === materialId)
  );
  writeDb(db);
  return initialLength - db.generated_flashcards.length;
}

// ==========================================
// 5. Quizzes Queries
// ==========================================

function saveQuiz(userId, materialId, questionsArray) {
  const db = readDb();
  
  // Delete existing first
  db.generated_quizzes = db.generated_quizzes.filter(
    q => !(q.user_id === userId && q.material_id === materialId)
  );

  let nextId = db.generated_quizzes.length > 0 
    ? Math.max(...db.generated_quizzes.map(q => q.id)) + 1 
    : 1;

  for (const q of questionsArray) {
    const optionsJson = Array.isArray(q.options) ? JSON.stringify(q.options) : q.options;
    db.generated_quizzes.push({
      id: nextId++,
      user_id: userId,
      material_id: materialId,
      question: q.question,
      options: optionsJson,
      correct_answer: q.correctAnswer || q.correct_answer,
      created_at: new Date().toISOString()
    });
  }

  writeDb(db);
  return getQuizzesByMaterial(userId, materialId);
}

function getQuizzesByMaterial(userId, materialId) {
  const db = readDb();
  return db.generated_quizzes
    .filter(q => q.user_id === userId && q.material_id === materialId)
    .map(q => {
      let parsedOptions = [];
      try {
        parsedOptions = JSON.parse(q.options);
      } catch (e) {
        parsedOptions = q.options;
      }
      return {
        id: q.id,
        question: q.question,
        options: parsedOptions,
        correctAnswer: q.correct_answer,
        created_at: q.created_at
      };
    });
}

function deleteQuizzesByMaterial(userId, materialId) {
  const db = readDb();
  const initialLength = db.generated_quizzes.length;
  db.generated_quizzes = db.generated_quizzes.filter(
    q => !(q.user_id === userId && q.material_id === materialId)
  );
  writeDb(db);
  return initialLength - db.generated_quizzes.length;
}

// ==========================================
// 6. Summaries Queries
// ==========================================

function saveSummary(userId, materialId, content) {
  const db = readDb();
  
  // Delete existing first
  db.generated_summaries = db.generated_summaries.filter(
    s => !(s.user_id === userId && s.material_id === materialId)
  );

  const nextId = db.generated_summaries.length > 0 
    ? Math.max(...db.generated_summaries.map(s => s.id)) + 1 
    : 1;

  db.generated_summaries.push({
    id: nextId,
    user_id: userId,
    material_id: materialId,
    content,
    created_at: new Date().toISOString()
  });

  writeDb(db);
  return { user_id: userId, material_id: materialId, content };
}

function getSummaryByMaterial(userId, materialId) {
  const db = readDb();
  const summary = db.generated_summaries.find(
    s => s.user_id === userId && s.material_id === materialId
  );
  return summary || undefined;
}

// ==========================================
// 7. Study Activities & Streak Queries
// ==========================================

function getLocalDateString(date = new Date()) {
  const year = date.getFullYear();
  const month = String(date.getMonth() + 1).padStart(2, '0');
  const day = String(date.getDate()).padStart(2, '0');
  return `${year}-${month}-${day}`;
}

function logActivity(userId, activityType, materialId = null) {
  const db = readDb();
  const todayStr = getLocalDateString();
  
  const newActivity = {
    id: db.study_activities.length > 0 ? Math.max(...db.study_activities.map(a => a.id)) + 1 : 1,
    user_id: userId,
    activity_type: activityType,
    material_id: materialId,
    activity_date: todayStr,
    created_at: new Date().toISOString()
  };

  db.study_activities.push(newActivity);
  writeDb(db);

  return {
    id: newActivity.id,
    userId: newActivity.user_id,
    activityType: newActivity.activity_type,
    materialId: newActivity.material_id,
    activityDate: newActivity.activity_date
  };
}

function calculateStreak(activityDates) {
  const todayStr = getLocalDateString();
  let streak = 0;
  let checkDate = new Date();
  
  const hasTodayActivity = activityDates.includes(todayStr);

  if (!hasTodayActivity) {
    checkDate.setDate(checkDate.getDate() - 1);
    const yesterdayStr = getLocalDateString(checkDate);
    if (!activityDates.includes(yesterdayStr)) {
      return 0;
    }
  }

  // Count consecutive days backward
  while (true) {
    const checkStr = getLocalDateString(checkDate);
    if (activityDates.includes(checkStr)) {
      streak++;
      checkDate.setDate(checkDate.getDate() - 1);
    } else {
      break;
    }
  }
  return streak;
}

function getStudyStats(userId) {
  const db = readDb();
  const todayStr = getLocalDateString();
  
  // Get all unique activity dates for this user, sorted DESC
  const userActivities = db.study_activities.filter(
    a => a.user_id === userId && a.activity_date <= todayStr
  );
  
  const uniqueDates = [...new Set(userActivities.map(a => a.activity_date))]
    .sort((a, b) => new Date(b) - new Date(a));
  
  const currentStreak = calculateStreak(uniqueDates);
  
  const quizzesCompleted = db.study_activities.filter(
    a => a.user_id === userId && a.activity_type === 'quiz'
  ).length;

  const flashcardsReviewed = db.study_activities.filter(
    a => a.user_id === userId && a.activity_type === 'flashcard'
  ).length;

  const lastActivityDate = uniqueDates.length > 0 ? uniqueDates[0] : null;

  return {
    currentStreak,
    lastActivityDate,
    quizzesCompleted,
    flashcardsReviewed,
    totalActivities: uniqueDates.length
  };
}

function getActivityHistory(userId, days = 30) {
  const db = readDb();
  return db.study_activities
    .filter(a => a.user_id === userId)
    .map(sa => {
      const material = sa.material_id ? db.materials.find(m => m.id === sa.material_id) : null;
      return {
        id: sa.id,
        user_id: sa.user_id,
        activity_type: sa.activity_type,
        material_id: sa.material_id,
        activity_date: sa.activity_date,
        created_at: sa.created_at,
        material_name: material ? material.original_name : null
      };
    })
    .sort((a, b) => new Date(b.created_at) - new Date(a.created_at))
    .slice(0, days);
}

module.exports = {
  createUser,
  findUserByEmail,
  findUserById,
  createMaterial,
  updateMaterial,
  getMaterialsByUser,
  getMaterialById,
  deleteMaterial,
  createChatSession,
  getChatSessionsByMaterial,
  getChatSessionsByUser,
  addChatMessage,
  getChatMessages,
  getChatSessionById,
  getChatHistory,
  saveFlashcards,
  getFlashcardsByMaterial,
  deleteFlashcardsByMaterial,
  saveQuiz,
  getQuizzesByMaterial,
  deleteQuizzesByMaterial,
  saveSummary,
  getSummaryByMaterial,
  logActivity,
  getStudyStats,
  getActivityHistory
};
