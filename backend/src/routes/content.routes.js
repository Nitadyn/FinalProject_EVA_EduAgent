const express = require('express');
const router = express.Router();
const authMiddleware = require('../middleware/auth');
const models = require('../database/models');
const contentService = require('../services/content.service');
const { sendSuccess, sendError, asyncHandler } = require('../utils/helpers');

// All routes require authentication
router.use(authMiddleware);

// POST /generate/summary
router.post(
  '/generate/summary',
  asyncHandler(async (req, res) => {
    const { materialId } = req.body;
    const userId = req.user.id;

    if (!materialId) {
      return sendError(res, 'materialId is required.', 400);
    }

    // Validate materialId belongs to user
    const material = await models.getMaterialById(materialId);
    if (!material || material.user_id !== userId) {
      return sendError(res, 'Material not found.', 404);
    }

    const summary = await contentService.generateAndSaveSummary(userId, materialId);

    // Log activity
    await models.logActivity(userId, 'summary', materialId);

    return sendSuccess(res, { summary });
  })
);

// POST /generate/flashcards
router.post(
  '/generate/flashcards',
  asyncHandler(async (req, res) => {
    const { materialId, count } = req.body;
    const userId = req.user.id;

    if (!materialId) {
      return sendError(res, 'materialId is required.', 400);
    }

    // Validate materialId belongs to user
    const material = await models.getMaterialById(materialId);
    if (!material || material.user_id !== userId) {
      return sendError(res, 'Material not found.', 404);
    }

    const flashcards = await contentService.generateAndSaveFlashcards(userId, materialId, count || 10);

    // Log activity
    await models.logActivity(userId, 'flashcard', materialId);

    return sendSuccess(res, { flashcards });
  })
);

// POST /generate/quiz
router.post(
  '/generate/quiz',
  asyncHandler(async (req, res) => {
    const { materialId, count } = req.body;
    const userId = req.user.id;

    if (!materialId) {
      return sendError(res, 'materialId is required.', 400);
    }

    // Validate materialId belongs to user
    const material = await models.getMaterialById(materialId);
    if (!material || material.user_id !== userId) {
      return sendError(res, 'Material not found.', 404);
    }

    const questions = await contentService.generateAndSaveQuiz(userId, materialId, count || 5);

    // Log activity
    await models.logActivity(userId, 'quiz', materialId);

    return sendSuccess(res, { questions });
  })
);

// GET /saved/summary/:materialId
router.get(
  '/saved/summary/:materialId',
  asyncHandler(async (req, res) => {
    const userId = req.user.id;
    const { materialId } = req.params;

    const summary = await models.getSummaryByMaterial(userId, materialId);
    if (!summary) {
      return sendError(res, 'Summary not found for this material.', 404);
    }

    return sendSuccess(res, { summary });
  })
);

// GET /saved/flashcards/:materialId
router.get(
  '/saved/flashcards/:materialId',
  asyncHandler(async (req, res) => {
    const userId = req.user.id;
    const { materialId } = req.params;

    const flashcards = await models.getFlashcardsByMaterial(userId, materialId);
    if (!flashcards || flashcards.length === 0) {
      return sendError(res, 'Flashcards not found.', 404);
    }

    return sendSuccess(res, { flashcards });
  })
);

// GET /saved/quizzes/:materialId
router.get(
  '/saved/quizzes/:materialId',
  asyncHandler(async (req, res) => {
    const userId = req.user.id;
    const { materialId } = req.params;

    const questions = await models.getQuizzesByMaterial(userId, materialId);
    if (!questions || questions.length === 0) {
      return sendError(res, 'Quizzes not found.', 404);
    }

    return sendSuccess(res, { questions });
  })
);

module.exports = router;
