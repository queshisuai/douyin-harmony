# TikTokHarmony 数据库脚本说明

## 数据库初始化

### 1. 初始化数据库
```bash
psql -U postgres -d tiktok_harmony -f init.sql
```

或者直接在 PostgreSQL 客户端中执行 `init.sql` 文件。

### 2. 确保 avatar 字段存在
如果数据库已经存在，但需要确保 `users` 表的 `avatar` 字段正确配置，执行：
```bash
psql -U postgres -d tiktok_harmony -f ensure_avatar_field.sql
```

## 数据库表结构

### users 表
- `id`: 用户ID（主键，自增）
- `nickname`: 用户名（唯一）
- `password`: 密码（加密存储）
- `avatar`: 头像 URL（VARCHAR(500)，支持完整 URL 或相对路径）
- `signature`: 个人简介
- `gender`: 性别
- `location`: 位置
- `douyin_id`: 抖音号（唯一）
- `follower_count`: 粉丝数
- `following_count`: 关注数
- `like_count`: 获赞数
- `video_count`: 作品数
- `create_time`: 创建时间
- `update_time`: 更新时间

### videos 表
- `id`: 视频ID（主键，自增）
- `title`: 视频标题
- `cover_url`: 封面 URL
- `video_url`: 视频 URL
- `author_id`: 作者ID（外键）
- `users_id`: 用户ID（外键，与 author_id 相同）
- `like_count`: 点赞数
- `comment_count`: 评论数
- `share_count`: 分享数
- `duration`: 视频时长（秒）
- `tags`: 标签（JSONB）
- `create_time`: 创建时间
- `update_time`: 更新时间

## 更新脚本

### ensure_avatar_field.sql
确保 `users` 表的 `avatar` 字段存在且配置正确。如果字段不存在，会自动创建；如果已存在，会验证配置。

### add_cover_url_to_videos.sql
为 `videos` 表添加 `cover_url` 字段（如果不存在）。

### add_users_id_to_videos.sql
为 `videos` 表添加 `users_id` 字段（如果不存在）。

## 注意事项

1. **avatar 字段长度**: 当前设置为 VARCHAR(500)，足够存储大多数头像 URL。如果需要支持更长的 URL，可以修改为 VARCHAR(1000) 或 TEXT。

2. **头像 URL 格式**: 
   - 完整 URL: `http://10.142.195.116:3000/uploads/avatars/xxx.jpg`
   - 相对路径: `/uploads/avatars/xxx.jpg`（前端会自动拼接 BASE_URL）

3. **字段默认值**: `avatar` 字段默认值为空字符串 `''`，表示用户未设置头像时使用默认头像。

4. **索引**: `avatar` 字段不需要索引，因为通常不会用于查询条件。

## 执行顺序

如果是从零开始：
1. 执行 `init.sql` 创建所有表
2. （可选）执行 `ensure_avatar_field.sql` 验证 avatar 字段

如果数据库已存在：
1. 执行 `ensure_avatar_field.sql` 确保 avatar 字段存在
2. （可选）执行其他更新脚本

