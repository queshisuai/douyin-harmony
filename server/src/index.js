/**
 * index.js
 * 服务器入口文件
 */

// 首先加载环境变量（必须在其他require之前）
const path = require('path');
require('dotenv').config({ path: path.join(__dirname, '../.env') });

// 验证关键环境变量
if (!process.env.JWT_SECRET) {
  console.error('❌ [Config] JWT_SECRET is not set!');
  console.error('💡 Please check .env file in server directory');
  console.error('💡 Current .env path:', path.join(__dirname, '../.env'));
  process.exit(1);
}

console.log('✅ [Config] Environment variables loaded');
console.log('✅ [Config] JWT_SECRET:', process.env.JWT_SECRET ? '已设置' : '未设置');

const express = require('express');
const cors = require('cors');
const bodyParser = require('body-parser');

const app = express();
const PORT = process.env.PORT || 3000;

// 中间件
app.use(cors({
  origin: '*', // 允许所有来源（开发环境）
  methods: ['GET', 'POST', 'PUT', 'DELETE', 'OPTIONS'],
  allowedHeaders: ['Content-Type', 'Authorization'],
  credentials: true
})); // 允许跨域（支持HarmonyOS真机调试）
app.use(bodyParser.json());
app.use(bodyParser.urlencoded({ extended: true }));

// 静态文件服务（用于访问上传的视频和封面）
// 必须在API路由之前注册，确保静态文件请求优先处理
const uploadsPath = path.join(__dirname, '../uploads');
console.log('[Server] 静态文件目录:', uploadsPath);

// 检查目录是否存在
const fs = require('fs');
if (!fs.existsSync(uploadsPath)) {
  console.warn('[Server] ⚠️ 上传目录不存在，正在创建:', uploadsPath);
  fs.mkdirSync(uploadsPath, { recursive: true });
  // 创建子目录
  fs.mkdirSync(path.join(uploadsPath, 'videos'), { recursive: true });
  fs.mkdirSync(path.join(uploadsPath, 'covers'), { recursive: true });
  fs.mkdirSync(path.join(uploadsPath, 'avatars'), { recursive: true });
  console.log('[Server] ✅ 上传目录创建成功');
}

// 配置静态文件服务（使用简单配置，避免选项冲突）
app.use('/uploads', express.static(uploadsPath));

// 请求日志中间件
app.use((req, res, next) => {
  console.log(`[${new Date().toISOString()}] ${req.method} ${req.path}`);
  next();
});

// 路由
app.use('/api/auth', require('./routes/auth'));
app.use('/api/videos', require('./routes/videos'));
app.use('/api/comments', require('./routes/comments'));
app.use('/api/users', require('./routes/users'));
app.use('/api/messages', require('./routes/messages'));

// 健康检查
app.get('/health', (req, res) => {
  res.json({
    code: 200,
    message: '服务运行正常',
    data: {
      timestamp: new Date().toISOString()
    }
  });
});

// 404处理（排除静态文件请求）
app.use((req, res) => {
  // 如果是静态文件请求（/uploads/），返回404页面而不是JSON
  if (req.path.startsWith('/uploads/')) {
    console.warn(`[Server] 404 - 静态文件不存在: ${req.path}`);
    console.warn(`[Server] 静态文件目录: ${uploadsPath}`);
    console.warn(`[Server] 请求的文件路径: ${req.path.replace('/uploads/', '')}`);
    res.status(404).send(`File not found: ${req.path}`);
    return;
  }
  
  // API请求返回JSON格式的404
  res.status(404).json({
    code: 404,
    message: '接口不存在',
    data: null
  });
});

// 错误处理
app.use((err, req, res, next) => {
  console.error('[Server] Error:', err);
  res.status(500).json({
    code: 500,
    message: '服务器内部错误',
    data: null
  });
});

// 测试数据库连接
const { pool } = require('./config/database');
pool.query('SELECT NOW()')
  .then(() => {
    console.log(`[Database] ✅ Connected to ${process.env.DB_NAME}@${process.env.DB_HOST}:${process.env.DB_PORT}`);
    
    // 启动服务器
    app.listen(PORT, '0.0.0.0', () => {
      console.log('===========================================');
      console.log(`🚀 Server is running on http://0.0.0.0:${PORT}`);
      console.log(`📡 API Base URL: http://localhost:${PORT}/api`);
      console.log(`🌍 Environment: ${process.env.NODE_ENV || 'development'}`);
      console.log(`💾 Database: ${process.env.DB_NAME}@${process.env.DB_HOST}:${process.env.DB_PORT}`);
      console.log('===========================================');
      console.log('\n📝 可用接口（示例）:');
      console.log('   POST /api/auth/register      - 用户注册');
      console.log('   POST /api/auth/login         - 用户登录');
      console.log('   GET  /api/auth/me            - 获取当前用户');
      console.log('   GET  /api/videos/list        - 视频推荐列表');
      console.log('   POST /api/videos/upload      - 上传视频文件');
      console.log('   POST /api/videos             - 发布视频元数据');
      console.log('   GET  /api/users/:id          - 获取用户信息');
      console.log('   POST /api/users/:id/follow   - 关注用户');
      console.log('   GET  /api/comments/:id       - 获取视频评论');
      console.log('   POST /api/comments/:id       - 发表评论');
      console.log('   GET  /health                 - 健康检查');
      console.log('===========================================\n');
    });
  })
  .catch((error) => {
    console.error('❌ [Database] Connection failed:', error.message);
    console.error('\n💡 请检查:');
    console.error('   1. PostgreSQL服务是否启动');
    console.error('   2. 数据库配置是否正确（.env文件）');
    console.error('   3. 数据库是否存在（执行 database/init.sql）');
    console.error('\n运行检查脚本: node check-setup.js');
    process.exit(1);
  });

