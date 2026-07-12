const express = require('express');
const router = express.Router();
const jwt = require('jsonwebtoken');
const config = require('../config');
const models = require('../database/models');
const { sendSuccess, sendError, asyncHandler, hashPassword, verifyPassword } = require('../utils/helpers');

// POST /register
router.post(
  '/register',
  asyncHandler(async (req, res) => {
    const { name, email, password } = req.body;

    // Validate required fields
    if (!name || !email || !password) {
      return sendError(res, 'Name, email, and password are required.', 400);
    }

    if (typeof password !== 'string' || password.length < 6) {
      return sendError(res, 'Password must be at least 6 characters.', 400);
    }

    // Check if email already exists
    const existingUser = models.findUserByEmail(email);
    if (existingUser) {
      return sendError(res, 'Email already registered.', 409);
    }

    // Hash password with built-in PBKDF2 helper
    const hashedPassword = hashPassword(password);

    // Create user in DB
    const user = models.createUser(name, email, hashedPassword);

    return sendSuccess(
      res,
      {
        message: 'Registration successful',
        user: { id: user.id, name: user.name, email: user.email },
      },
      201
    );
  })
);

// POST /login
router.post(
  '/login',
  asyncHandler(async (req, res) => {
    const { email, password } = req.body;

    // Validate required fields
    if (!email || !password) {
      return sendError(res, 'Email and password are required.', 400);
    }

    // Find user by email
    const user = models.findUserByEmail(email);
    if (!user) {
      return sendError(res, 'Invalid email or password.', 401);
    }

    // Verify password with built-in PBKDF2 helper
    const validPassword = verifyPassword(password, user.password);
    if (!validPassword) {
      return sendError(res, 'Invalid email or password.', 401);
    }

    // Create JWT token
    const token = jwt.sign(
      { id: user.id, email: user.email, name: user.name },
      config.JWT_SECRET,
      { expiresIn: '7d' }
    );

    return sendSuccess(res, {
      message: 'Login successful',
      token,
      user: { id: user.id, name: user.name, email: user.email },
    });
  })
);


module.exports = router;
