# TikTok Harmony 后端服务

## 快速开始

### 1. 安装依赖
```bash
npm install
```

### 2. 配置环境变量
复制 `.env.example` 为 `.env`：
```bash
cp .env.example .env
```

修改 `.env` 文件中的数据库配置。

### 3. 初始化数据库
```bash
psql -U postgres -d tiktok_harmony -f ../database/init.sql
```

### 4. 启动服务
```bash
# 开发模式
npm run dev

# 生产模式
npm start
```

服务将在 `http://localhost:3000` 启动

## API 端点

- `GET /health` - 健康检查
- `POST /api/auth/register` - 用户注册
- `POST /api/auth/login` - 用户登录
- `GET /api/auth/me` - 获取当前用户信息
- `GET /api/videos/list` - 获取视频列表
- `GET /api/videos/:id` - 获取视频详情
- `POST /api/videos` - 发布视频
- `POST /api/videos/:id/like` - 点赞视频
- `GET /api/comments/video/:videoId` - 获取评论列表
- `POST /api/comments` - 创建评论
- `GET /api/users/:id` - 获取用户信息
- `PUT /api/users/:id` - 更新用户信息
- `GET /api/users/:id/videos` - 获取用户作品

## 技术栈

- Express.js
- PostgreSQL (pg)
- JWT (jsonwebtoken)
- bcryptjs
- CORS

