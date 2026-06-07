# TikTok Harmony 项目6人分工方案

## 项目概述
基于 HarmonyOS NEXT (ArkTS + Stage模型) + PostgreSQL 的完整短视频应用，包含用户认证、视频管理、社交互动等核心功能。

## 团队分工

### 1. 前端开发1（页面与组件）
**主要职责**：负责核心页面开发和组件实现

**负责文件**：
- `entry/src/main/ets/pages/HomePage.ets` - 首页
- `entry/src/main/ets/pages/PlayPage.ets` - 视频播放页
- `entry/src/main/ets/pages/MinePage.ets` - 个人主页
- `entry/src/main/ets/pages/PublishPage.ets` - 发布页
- `entry/src/main/ets/components/VideoCard.ets` - 视频卡片组件
- `entry/src/main/ets/components/VideoOverlay.ets` - 视频覆盖层组件

**功能模块**：
- 实现首页视频列表展示
- 开发视频播放页面
- 构建个人主页和作品列表
- 实现视频发布页面
- 创建视频卡片和覆盖层组件

**技术要点**：
- ArkTS 页面布局和组件开发
- 响应式设计适配不同屏幕尺寸
- 组件复用和模块化设计

### 2. 前端开发2（功能与交互）
**主要职责**：负责前端功能实现和用户交互

**负责文件**：
- `entry/src/main/ets/pages/CommentPage.ets` - 评论页
- `entry/src/main/ets/pages/LoginPage.ets` - 登录页
- `entry/src/main/ets/components/HeartAnimation.ets` - 点赞动画组件
- `entry/src/main/ets/services/ApiService.ts` - API服务
- `entry/src/main/ets/common/utils/request.ts` - 网络请求工具

**功能模块**：
- 实现用户登录/注册功能
- 开发评论系统和回复功能
- 实现点赞、收藏等交互功能
- 优化用户交互体验
- 处理网络请求和错误

**技术要点**：
- 用户认证和权限管理
- 前端状态管理（AppStorage）
- 网络请求封装和错误处理
- 交互动画和用户体验优化

### 3. 后端开发1（API与业务逻辑）
**主要职责**：负责后端API开发和业务逻辑实现

**负责文件**：
- `server/src/routes/auth.js` - 认证路由
- `server/src/routes/users.js` - 用户路由
- `server/src/routes/videos.js` - 视频路由
- `server/src/routes/comments.js` - 评论路由
- `server/src/middleware/auth.js` - 认证中间件
- `server/src/index.js` - 服务入口

**功能模块**：
- 实现用户认证API（注册、登录、获取用户信息）
- 开发用户管理API（更新信息、获取用户作品）
- 实现视频管理API（获取列表、详情、发布）
- 处理业务逻辑和数据验证

**技术要点**：
- Express.js 路由开发
- JWT 认证机制
- 业务逻辑封装和模块化
- API 文档和版本管理

### 4. 后端开发2（数据库与性能）
**主要职责**：负责数据库设计、优化和数据管理

**负责文件**：
- `server/src/config/database.js` - 数据库配置
- `server/src/models/User.js` - 用户模型
- `server/src/models/Video.js` - 视频模型
- `server/src/models/Comment.js` - 评论模型
- `server/src/models/Message.js` - 消息模型
- `server/src/models/Conversation.js` - 会话模型
- `server/src/models/Notification.js` - 通知模型
- `database/init.sql` - 数据库初始化脚本
- `database/comments_table.sql` - 评论表脚本
- `database/messages_table.sql` - 消息表脚本

**功能模块**：
- 数据库设计和表结构优化
- 开发数据模型和关系映射
- 实现数据查询和优化
- 处理数据库迁移和备份

**技术要点**：
- PostgreSQL 数据库设计
- ORM（Mongoose/Sequelize）使用
- 数据库查询优化
- 数据索引和性能调优

### 5. 全栈开发1（视频与媒体）
**主要职责**：负责视频上传、播放等媒体相关功能

**负责文件**：
- `entry/src/main/ets/pages/PublishPage.ets` - 发布页（视频上传）
- `entry/src/main/ets/components/VideoCard.ets` - 视频卡片（播放）
- `server/src/middleware/upload.js` - 视频上传中间件
- `server/src/middleware/uploadCover.js` - 封面上传中间件
- `server/src/middleware/uploadAvatar.js` - 头像上传中间件
- `server/src/routes/videos.js` - 视频路由（媒体相关）

**功能模块**：
- 实现视频上传功能
- 开发封面上传和生成功能
- 优化视频播放体验
- 处理媒体文件存储和管理

**技术要点**：
- 文件上传和处理
- 媒体文件压缩和优化
- 视频流播放技术
- 云存储集成

### 6. 全栈开发2（社交与消息）
**主要职责**：负责社交功能和系统集成

**负责文件**：
- `entry/src/main/ets/pages/MessagePage.ets` - 消息页
- `entry/src/main/ets/pages/ChatPage.ets` - 聊天页
- `server/src/routes/messages.js` - 消息路由
- `server/src/models/Message.js` - 消息模型
- `server/src/models/Conversation.js` - 会话模型
- `server/src/models/Notification.js` - 通知模型

**功能模块**：
- 实现关注/取消关注功能
- 开发消息通知系统
- 实现聊天功能
- 处理社交关系管理

**技术要点**：
- 实时通信技术（WebSocket）
- 消息队列和推送
- 社交关系数据结构
- 系统集成和测试

## 协作流程

1. **需求分析**：团队成员共同分析需求，明确功能边界
2. **任务分配**：根据分工方案分配具体任务
3. **开发实现**：各自开发负责的功能模块
4. **代码审查**：提交代码前进行相互审查
5. **集成测试**：功能完成后进行集成测试
6. **问题修复**：及时修复测试中发现的问题
7. **文档更新**：同步更新项目文档

## 技术规范

- **前端**：遵循 ArkTS 编码规范，使用组件化开发
- **后端**：遵循 Node.js 编码规范，使用 RESTful API 设计
- **数据库**：遵循 SQL 最佳实践，合理设计表结构
- **Git**：使用 Git 进行版本控制，遵循分支管理策略

## 项目进度

### 已实现功能
- ✅ 用户注册/登录
- ✅ 视频列表获取
- ✅ 视频点赞/评论
- ✅ 个人主页/作品列表
- ✅ 关注/取消关注
- ✅ 视频上传

### 待实现功能
- ⏳ 消息通知
- ⏳ 搜索功能
- ⏳ 视频播放优化

## 联系方式

团队成员通过微信群/企业微信进行沟通，每周进行一次进度汇报会议。