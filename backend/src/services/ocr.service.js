const { createWorker } = require('tesseract.js');

/**
 * OCR Service - Extracts text from images using Tesseract.js
 * Supports English and Indonesian languages.
 */

/**
 * Extract text content from an image file using Tesseract OCR.
 * @param {string} imagePath - Absolute path to the image file.
 * @returns {Promise<string>} Extracted text from the image.
 * @throws {Error} If OCR processing fails or the image cannot be read.
 */
async function extractTextFromImage(imagePath) {
  console.log(`[OCR] Starting text extraction from: ${imagePath}`);
  let worker;

  try {
    worker = await createWorker('eng+ind'); // English + Indonesian
    const {
      data: { text },
    } = await worker.recognize(imagePath);

    const trimmed = text.trim();
    console.log(
      `[OCR] Successfully extracted ${trimmed.length} characters from image.`,
    );
    return trimmed;
  } catch (error) {
    console.error(`[OCR] Failed to extract text from image: ${error.message}`);
    throw new Error(`OCR processing failed: ${error.message}`);
  } finally {
    if (worker) {
      try {
        await worker.terminate();
        console.log('[OCR] Worker terminated.');
      } catch (terminateError) {
        console.warn(
          `[OCR] Warning: failed to terminate worker: ${terminateError.message}`,
        );
      }
    }
  }
}

module.exports = { extractTextFromImage };
