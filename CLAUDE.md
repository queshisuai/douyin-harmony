# douyinHarmony 项目指南

## 项目概述

基于 **HarmonyOS NEXT (ArkTS + Stage模型)** + **Node.js/Express** + **PostgreSQL** 构建的短视频应用（抖音克隆），同时包含 **Web版HTML页面** 用于快速调试。

## 技术栈

| 层 | 技术 |
|---|---|
| 前端（鸿蒙） | HarmonyOS NEXT API 12, ArkTS, ArkUI, Stage 模型 |
| 前端（Web） | HTML5, CSS3, TailwindCSS, Font Awesome |
| 后端 | Node.js, Express.js |
| 数据库 | PostgreSQL |
| 认证 | JWT (jsonwebtoken) + bcryptjs |
| 上传 | Multer |

## 项目结构

```
douyin/
├── entry/                          # HarmonyOS 前端应用
│   └── src/main/ets/
│       ├── App.ets                 # 应用入口，全局状态初始化
│       ├── pages/                  # 11个页面
│       │   ├── Index.ets           # 启动页（Logo + 自动跳转）
│       │   ├── HomePage.ets        # 首页（视频流 + 推荐/关注Tab）
│       │   ├── LoginPage.ets       # 登录/注册页
│       │   ├── PlayPage.ets        # 视频播放详情页
│       │   ├── PublishPage.ets     # 视频发布页
│       │   ├── CommentPage.ets     # 评论页
│       │   ├── MessagePage.ets     # 消息列表页
│       │   ├── ChatPage.ets        # 聊天详情页
│       │   ├── MinePage.ets        # 个人主页
│       │   ├── DiscoverPage.ets    # 发现页
│       │   └── ShopPage.ets        # 商城页
│       ├── components/             # 6个通用组件
│       │   ├── AppBottomNavBar.ets # 底部导航栏
│       │   ├── VideoCard.ets       # 视频卡片
│       │   ├── StaticVideoCard.ets # 静态视频卡片
│       │   ├── VideoOverlay.ets    # 视频悬浮操作层
│       │   ├── HeartAnimation.ets  # 点赞动画
│       │   └── Loading.ets         # 加载组件
│       ├── services/
│       │   └── ApiService.ts       # API 服务层（封装所有后端接口）
│       ├── model/                  # 数据模型
│       │   ├── User.ts
│       │   ├── Video.ts
│       │   ├── Comment.ts
│       │   └── Message.ts
│       ├── router/
│       │   └── Router.ts           # 路由管理
│       └── common/
│           ├── utils/              # 工具函数
│           │   ├── request.ts      # HTTP 请求封装
│           │   ├── storage.ts      # 本地持久化
│           │   ├── window.ts       # 窗口工具
│           │   ├── time.ts         # 时间格式化
│           │   ├── breakpoint.ts   # 断点适配
│           │   ├── followBus.ts    # 关注事件总线
│           │   └── videoCompress.ts # 视频压缩
│           └── constants/
│               └── Color.ets       # 颜色常量
├── server/                         # Node.js 后端服务
│   ├── src/
│   │   ├── index.js                # 入口（Express + CORS + 静态文件）
│   │   ├── config/
│   │   │   └── database.js         # PostgreSQL 连接池
│   │   ├── models/                 # 数据访问层
│   │   │   ├── User.js
│   │   │   ├── Video.js
│   │   │   ├── Comment.js
│   │   │   ├── Conversation.js
│   │   │   ├── Message.js
│   │   │   └── Notification.js
│   │   ├── routes/                 # API 路由
│   │   │   ├── auth.js             # 注册/登录/获取用户
│   │   │   ├── videos.js           # 视频 CRUD/点赞/上传
│   │   │   ├── comments.js         # 评论 CRUD/点赞
│   │   │   ├── users.js            # 用户信息/关注/作品
│   │   │   └── messages.js         # 会话/消息/通知
│   │   └── middleware/             # 中间件
│   │       ├── auth.js             # JWT 验证
│   │       ├── upload.js           # 视频上传
│   │       ├── uploadAvatar.js     # 头像上传
│   │       └── uploadCover.js      # 封面上传
│   ├── uploads/                    # 上传文件存储
│   │   ├── videos/
│   │   ├── covers/
│   │   └── avatars/
│   ├── .env                        # 环境变量
│   ├── package.json
│   ├── start.bat / start.sh        # 启动脚本
│   └── check-connection.js / test-connection.js / verify-env.js / test-api.js
├── database/                       # 数据库脚本
│   ├── init.sql                    # 主初始化脚本
│   ├── comments_table.sql
│   ├── messages_table.sql
│   ├── ensure_avatar_field.sql
│   └── README.md
├── web-pages/ (根目录)             # Web版调试页面
│   ├── homePage.html               # 首页（视频流播放）
│   ├── LoginPage.html              # 登录页
│   ├── MessagePage.html            # 消息页
│   ├── MinePage.html               # 个人主页
│   ├── ShopPage.html               # 商城页
│   └── 右侧操作栏.html             # 操作栏调试
├── AppScope/
│   └── app.json5                   # 应用配置（bundleName, version等）
├── build-profile.json5             # 鸿蒙构建配置
├── oh-package.json5                # 鸿蒙包管理
└── hvigor/                         # 鸿蒙构建工具配置
```

## API 端点

### 认证
- `POST /api/auth/register` - 注册
- `POST /api/auth/login` - 登录
- `GET /api/auth/me` - 获取当前用户

### 视频
- `GET /api/videos/list` - 视频推荐列表
- `GET /api/videos/following` - 关注用户视频
- `GET /api/videos/:id` - 视频详情
- `POST /api/videos` - 发布视频
- `POST /api/videos/:id/like` - 点赞/取消
- `POST /api/videos/upload` - 上传视频文件
- `POST /api/videos/uploadCover` - 上传封面
- `DELETE /api/videos/:id` - 删除视频
- `GET /api/videos/liked` - 用户点赞的视频

### 评论
- `GET /api/comments/video/:videoId` - 获取评论
- `POST /api/comments` - 创建评论
- `POST /api/comments/:id/like` - 点赞评论
- `DELETE /api/comments/:id` - 删除评论

### 用户
- `GET /api/users/:id` - 获取用户信息
- `PUT /api/users/:id` - 更新用户信息
- `POST /api/users/:id/follow` - 关注
- `DELETE /api/users/:id/follow` - 取消关注
- `POST /api/users/follow/byDouyinId` - 通过抖音号关注
- `GET /api/users/:id/videos` - 用户作品
- `GET /api/users/friends` - 好友列表
- `POST /api/users/uploadAvatar` - 上传头像

### 消息
- `GET /api/messages/conversations` - 会话列表
- `POST /api/messages/conversations` - 创建/获取会话
- `GET /api/messages/conversations/:id/messages` - 消息列表
- `POST /api/messages/conversations/:id/messages` - 发送消息
- `PUT /api/messages/conversations/:id/read` - 标记已读
- `GET /api/messages/notifications` - 通知列表
- `PUT /api/messages/notifications/:id/read` - 通知已读
- `PUT /api/messages/notifications/read-all` - 全部已读
- `GET /api/messages/unread-count` - 未读数

### 系统
- `GET /health` - 健康检查

## 数据库

### 表结构
- `users` - 用户（id, nickname, password, avatar, signature, douyin_id, gender, location, 各种计数）
- `videos` - 视频（id, title, cover_url, video_url, author_id, 各种计数, tags JSONB）
- `video_likes` - 视频点赞（video_id, user_id, 唯一约束）
- `comments` - 评论（id, video_id, user_id, content, parent_id, like_count）
- `comment_likes` - 评论点赞（comment_id, user_id, 唯一约束）
- `user_follows` - 关注关系（follower_id, following_id, 唯一约束, 不能自关注）
- `conversations` / `messages` / `notifications` - 消息系统

### 初始化
```bash
psql -U postgres -d tiktok_harmony -f database/init.sql
```

## 后端启动

```bash
cd server
npm install
# 确保 .env 配置正确
npm start          # 生产模式
npm run dev        # 开发模式（nodemon自动重启）
```

## 鸿蒙前端构建

使用 DevEco Studio 打开项目根目录，连接设备/模拟器后运行。

- API 地址配置: `entry/src/main/ets/common/utils/request.ts` 中的 BASE_URL
- 默认包名: `com.example.myapplication`
- 目标 SDK: `6.0.1(21)` (HarmonyOS NEXT API 12)

## Web 版调试

根目录的 `.html` 文件可通过浏览器直接打开，用于快速调试后端 API。
所有 HTML 页面通过 `http://localhost:3000` 与后端通信。

## 关键约定

- 后端响应格式统一: `{ code: number, message: string, data: T }`
- 所有列表接口支持分页: `page` / `pageSize` 参数
- `/uploads/` 路径映射到 `server/uploads/` 目录
- JWT Token 有效期默认 100 天
- 头像上传支持多接口回退机制（兼容不同后端实现）
- 使用 `@ohos.data.preferences` 进行本地持久化
- 全局状态通过 AppStorage 管理（isLogin, userInfo, currentVideoIndex, videoFinishedId）

## 扩展指南

- 新增页面: 在 `entry/src/main/ets/pages/` 创建 `.ets` 文件，在 `Router.ts` 添加路由方法
- 新增 API: 在 `server/src/routes/` 添加路由，在 `ApiService.ts` 添加服务方法
- 新增数据表: 在 `database/` 创建 SQL 脚本，在 `server/src/models/` 添加模型
