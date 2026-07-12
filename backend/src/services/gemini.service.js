const { GoogleGenAI } = require('@google/genai');
const config = require('../config');
const {
  buildChatPrompt,
  buildSummaryPrompt,
  buildFlashcardPrompt,
  buildQuizPrompt,
} = require('../utils/prompt');

/**
 * Gemini AI Service - Interfaces with Google Gemini 2.0 Flash
 * for chat, summary, flashcard, and quiz generation.
 */

const MODEL_NAME = 'gemini-2.5-flash';

const ai = new GoogleGenAI({ apiKey: config.GEMINI_API_KEY });

/**
 * Send a chat message with RAG context to Gemini and return the response.
 * @param {string} userMessage - The user's chat message.
 * @param {string} context - Retrieved context from the vector store.
 * @returns {Promise<string>} The AI-generated response text.
 */
async function chatWithContext(userMessage, context) {
  console.log('[Gemini] Generating chat response...');
  try {
    const prompt = buildChatPrompt(context, userMessage);
    const response = await ai.models.generateContent({
      model: MODEL_NAME,
      contents: prompt,
    });
    console.log('[Gemini] Chat response generated successfully.');
    return response.text;
  } catch (error) {
    console.error(`[Gemini] Chat generation failed: ${error.message}`);
    throw new Error(`Failed to generate chat response: ${error.message}`);
  }
}

/**
 * Generate a summary of the provided context.
 * @param {string} context - The text content to summarize.
 * @returns {Promise<string>} The AI-generated summary.
 */
async function generateSummary(context) {
  console.log('[Gemini] Generating summary...');
  try {
    const prompt = buildSummaryPrompt(context);
    const response = await ai.models.generateContent({
      model: MODEL_NAME,
      contents: prompt,
    });
    console.log('[Gemini] Summary generated successfully.');
    return response.text;
  } catch (error) {
    console.error(`[Gemini] Summary generation failed: ${error.message}`);
    throw new Error(`Failed to generate summary: ${error.message}`);
  }
}

/**
 * Generate flashcards from the provided context.
 * @param {string} context - The text content to generate flashcards from.
 * @param {number} [count=10] - Number of flashcards to generate.
 * @returns {Promise<Array>} Array of flashcard objects.
 */
async function generateFlashcards(context, count = 10) {
  console.log(`[Gemini] Generating ${count} flashcards...`);
  try {
    const prompt = buildFlashcardPrompt(context, count);
    const response = await ai.models.generateContent({
      model: MODEL_NAME,
      contents: prompt,
    });

    const text = response.text;
    // Parse JSON array from response, handling potential markdown code blocks
    const jsonMatch = text.match(/\[.*\]/s);
    if (!jsonMatch) {
      console.error('[Gemini] Could not find JSON array in flashcard response.');
      throw new Error('Failed to parse flashcards from AI response');
    }

    const flashcards = JSON.parse(jsonMatch[0]);
    console.log(
      `[Gemini] Successfully generated ${flashcards.length} flashcards.`,
    );
    return flashcards;
  } catch (error) {
    if (error.message.includes('Failed to parse flashcards')) {
      throw error;
    }
    console.error(
      `[Gemini] Flashcard generation failed: ${error.message}`,
    );
    throw new Error(`Failed to generate flashcards: ${error.message}`);
  }
}

/**
 * Generate a quiz from the provided context.
 * @param {string} context - The text content to generate quiz questions from.
 * @param {number} [count=5] - Number of quiz questions to generate.
 * @returns {Promise<Array>} Array of quiz question objects.
 */
async function generateQuiz(context, count = 5) {
  console.log(`[Gemini] Generating ${count} quiz questions...`);
  try {
    const prompt = buildQuizPrompt(context, count);
    const response = await ai.models.generateContent({
      model: MODEL_NAME,
      contents: prompt,
    });

    const text = response.text;
    // Parse JSON array from response, handling potential markdown code blocks
    const jsonMatch = text.match(/\[.*\]/s);
    if (!jsonMatch) {
      console.error('[Gemini] Could not find JSON array in quiz response.');
      throw new Error('Failed to parse quiz from AI response');
    }

    const quiz = JSON.parse(jsonMatch[0]);
    console.log(
      `[Gemini] Successfully generated ${quiz.length} quiz questions.`,
    );
    return quiz;
  } catch (error) {
    if (error.message.includes('Failed to parse quiz')) {
      throw error;
    }
    console.error(`[Gemini] Quiz generation failed: ${error.message}`);
    throw new Error(`Failed to generate quiz: ${error.message}`);
  }
}

module.exports = {
  chatWithContext,
  generateSummary,
  generateFlashcards,
  generateQuiz,
};
