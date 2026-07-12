const { retrieveContext, getAllChunks } = require('./rag.service');
const geminiService = require('./gemini.service');
const models = require('../database/models');

/**
 * Content Service - Orchestrates RAG retrieval + Gemini generation + DB persistence.
 * Provides high-level functions for generating summaries, flashcards, and quizzes.
 */

/** Maximum characters of context to send to Gemini to stay within token limits. */
const MAX_CONTEXT_LENGTH = 8000;

/**
 * Truncate context to a safe length for the AI model.
 * @param {string} context - The raw context string.
 * @returns {string} Truncated context.
 */
function truncateContext(context) {
  if (context.length <= MAX_CONTEXT_LENGTH) {
    return context;
  }
  console.log(
    `[Content] Truncating context from ${context.length} to ${MAX_CONTEXT_LENGTH} characters.`,
  );
  return context.substring(0, MAX_CONTEXT_LENGTH);
}

/**
 * Generate a summary from the material's content and save it to the database.
 *
 * @param {string} userId - ID of the user.
 * @param {string} materialId - ID of the learning material.
 * @returns {Promise<string>} The generated summary text.
 */
async function generateAndSaveSummary(userId, materialId) {
  console.log(
    `[Content] Generating summary for userId=${userId}, materialId=${materialId}`,
  );

  try {
    // 1. Get all chunks from the material
    const chunks = await getAllChunks(materialId);
    const rawContext = chunks.map(doc => doc.pageContent).join('\n\n');

    if (!rawContext || rawContext.trim().length === 0) {
      throw new Error('No content available to generate a summary.');
    }

    // 2. Truncate to stay within token limits
    const context = truncateContext(rawContext);

    // 3. Generate summary via Gemini
    const summary = await geminiService.generateSummary(context);

    // 4. Save to database
    await models.saveSummary(userId, materialId, summary);
    console.log('[Content] Summary saved to database.');

    return summary;
  } catch (error) {
    console.error(
      `[Content] Summary generation failed: ${error.message}`,
    );
    throw new Error(`Failed to generate and save summary: ${error.message}`);
  }
}

/**
 * Generate flashcards from the material's content and save them to the database.
 * Deletes any existing flashcards for this material before saving.
 *
 * @param {string} userId - ID of the user.
 * @param {string} materialId - ID of the learning material.
 * @param {number} [count=10] - Number of flashcards to generate.
 * @returns {Promise<Array>} Array of generated flashcard objects.
 */
async function generateAndSaveFlashcards(userId, materialId, count = 10) {
  console.log(
    `[Content] Generating ${count} flashcards for userId=${userId}, materialId=${materialId}`,
  );

  try {
    // 1. Get all chunks from the material
    const chunks = await getAllChunks(materialId);
    const rawContext = chunks.map(doc => doc.pageContent).join('\n\n');

    if (!rawContext || rawContext.trim().length === 0) {
      throw new Error('No content available to generate flashcards.');
    }

    // 2. Truncate to stay within token limits
    const context = truncateContext(rawContext);

    // 3. Generate flashcards via Gemini
    const flashcards = await geminiService.generateFlashcards(context, count);

    // 4. Delete existing flashcards for this material
    await models.deleteFlashcardsByMaterial(userId, materialId);
    console.log('[Content] Existing flashcards deleted.');

    // 5. Save new flashcards to database
    await models.saveFlashcards(userId, materialId, flashcards);
    console.log(
      `[Content] ${flashcards.length} flashcards saved to database.`,
    );

    return flashcards;
  } catch (error) {
    console.error(
      `[Content] Flashcard generation failed: ${error.message}`,
    );
    throw new Error(
      `Failed to generate and save flashcards: ${error.message}`,
    );
  }
}

/**
 * Generate a quiz from the material's content and save it to the database.
 * Deletes any existing quizzes for this material before saving.
 *
 * @param {string} userId - ID of the user.
 * @param {string} materialId - ID of the learning material.
 * @param {number} [count=5] - Number of quiz questions to generate.
 * @returns {Promise<Array>} Array of generated quiz question objects.
 */
async function generateAndSaveQuiz(userId, materialId, count = 5) {
  console.log(
    `[Content] Generating ${count} quiz questions for userId=${userId}, materialId=${materialId}`,
  );

  try {
    // 1. Get all chunks from the material
    const chunks = await getAllChunks(materialId);
    const rawContext = chunks.map(doc => doc.pageContent).join('\n\n');

    if (!rawContext || rawContext.trim().length === 0) {
      throw new Error('No content available to generate a quiz.');
    }

    // 2. Truncate to stay within token limits
    const context = truncateContext(rawContext);

    // 3. Generate quiz via Gemini
    const quiz = await geminiService.generateQuiz(context, count);

    // 4. Delete existing quizzes for this material
    await models.deleteQuizzesByMaterial(userId, materialId);
    console.log('[Content] Existing quizzes deleted.');

    // 5. Save new quiz to database
    await models.saveQuiz(userId, materialId, quiz);
    console.log(`[Content] ${quiz.length} quiz questions saved to database.`);

    return quiz;
  } catch (error) {
    console.error(
      `[Content] Quiz generation failed: ${error.message}`,
    );
    throw new Error(
      `Failed to generate and save quiz: ${error.message}`,
    );
  }
}

module.exports = {
  generateAndSaveSummary,
  generateAndSaveFlashcards,
  generateAndSaveQuiz,
};
