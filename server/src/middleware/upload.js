/**
 * upload.js
 * 文件上传中间件配置
 */

const multer = require('multer');
const path = require('path');
const fs = require('fs');

// 确保上传目录存在
const uploadDir = path.join(__dirname, '../../uploads/videos');
console.log('[Upload] 上传目录路径:', uploadDir);

try {
  if (!fs.existsSync(uploadDir)) {
    console.log('[Upload] 创建上传目录:', uploadDir);
    fs.mkdirSync(uploadDir, { recursive: true });
  }
  console.log('[Upload] 上传目录已就绪:', uploadDir);
  
  // 验证目录权限
  fs.accessSync(uploadDir, fs.constants.W_OK);
  console.log('[Upload] 上传目录可写');
} catch (error) {
  console.error('[Upload] 上传目录创建或权限检查失败:', error);
  throw new Error(`无法创建或访问上传目录: ${error.message}`);
}

// 配置存储
const storage = multer.diskStorage({
  destination: (req, file, cb) => {
    cb(null, uploadDir);
  },
  filename: (req, file, cb) => {
    // 生成唯一文件名：时间戳_随机数_原文件名
    const uniqueSuffix = Date.now() + '_' + Math.round(Math.random() * 1E9);
    const ext = path.extname(file.originalname);
    cb(null, `video_${uniqueSuffix}${ext}`);
  }
});

// 文件过滤器（只允许视频文件）
const fileFilter = (req, file, cb) => {
  const allowedTypes = /mp4|avi|mov|wmv|flv|mkv|webm/;
  const extname = allowedTypes.test(path.extname(file.originalname).toLowerCase());
  const mimetype = allowedTypes.test(file.mimetype);

  if (extname && mimetype) {
    cb(null, true);
  } else {
    cb(new Error('只允许上传视频文件（mp4, avi, mov等）'), false);
  }
};

// 配置multer
const upload = multer({
  storage: storage,
  limits: {
    fileSize: 500 * 1024 * 1024 // 限制500MB
  },
  fileFilter: fileFilter
});

module.exports = upload;

