const express = require('express');
const router = express.Router();
const authMiddleware = require('../middleware/auth');
const models = require('../database/models');
const { sendSuccess, sendError, asyncHandler } = require('../utils/helpers');

// All routes require authentication
router.use(authMiddleware);

// POST /activity
router.post(
  '/activity',
  asyncHandler(async (req, res) => {
    const { activityType, materialId } = req.body;
    const userId = req.user.id;

    // Validate activityType
    const allowedTypes = ['chat', 'quiz', 'flashcard', 'summary'];
    if (!activityType || !allowedTypes.includes(activityType)) {
      return sendError(
        res,
        `Invalid activityType. Must be one of: ${allowedTypes.join(', ')}.`,
        400
      );
    }

    await models.logActivity(userId, activityType, materialId || null);

    return sendSuccess(res, { message: 'Activity logged' });
  })
);

// GET /
router.get(
  '/',
  asyncHandler(async (req, res) => {
    const userId = req.user.id;
    const stats = await models.getStudyStats(userId);

    return sendSuccess(res, {
      stats: {
        currentStreak: stats.currentStreak,
        lastActivityDate: stats.lastActivityDate,
        quizzesCompleted: stats.quizzesCompleted,
        flashcardsReviewed: stats.flashcardsReviewed,
        totalActivities: stats.totalActivities,
      },
    });
  })
);

// GET /history
router.get(
  '/history',
  asyncHandler(async (req, res) => {
    const userId = req.user.id;
    const days = parseInt(req.query.days, 10) || 30;

    const activities = await models.getActivityHistory(userId, days);

    return sendSuccess(res, { activities });
  })
);

module.exports = router;
