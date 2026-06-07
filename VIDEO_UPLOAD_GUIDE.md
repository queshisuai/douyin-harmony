# 📹 视频上传功能使用指南

## ✅ 已实现的功能

1. **从相册选择视频** - 支持选择设备中的视频文件
2. **视频文件上传** - 上传到后端服务器
3. **数据库同步** - 视频信息保存到PostgreSQL数据库
4. **上传进度显示** - 实时显示上传进度
5. **错误处理** - 完善的错误提示

## 🚀 使用步骤

### 1. 更新数据库（添加description字段）

```bash
cd server
psql -U postgres -d tiktok_harmony -f ALTER_TABLE_ADD_DESCRIPTION.sql
```

或者手动执行SQL：
```sql
ALTER TABLE videos ADD COLUMN description TEXT DEFAULT '';
```

### 2. 确保后端服务运行

```bash
cd server
npm start
```

### 3. 创建上传目录

后端会自动创建 `server/uploads/videos` 目录，如果不存在请手动创建：

```bash
mkdir -p server/uploads/videos
```

### 4. 在应用中上传视频

1. 点击底部导航栏中间的 **+** 按钮
2. 点击"选择视频"按钮
3. 从相册选择视频文件
4. 输入标题和描述（可选）
5. 点击"发布"按钮
6. 等待上传完成

## 📁 文件结构

```
server/
├── uploads/
│   └── videos/          # 上传的视频文件存储目录
├── src/
│   ├── middleware/
│   │   └── upload.js    # 文件上传中间件（multer配置）
│   └── routes/
│       └── videos.js    # 视频路由（包含上传接口）
```

## 🔧 API接口

### 1. 上传视频文件

```
POST /api/videos/upload
Headers: {
  Authorization: Bearer <token>
}
Body: FormData {
  video: <文件>
}
```

**响应：**
```json
{
  "code": 200,
  "message": "上传成功",
  "data": {
    "videoUrl": "/uploads/videos/video_1234567890_123456789.mp4",
    "filename": "video_1234567890_123456789.mp4",
    "originalName": "my_video.mp4",
    "size": 10485760,
    "mimetype": "video/mp4"
  }
}
```

### 2. 创建视频记录

```
POST /api/videos
Headers: {
  Authorization: Bearer <token>,
  Content-Type: application/json
}
Body: {
  "title": "视频标题",
  "videoUrl": "http://10.142.195.116:3000/uploads/videos/video_xxx.mp4",
  "coverUrl": "",
  "duration": 0,
  "tags": [],
  "description": "视频描述"
}
```

## ⚙️ 配置说明

### 文件大小限制

默认限制：**500MB**

修改 `server/src/middleware/upload.js`：
```javascript
limits: {
  fileSize: 500 * 1024 * 1024 // 修改为你需要的大小
}
```

### 支持的文件格式

- mp4
- avi
- mov
- wmv
- flv
- mkv
- webm

### 视频访问

上传后的视频可以通过以下URL访问：
```
http://你的IP:3000/uploads/videos/文件名.mp4
```

## 🐛 常见问题

### 问题1: 上传失败 - "只允许上传视频文件"

**原因：** 文件格式不支持

**解决方案：** 确保选择的是视频文件（mp4, avi, mov等）

### 问题2: 上传失败 - "文件过大"

**原因：** 文件超过500MB限制

**解决方案：** 
1. 压缩视频文件
2. 或修改后端文件大小限制

### 问题3: 上传后无法播放

**原因：** 视频URL不正确

**解决方案：** 
1. 检查后端静态文件服务配置
2. 确认 `server/src/index.js` 中已配置：
   ```javascript
   app.use('/uploads', express.static(path.join(__dirname, '../uploads')));
   ```

### 问题4: 数据库错误 - "column description does not exist"

**原因：** 数据库表缺少description字段

**解决方案：** 执行 `ALTER_TABLE_ADD_DESCRIPTION.sql`

## 📝 注意事项

1. **文件存储**：当前使用本地文件系统存储，生产环境建议使用对象存储（OSS、S3等）
2. **视频处理**：当前未实现视频转码、封面提取等功能，需要时可添加
3. **权限检查**：确保上传目录有写入权限
4. **安全性**：生产环境应添加文件类型验证、病毒扫描等安全措施

## 🔄 后续优化建议

1. **视频转码**：统一视频格式和分辨率
2. **封面提取**：自动从视频中提取封面图
3. **进度回调**：实现真实的上传进度回调
4. **断点续传**：支持大文件断点续传
5. **CDN加速**：使用CDN加速视频访问

## ✅ 验证上传功能

1. 选择一个小视频文件（<10MB）测试
2. 查看后端日志确认文件已保存
3. 检查数据库 `videos` 表是否有新记录
4. 在首页查看新发布的视频

完成以上步骤后，视频上传功能即可正常使用！

