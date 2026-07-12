const express = require('express');
const router = express.Router();
const path = require('path');
const fs = require('fs');
const authMiddleware = require('../middleware/auth');
const upload = require('../middleware/upload');
const models = require('../database/models');
const ragService = require('../services/rag.service');
const contentService = require('../services/content.service');
const { sendSuccess, sendError, asyncHandler } = require('../utils/helpers');

// All routes require authentication
router.use(authMiddleware);

// POST /upload
router.post(
  '/upload',
  upload.single('file'),
  asyncHandler(async (req, res) => {
    if (!req.file) {
      return sendError(res, 'No file uploaded.', 400);
    }

    const userId = req.user.id;
    const filePath = req.file.path;
    const originalName = req.file.originalname;
    const ext = path.extname(originalName).toLowerCase();
    let fileType = 'image'; // default fallback for OCR
    if (req.file.mimetype === 'application/pdf' || ext === '.pdf') {
      fileType = 'pdf';
    } else if (req.file.mimetype === 'application/vnd.openxmlformats-officedocument.wordprocessingml.document' || 
               req.file.mimetype === 'application/msword' || 
               ext === '.docx' || ext === '.doc') {
      fileType = 'docx';
    } else if (req.file.mimetype === 'application/vnd.openxmlformats-officedocument.presentationml.presentation' || 
               req.file.mimetype === 'application/vnd.ms-powerpoint' || 
               ext === '.pptx' || ext === '.ppt') {
      fileType = 'pptx';
    }

    let material;
    try {
      // Create material record in DB
      material = await models.createMaterial(
        userId,
        req.file.filename,
        originalName,
        fileType,
        0 // initial chunk count
      );

      // Process document with RAG service
      const chunkCount = await ragService.processDocument(filePath, fileType, userId, material.id);

      // Update material chunk_count in DB
      await models.updateMaterial(material.id, { chunk_count: chunkCount });

      // Auto-generate quiz in background (non-blocking)
      contentService.generateAndSaveQuiz(userId, material.id, 5)
        .then(() => console.log(`[Auto] Quiz generated for material ${material.id}`))
        .catch(err => console.error(`[Auto] Quiz generation failed:`, err.message));

      // Get full updated material
      const fullMaterial = await models.getMaterialById(material.id);

      return sendSuccess(
        res,
        {
          message: 'Material uploaded and processed',
          material: {
            id: fullMaterial.id,
            user_id: fullMaterial.user_id,
            filename: fullMaterial.filename,
            original_name: fullMaterial.original_name,
            file_type: fullMaterial.file_type,
            chunk_count: fullMaterial.chunk_count,
            uploaded_at: fullMaterial.uploaded_at,
          },
        },
        201
      );
    } catch (error) {
      // Clean up: delete uploaded file
      if (fs.existsSync(filePath)) {
        fs.unlinkSync(filePath);
      }

      // Clean up: delete DB record if it was created
      if (material && material.id) {
        try {
          models.deleteMaterial(material.id, userId);
        } catch (e) {
          // Ignore error during cleanup
        }
      }

      throw error;
    }
  })
);

// GET /list
router.get(
  '/list',
  asyncHandler(async (req, res) => {
    const userId = req.user.id;
    const materials = await models.getMaterialsByUser(userId);

    return sendSuccess(res, { materials });
  })
);

// DELETE /:id
router.delete(
  '/:id',
  asyncHandler(async (req, res) => {
    const userId = req.user.id;
    const materialId = req.params.id;

    // Find material and verify ownership
    const material = await models.getMaterialById(materialId);
    if (!material || material.user_id !== userId) {
      return sendError(res, 'Material not found.', 404);
    }

    // Delete material from DB
    await models.deleteMaterial(materialId, userId);

    // Delete vector store for this material
    await ragService.deleteVectorStore(materialId).catch(() => {});

    // Delete the uploaded file if it exists
    if (material.file_path && fs.existsSync(material.file_path)) {
      fs.unlinkSync(material.file_path);
    }

    return sendSuccess(res, { message: 'Material deleted' });
  })
);

module.exports = router;
