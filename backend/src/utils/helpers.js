/**
 * General-purpose utility helpers used across the application.
 *
 * - sanitizeFilename   – strips unsafe characters from user-supplied filenames
 * - sendSuccess        – sends a standardised JSON success response
 * - sendError          – sends a standardised JSON error response
 * - asyncHandler       – wraps async route handlers so rejected promises are
 *                        forwarded to Express error middleware automatically
 * - generateUniqueFilename – produces a collision-resistant filename by
 *                            prepending a timestamp
 */

const path = require('path');

/**
 * Remove any character that is not alphanumeric, dot, hyphen, or underscore.
 * Prevents directory-traversal and shell-injection via filenames.
 *
 * @param {string} name - Raw filename to sanitize.
 * @returns {string} Sanitized filename.
 */
function sanitizeFilename(name) {
  return name.replace(/[^a-zA-Z0-9._-]/g, '_');
}

/**
 * Send a JSON success response with a consistent shape.
 *
 * @param {import('express').Response} res - Express response object.
 * @param {object} data  - Payload to merge into the response body.
 * @param {number} [statusCode=200] - HTTP status code.
 */
function sendSuccess(res, data, statusCode = 200) {
  return res.status(statusCode).json({
    success: true,
    ...data,
  });
}

/**
 * Send a JSON error response with a consistent shape.
 *
 * @param {import('express').Response} res - Express response object.
 * @param {string} message - Human-readable error message.
 * @param {number} [statusCode=500] - HTTP status code.
 */
function sendError(res, message, statusCode = 500) {
  return res.status(statusCode).json({
    success: false,
    error: message,
  });
}

/**
 * Wrap an async Express route handler so that any thrown / rejected error is
 * automatically forwarded to the next() error-handling middleware.
 *
 * @param {Function} fn - Async route handler (req, res, next) => Promise.
 * @returns {Function} Standard Express middleware.
 */
function asyncHandler(fn) {
  return (req, res, next) => {
    Promise.resolve(fn(req, res, next)).catch(next);
  };
}

/**
 * Generate a unique, filesystem-safe filename by prepending a millisecond
 * timestamp to the sanitized original name.
 *
 * @param {string} originalName - The original filename (e.g. "My Notes.pdf").
 * @returns {string} Unique filename (e.g. "1720000000000_My_Notes.pdf").
 */
function generateUniqueFilename(originalName) {
  const ext = path.extname(originalName);
  const baseName = sanitizeFilename(path.basename(originalName, ext));
  return `${Date.now()}_${baseName}${ext}`;
}

const crypto = require('crypto');

/**
 * Hash a password using Node's built-in crypto module (PBKDF2).
 * Fast, secure, and has zero external dependencies.
 *
 * @param {string} password - Plain text password.
 * @returns {string} Salted hash in format "salt:hash".
 */
function hashPassword(password) {
  const salt = crypto.randomBytes(16).toString('hex');
  const hash = crypto.pbkdf2Sync(password, salt, 10000, 64, 'sha512').toString('hex');
  return `${salt}:${hash}`;
}

/**
 * Verify a password against a stored PBKDF2 hash.
 *
 * @param {string} password - Plain text password.
 * @param {string} storedHash - Stored hash in format "salt:hash".
 * @returns {boolean} True if password matches, false otherwise.
 */
function verifyPassword(password, storedHash) {
  if (!storedHash || !storedHash.includes(':')) return false;
  const [salt, hash] = storedHash.split(':');
  const checkHash = crypto.pbkdf2Sync(password, salt, 10000, 64, 'sha512').toString('hex');
  return hash === checkHash;
}

module.exports = {
  sanitizeFilename,
  sendSuccess,
  sendError,
  asyncHandler,
  generateUniqueFilename,
  hashPassword,
  verifyPassword
};

