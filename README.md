# douyinHarmony - 短视频应用

基于 **HarmonyOS NEXT (ArkTS + Stage 模型)** + **Node.js/Express** + **PostgreSQL** 构建的完整短视频应用（抖音克隆），同时提供 **Web 版 HTML 页面** 用于快速调试。

## 技术栈

| 层 | 技术 |
|---|---|
| 鸿蒙前端 | HarmonyOS NEXT API 12, ArkTS, ArkUI, Stage 模型 |
| Web 调试页 | HTML5, CSS3, TailwindCSS, Font Awesome |
| 后端 | Node.js, Express.js |
| 数据库 | PostgreSQL |
| 认证授权 | JWT (jsonwebtoken) + bcryptjs |
| 文件上传 | Multer |

## 项目结构

```
douyin/
├── entry/                          # HarmonyOS 前端应用
│   └── src/main/ets/
│       ├── App.ets                 # 应用入口、全局状态初始化
│       ├── pages/                  # 11 个页面
│       │   ├── Index.ets           # 启动页
│       │   ├── HomePage.ets        # 首页视频流
│       │   ├── LoginPage.ets       # 登录/注册
│       │   ├── PlayPage.ets        # 视频播放详情
│       │   ├── PublishPage.ets     # 视频发布
│       │   ├── CommentPage.ets     # 评论
│       │   ├── MessagePage.ets     # 消息列表
│       │   ├── ChatPage.ets        # 聊天详情
│       │   ├── MinePage.ets        # 个人主页
│       │   ├── DiscoverPage.ets    # 发现页
│       │   └── ShopPage.ets        # 商城页
│       ├── components/             # 6 个通用组件
│       ├── services/               # API 服务层
│       ├── model/                  # 数据模型
│       ├── router/                 # 路由管理
│       └── common/                 # 工具函数与常量
├── server/                         # Node.js 后端服务
│   ├── src/
│   │   ├── index.js                # Express 入口
│   │   ├── config/database.js      # PostgreSQL 连接池
│   │   ├── models/                 # 6 个数据模型
│   │   ├── routes/                 # 5 个路由模块
│   │   └── middleware/             # 4 个中间件
│   ├── uploads/                    # 上传文件（videos/covers/avatars）
│   ├── .env                        # 环境变量配置
│   └── package.json
├── database/                       # SQL 脚本
│   └── init.sql                    # 完整建表脚本
├── *.html                          # 6 个 Web 调试页面
├── AppScope/                       # 鸿蒙应用配置
├── build-profile.json5             # 构建配置
└── oh-package.json5                # 包管理
```

## 快速开始

### 1. 数据库

```bash
# 安装 PostgreSQL 后创建数据库
psql -U postgres -d tiktok_harmony -f database/init.sql
```

### 2. 后端

```bash
cd server
npm install
# 编辑 .env 配置数据库连接
npm start           # 生产模式
npm run dev         # 开发模式（nodemon 热重载）
```

服务启动在 `http://localhost:3000`。

### 3. 鸿蒙前端

用 DevEco Studio 打开根目录，连接真机或模拟器运行。

API 地址配置在 `entry/src/main/ets/common/utils/request.ts` 的 `BASE_URL`。

### 4. Web 调试页

直接浏览器打开根目录的 `.html` 文件，所有页面通过 `http://localhost:3000` 调用后端 API。

- `homePage.html` - 首页视频流
- `LoginPage.html` - 登录页
- `MessagePage.html` - 消息页
- `MinePage.html` - 个人主页
- `ShopPage.html` - 商城页
- `右侧操作栏.html` - 操作栏调试

## 功能特性

- ✅ 用户注册/登录（JWT 认证）
- ✅ 视频推荐列表与关注视频流
- ✅ 视频点赞/取消点赞
- ✅ 评论系统（支持回复、评论点赞）
- ✅ 用户信息管理与头像上传
- ✅ 关注/取消关注（含通过抖音号关注）
- ✅ 个人主页与作品列表
- ✅ 视频上传与封面管理
- ✅ 消息会话与聊天
- ✅ 系统通知与未读计数
- ✅ 底部导航栏（首页/商城/发布/消息/我）

## API 概览

| 模块 | 路径 | 说明 |
|------|------|------|
| 认证 | `POST /api/auth/register` | 注册 |
| 认证 | `POST /api/auth/login` | 登录 |
| 认证 | `GET /api/auth/me` | 当前用户 |
| 视频 | `GET /api/videos/list` | 推荐列表 |
| 视频 | `GET /api/videos/following` | 关注视频 |
| 视频 | `POST /api/videos` | 发布 |
| 视频 | `POST /api/videos/:id/like` | 点赞 |
| 评论 | `GET /api/comments/video/:videoId` | 评论列表 |
| 评论 | `POST /api/comments` | 创建评论 |
| 用户 | `GET /api/users/:id` | 用户信息 |
| 用户 | `POST /api/users/:id/follow` | 关注 |
| 消息 | `GET /api/messages/conversations` | 会话列表 |
| 消息 | `POST /api/messages/conversations/:id/messages` | 发送消息 |
| 系统 | `GET /health` | 健康检查 |

详细接口文档见 [`CLAUDE.md`](CLAUDE.md)。

## 数据库表

- **users** - 用户
- **videos** - 视频（tags 使用 JSONB）
- **video_likes** - 视频点赞（唯一约束）
- **comments** - 评论（支持嵌套回复）
- **comment_likes** - 评论点赞（唯一约束）
- **user_follows** - 关注关系（防止自关注）
- **conversations / messages / notifications** - 消息系统

## 开发约定

- 后端统一响应格式：`{ code, message, data }`
- 列表接口分页参数：`page` / `pageSize`
- 静态文件映射：`/uploads/` → `server/uploads/`
- 鸿蒙全局状态：`AppStorage`（isLogin, userInfo, currentVideoIndex, videoFinishedId）
- 本地持久化：`@ohos.data.preferences`

## 开发文档索引

- [`CLAUDE.md`](CLAUDE.md) - 项目完整指南（结构、API、数据库、扩展）
- [`SETUP_GUIDE.md`](SETUP_GUIDE.md) - 环境搭建
- [`QUICK_START.md`](QUICK_START.md) - 快速上手指南
- [`LOCAL_DEV_SETUP.md`](LOCAL_DEV_SETUP.md) - 本地开发配置
- [`TEAM_DIVISION.md`](TEAM_DIVISION.md) - 团队分工

## 许可证

MIT
