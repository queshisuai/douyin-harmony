# 视频发布和加载流程说明

## 概述

本系统实现了完整的视频发布和加载流程：
- 用户需要登录后才能发布视频
- 发布的视频会保存到 `videos` 表，并关联到用户（通过 `author_id` 字段）
- 主页从 `videos` 表加载视频数据，不再使用本地资源

## 数据库结构

### videos 表
- `id`: 视频ID（主键）
- `title`: 视频标题
- `cover_url`: 封面URL
- `video_url`: 视频文件URL（存储在服务器）
- `author_id`: 作者ID（外键，关联 users 表）
- `like_count`: 点赞数
- `comment_count`: 评论数
- `share_count`: 分享数
- `duration`: 视频时长
- `tags`: 标签（JSON格式）
- `description`: 视频描述
- `create_time`: 创建时间

### 关联关系
- `videos.author_id` → `users.id`（多对一关系）

## 发布视频流程

### 1. 前端（PublishPage.ets）

```typescript
// 1. 用户选择视频文件
selectVideo() → 选择本地视频文件

// 2. 用户填写标题和描述
videoTitle, videoDesc

// 3. 点击发布按钮
handlePublish() {
  // 3.1 检查登录状态
  const userInfo = await StorageUtil.get('userInfo');
  if (!userInfo) throw new Error('请先登录');
  
  // 3.2 上传视频文件到服务器
  const uploadResponse = await VideoService.uploadVideo(videoPath);
  // 返回: { videoUrl: '/uploads/videos/xxx.mp4' }
  
  // 3.3 保存视频信息到数据库
  const createResponse = await VideoService.createVideo({
    title: videoTitle,
    videoUrl: fullVideoUrl,  // 完整URL: http://10.142.195.116:3000/uploads/videos/xxx.mp4
    description: videoDesc,
    // ... 其他字段
  });
}
```

### 2. 后端（server/src/routes/videos.js）

```javascript
// POST /api/videos/upload
router.post('/upload', authenticate, upload.single('video'), ...)
// 上传视频文件到服务器 uploads/videos/ 目录
// 返回: { videoUrl: '/uploads/videos/xxx.mp4' }

// POST /api/videos
router.post('/', authenticate, async (req, res) => {
  // authenticate 中间件会验证 JWT token，并设置 req.user
  // req.user.id 是当前登录用户的ID
  
  const video = await VideoModel.create({
    title: title || '无标题',
    videoUrl: videoUrl,  // 完整的视频URL
    authorId: req.user.id,  // 关键：使用当前登录用户的ID
    description: description || '',
    // ... 其他字段
  });
  
  // 视频已保存到数据库，author_id 已关联到用户
});
```

### 3. 认证流程

```javascript
// server/src/middleware/auth.js
const authenticate = (req, res, next) => {
  // 1. 从请求头获取 token
  const token = req.headers.authorization?.substring(7);  // "Bearer <token>"
  
  // 2. 验证 token
  const decoded = jwt.verify(token, process.env.JWT_SECRET);
  
  // 3. 设置 req.user（包含用户ID）
  req.user = decoded;  // { id: 1, nickname: 'xxx', ... }
  
  next();
};
```

```typescript
// entry/src/main/ets/common/utils/request.ts
async function getHeaders() {
  // 从 LocalStorage 获取 token
  const token = await StorageUtil.get<string>('token');
  
  if (token) {
    headers['Authorization'] = `Bearer ${token}`;
  }
  
  return headers;
}
```

## 加载视频流程

### 1. 前端（HomePage.ets）

```typescript
async loadVideos() {
  // 从 videos 表加载视频列表
  const response = await VideoService.getVideoList({ page: 1, pageSize: 20 });
  
  if (response.code === 200 && response.data && response.data.length > 0) {
    // 转换为 VideoItem 格式
    this.videoList = response.data.map((video: Video) => ({
      id: parseInt(video.id),
      url: video.videoUrl,  // 使用服务器返回的视频URL（从 videos 表）
      nickname: video.author?.nickname || '用户',
      desc: video.title || '',
      // ... 其他字段
    }));
  } else {
    // videos 表为空时，显示空状态（不使用本地资源）
    this.videoList = [];
  }
}
```

### 2. 后端（server/src/routes/videos.js）

```javascript
// GET /api/videos/list
router.get('/list', optionalAuth, async (req, res) => {
  // optionalAuth: 可选认证，未登录也可以查看视频列表
  
  const videos = await VideoModel.getList({
    page: parseInt(page),
    pageSize: parseInt(pageSize),
    userId: req.user ? req.user.id : null,  // 用于判断是否已点赞
  });
  
  // 格式化数据，包含作者信息（JOIN users 表）
  const formattedVideos = videos.map(video => ({
    id: video.id.toString(),
    title: video.title,
    videoUrl: video.video_url,  // 视频URL
    author: {
      id: video.author_id.toString(),
      nickname: video.author_nickname,
      avatar: video.author_avatar,
    },
    likeCount: parseInt(video.like_count),
    // ... 其他字段
  }));
  
  res.json({
    code: 200,
    message: '获取成功',
    data: formattedVideos
  });
});
```

### 3. 数据库查询（server/src/models/Video.js）

```javascript
static async getList(options = {}) {
  const sql = `
    SELECT 
      v.id, v.title, v.video_url, v.like_count, 
      v.comment_count, v.share_count, v.duration, v.tags, v.create_time,
      u.id as author_id, u.nickname as author_nickname, u.avatar as author_avatar,
      u.douyin_id as author_douyin_id,
      CASE WHEN $1 IS NOT NULL THEN 
        EXISTS(SELECT 1 FROM video_likes WHERE video_id = v.id AND user_id = $1)
      ELSE false END as is_liked
    FROM videos v
    JOIN users u ON v.author_id = u.id  -- 关键：JOIN users 表获取作者信息
    WHERE 1=1
    ORDER BY v.create_time DESC
    LIMIT $2 OFFSET $3
  `;
  
  const result = await query(sql, [userId, pageSize, offset]);
  return result.rows;
}
```

## 关键点总结

### 1. 用户关联
- ✅ 发布视频时，使用 `req.user.id` 作为 `author_id`
- ✅ `authenticate` 中间件确保只有登录用户才能发布视频
- ✅ 前端在发布前检查登录状态

### 2. 视频存储
- ✅ 视频文件上传到服务器 `uploads/videos/` 目录
- ✅ 视频URL保存到 `videos.video_url` 字段
- ✅ 主页使用服务器返回的 `videoUrl`，不再使用本地 `@media` 资源

### 3. 数据加载
- ✅ 主页从 `videos` 表加载视频列表
- ✅ 使用 JOIN 查询获取作者信息
- ✅ 如果 `videos` 表为空，显示空状态（不使用本地资源 fallback）

### 4. URL 处理
- ✅ 服务器返回相对路径：`/uploads/videos/xxx.mp4`
- ✅ 前端自动加上 BASE_URL：`http://10.142.195.116:3000/uploads/videos/xxx.mp4`
- ✅ Video 组件支持网络视频URL

## 测试流程

1. **登录用户**
   ```
   POST /api/auth/login
   { "nickname": "test", "password": "test123" }
   → 返回 token，保存到 LocalStorage
   ```

2. **发布视频**
   ```
   POST /api/videos/upload (需要 token)
   → 上传视频文件
   → 返回 videoUrl: "/uploads/videos/xxx.mp4"
   
   POST /api/videos (需要 token)
   {
     "title": "测试视频",
     "videoUrl": "http://10.142.195.116:3000/uploads/videos/xxx.mp4",
     "description": "这是测试视频"
   }
   → 保存到数据库，author_id = 当前用户ID
   ```

3. **查看视频列表**
   ```
   GET /api/videos/list
   → 返回 videos 表中的所有视频
   → 包含作者信息（JOIN users 表）
   ```

## 注意事项

1. **videos 表为空时**：主页会显示空状态，不会使用本地 `@media` 资源
2. **未登录用户**：可以查看视频列表，但不能发布视频
3. **视频URL**：必须是完整的 HTTP URL，Video 组件才能正常播放
4. **BASE_URL**：前端和后端需要保持一致（当前：`http://10.142.195.116:3000`）

