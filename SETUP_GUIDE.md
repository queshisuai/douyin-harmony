# TikTok Harmony 完整设置指南

## 前置要求

1. **HarmonyOS 开发环境**
   - DevEco Studio 最新版本
   - HarmonyOS SDK

2. **Node.js 环境**
   - Node.js 16+ 
   - npm 或 yarn

3. **PostgreSQL 数据库**
   - PostgreSQL 12+
   - 已安装并运行

## 详细设置步骤

### 第一步：数据库设置

#### 1.1 启动 PostgreSQL
```bash
# Windows
net start postgresql-x64-14

# Linux/Mac
sudo systemctl start postgresql
# 或
pg_ctl -D /usr/local/var/postgres start
```

#### 1.2 创建数据库
```bash
# 连接到 PostgreSQL
psql -U postgres

# 输入密码后，执行以下命令
CREATE DATABASE tiktok_harmony;

# 验证数据库创建
\l
```

#### 1.3 执行初始化脚本
```bash
# 方法1：使用 psql 命令
psql -U postgres -d tiktok_harmony -f database/init.sql

# 方法2：在 psql 中执行
psql -U postgres -d tiktok_harmony
\i database/init.sql
```

#### 1.4 验证表创建
```sql
\c tiktok_harmony
\dt
```

应该看到以下表：
- users
- videos
- comments
- video_likes
- comment_likes
- user_follows

### 第二步：后端服务设置

#### 2.1 进入服务器目录
```bash
cd server
```

#### 2.2 安装依赖
```bash
npm install
```

如果安装失败，尝试：
```bash
npm install --legacy-peer-deps
```

#### 2.3 配置环境变量
创建 `.env` 文件：
```bash
# Windows
copy .env.example .env

# Linux/Mac
cp .env.example .env
```

编辑 `.env` 文件，确保数据库配置正确：
```env
PORT=3000
NODE_ENV=development
DB_HOST=localhost
DB_PORT=5432
DB_NAME=tiktok_harmony
DB_USER=postgres
DB_PASSWORD=123456
JWT_SECRET=tiktok_harmony_secret_key_2025
JWT_EXPIRES_IN=7d
```

#### 2.4 测试数据库连接
```bash
# 启动服务
npm run dev
```

如果看到以下信息，说明连接成功：
```
[Database] Connected to PostgreSQL
[Server] TikTok Harmony Backend is running on port 3000
```

#### 2.5 测试 API
打开浏览器访问：
```
http://localhost:3000/health
```

应该返回：
```json
{
  "code": 200,
  "message": "服务运行正常",
  "data": {
    "timestamp": "2025-01-XX..."
  }
}
```

### 第三步：前端应用设置

#### 3.1 配置 API 地址

编辑 `entry/src/main/ets/common/utils/request.ts`：

**如果使用 HarmonyOS 模拟器：**
```typescript
// 使用电脑的局域网 IP 地址
const BASE_URL = 'http://192.168.1.100:3000';  // 替换为你的实际 IP
```

**如果使用真机：**
```typescript
// 使用电脑的局域网 IP 地址
const BASE_URL = 'http://192.168.1.100:3000';  // 替换为你的实际 IP
```

**如果使用本地测试：**
```typescript
const BASE_URL = 'http://localhost:3000';
```

#### 3.2 获取电脑 IP 地址

**Windows:**
```bash
ipconfig
# 查找 IPv4 地址，例如：192.168.1.100
```

**Linux/Mac:**
```bash
ifconfig
# 或
ip addr show
# 查找局域网 IP，例如：192.168.1.100
```

#### 3.3 配置网络权限

确保 `entry/src/main/module.json5` 中包含网络权限：
```json5
{
  "module": {
    "requestPermissions": [
      {
        "name": "ohos.permission.INTERNET",
        "reason": "需要网络权限以访问后端API",
        "usedScene": {
          "abilities": ["EntryAbility"],
          "when": "inuse"
        }
      }
    ]
  }
}
```

#### 3.4 构建和运行

1. 使用 DevEco Studio 打开项目
2. 连接设备或启动模拟器
3. 点击运行按钮

### 第四步：测试完整流程

#### 4.1 注册账号
1. 在应用中点击登录
2. 切换到注册模式
3. 输入昵称和密码
4. 点击注册

#### 4.2 查看视频
1. 登录后自动跳转到首页
2. 应该能看到视频列表（如果有数据）

#### 4.3 发布视频（可选）
1. 点击底部导航的 "+" 按钮
2. 填写视频信息
3. 发布视频

## 常见问题排查

### 问题1：数据库连接失败

**错误信息：**
```
[Database] Unexpected error on idle client
```

**解决方案：**
1. 检查 PostgreSQL 服务是否运行
2. 检查 `.env` 中的数据库配置
3. 检查防火墙设置
4. 验证数据库用户权限

```sql
-- 检查用户权限
\du

-- 如果需要，授予权限
GRANT ALL PRIVILEGES ON DATABASE tiktok_harmony TO postgres;
```

### 问题2：前端无法请求后端

**错误信息：**
```
网络错误，请稍后重试
```

**解决方案：**
1. 检查后端服务是否运行
2. 检查 BASE_URL 配置是否正确
3. 检查网络权限配置
4. 检查防火墙是否阻止了端口 3000

**测试网络连接：**
```bash
# 在 HarmonyOS 设备上测试
curl http://192.168.1.100:3000/health
```

### 问题3：Token 验证失败

**错误信息：**
```
无效的认证令牌
```

**解决方案：**
1. 检查 JWT_SECRET 配置是否一致
2. 清除本地存储，重新登录
3. 检查 Token 是否过期

### 问题4：端口被占用

**错误信息：**
```
Error: listen EADDRINUSE: address already in use :::3000
```

**解决方案：**
```bash
# Windows
netstat -ano | findstr :3000
taskkill /PID <PID> /F

# Linux/Mac
lsof -ti:3000 | xargs kill -9
```

### 问题5：HarmonyOS 模拟器无法访问 localhost

**解决方案：**
- 使用电脑的局域网 IP 地址，而不是 localhost
- 确保电脑和模拟器在同一网络
- 检查 Windows 防火墙设置

## 开发建议

### 1. 使用 Postman 测试 API

导入以下 API 集合进行测试：
- 注册: POST http://localhost:3000/api/auth/register
- 登录: POST http://localhost:3000/api/auth/login
- 获取视频列表: GET http://localhost:3000/api/videos/list

### 2. 查看日志

**后端日志：**
```bash
# 在 server 目录下
npm run dev
# 查看控制台输出
```

**前端日志：**
- 在 DevEco Studio 的 Log 窗口查看
- 使用 `console.log()` 输出调试信息

### 3. 数据库管理

使用 pgAdmin 或 DBeaver 等工具管理数据库：
- 查看表结构
- 查看数据
- 执行 SQL 查询

## 下一步

1. 实现视频上传功能
2. 实现关注/取消关注功能
3. 优化视频播放性能
4. 添加消息推送功能
5. 实现搜索功能

## 技术支持

如遇到问题，请检查：
1. 所有服务是否正常运行
2. 配置文件是否正确
3. 网络连接是否正常
4. 日志中的错误信息

