const express = require('express');
const router = express.Router();
const authMiddleware = require('../middleware/auth');
const models = require('../database/models');
const ragService = require('../services/rag.service');
const geminiService = require('../services/gemini.service');
const { sendSuccess, sendError, asyncHandler } = require('../utils/helpers');

// All routes require authentication
router.use(authMiddleware);

// POST /send
router.post(
  '/send',
  asyncHandler(async (req, res) => {
    const { message, materialId, sessionId } = req.body;
    const userId = req.user.id;

    // Validate required fields
    if (!message || !materialId) {
      return sendError(res, 'Message and materialId are required.', 400);
    }

    // Validate materialId exists and belongs to user
    const material = await models.getMaterialById(materialId);
    if (!material || material.user_id !== userId) {
      return sendError(res, 'Material not found.', 404);
    }

    // If no sessionId, create new chat session
    let currentSessionId = sessionId;
    if (!currentSessionId) {
      const title = message.substring(0, 50);
      const session = await models.createChatSession(userId, materialId, title);
      currentSessionId = session.id;
    }

    // Save user message to DB
    await models.addChatMessage(currentSessionId, 'user', message);

    // Retrieve context from RAG
    const context = await ragService.retrieveContext(message, materialId);

    // Get AI response
    const reply = await geminiService.chatWithContext(message, context);

    // Save AI response to DB
    await models.addChatMessage(currentSessionId, 'assistant', reply);

    // Log study activity
    await models.logActivity(userId, 'chat', materialId);

    return sendSuccess(res, { reply, sessionId: currentSessionId });
  })
);

// GET /history/:materialId
router.get(
  '/history/:materialId',
  asyncHandler(async (req, res) => {
    const userId = req.user.id;
    const { materialId } = req.params;

    // Validate materialId belongs to user
    const material = await models.getMaterialById(materialId);
    if (!material || material.user_id !== userId) {
      return sendError(res, 'Material not found.', 404);
    }

    const sessions = await models.getChatHistory(userId, materialId);

    return sendSuccess(res, { sessions });
  })
);

// GET /sessions
router.get(
  '/sessions',
  asyncHandler(async (req, res) => {
    const userId = req.user.id;
    const sessions = await models.getChatSessionsByUser(userId);

    return sendSuccess(res, { sessions });
  })
);

module.exports = router;
