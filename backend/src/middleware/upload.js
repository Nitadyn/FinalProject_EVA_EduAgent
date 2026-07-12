const multer = require('multer');
const path = require('path');
const fs = require('fs');
const config = require('../config');
const { generateUniqueFilename } = require('../utils/helpers');

// Ensure upload directory exists
const uploadDir = path.resolve(config.UPLOAD_PATH);
if (!fs.existsSync(uploadDir)) {
  fs.mkdirSync(uploadDir, { recursive: true });
}

const storage = multer.diskStorage({
  destination: (req, file, cb) => cb(null, uploadDir),
  filename: (req, file, cb) => cb(null, generateUniqueFilename(file.originalname)),
});

const fileFilter = (req, file, cb) => {
  const allowedMimes = [
    'application/pdf',
    'image/png',
    'image/jpeg',
    'image/jpg',
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'application/vnd.openxmlformats-officedocument.presentationml.presentation',
    'application/msword',
    'application/vnd.ms-powerpoint'
  ];
  const ext = path.extname(file.originalname).toLowerCase();
  const allowedExtensions = ['.pdf', '.png', '.jpg', '.jpeg', '.docx', '.pptx', '.doc', '.ppt'];

  if (allowedMimes.includes(file.mimetype) || allowedExtensions.includes(ext)) {
    cb(null, true);
  } else {
    cb(new Error('Format file tidak didukung. File yang diperbolehkan: PDF, PNG, JPG, JPEG, DOCX, PPTX, DOC, PPT.'), false);
  }
};

const upload = multer({
  storage,
  fileFilter,
  limits: { fileSize: config.MAX_FILE_SIZE_MB * 1024 * 1024 },
});

module.exports = upload;
