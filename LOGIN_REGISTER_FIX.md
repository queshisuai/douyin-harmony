# 🔧 登录注册功能修复指南

## 📋 问题诊断

如果无法登录和注册，请按以下步骤检查：

### 1. 检查后端服务是否启动

```bash
cd server
npm start
```

**预期输出：**
```
[Server] TikTok Harmony Backend is running on port 3000
[Database] Connected to PostgreSQL
```

**如果启动失败，检查：**
- Node.js 是否安装：`node --version`
- 依赖是否安装：`npm install`
- 端口3000是否被占用

### 2. 检查数据库配置

```bash
cd server
node check-setup.js
```

这个脚本会检查：
- ✅ 环境变量配置
- ✅ 数据库连接
- ✅ 数据库表是否存在
- ✅ 依赖包是否安装

### 3. 初始化数据库（如果未初始化）

```bash
# 确保PostgreSQL已安装并运行
# Windows: 检查服务是否启动
# macOS: brew services start postgresql@14
# Linux: sudo systemctl start postgresql

# 创建数据库
psql -U postgres
CREATE DATABASE tiktok_harmony;
\q

# 执行初始化脚本
psql -U postgres -d tiktok_harmony -f database/init.sql
```

### 4. 配置环境变量

```bash
cd server
cp .env.example .env
```

编辑 `.env` 文件，确保配置正确：

```env
PORT=3000
NODE_ENV=development

DB_HOST=localhost
DB_PORT=5432
DB_NAME=tiktok_harmony
DB_USER=postgres
DB_PASSWORD=你的数据库密码

JWT_SECRET=tiktok_harmony_secret_key_2025
JWT_EXPIRES_IN=7d
```

### 5. 检查前端API地址配置

打开 `entry/src/main/ets/common/utils/request.ts`，检查 `BASE_URL`：

```typescript
// 开发环境（真机调试）
const BASE_URL = 'http://192.168.1.100:3000';  // 替换为你的电脑IP

// 或使用 localhost（仅模拟器）
// const BASE_URL = 'http://localhost:3000';
```

**获取IP地址：**
- Windows: `ipconfig` → 查找 IPv4 地址
- macOS/Linux: `ifconfig` → 查找局域网IP

**重要：** 真机调试时不能使用 `localhost`，必须使用电脑的局域网IP！

### 6. 测试API接口

使用浏览器或Postman测试：

```bash
# 健康检查
curl http://localhost:3000/health

# 注册测试
curl -X POST http://localhost:3000/api/auth/register \
  -H "Content-Type: application/json" \
  -d '{"nickname":"testuser","password":"123456"}'

# 登录测试
curl -X POST http://localhost:3000/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"nickname":"testuser","password":"123456"}'
```

## 🐛 常见问题

### 问题1: 后端启动失败

**错误信息：**
```
Error: Cannot find module 'express'
```

**解决方案：**
```bash
cd server
npm install
```

### 问题2: 数据库连接失败

**错误信息：**
```
[Database] Connection error: connect ECONNREFUSED
```

**解决方案：**
1. 检查PostgreSQL是否运行
2. 检查 `.env` 中的数据库配置
3. 检查防火墙是否阻止5432端口

### 问题3: 前端无法连接后端

**错误信息：**
```
[Request] Error: Network error
```

**解决方案：**
1. 确保后端服务已启动
2. 检查 `BASE_URL` 是否正确（真机必须使用IP，不能用localhost）
3. 确保真机和开发机在同一WiFi网络
4. 检查防火墙是否阻止3000端口

### 问题4: 注册时提示"该昵称已被使用"

**解决方案：**
- 这是正常的，说明数据库连接正常
- 尝试使用其他昵称注册

### 问题5: 登录时提示"用户名或密码错误"

**解决方案：**
1. 确认用户已注册
2. 检查密码是否正确
3. 查看后端日志确认错误原因

## ✅ 验证步骤

1. **启动后端服务**
   ```bash
   cd server
   npm start
   ```

2. **检查服务状态**
   - 访问 `http://localhost:3000/health`
   - 应该返回 `{"code":200}`

3. **测试注册接口**
   - 在HarmonyOS应用中点击"注册"
   - 输入昵称和密码
   - 应该成功注册并自动登录

4. **测试登录接口**
   - 退出登录
   - 使用注册的账号登录
   - 应该成功登录

## 📝 调试技巧

### 查看后端日志

后端服务会输出详细的日志：
```
[Auth] Register error: ...
[Database] Query error: ...
```

### 查看前端日志

在DevEco Studio的Log窗口中查看：
```
[LoginPage] Error: ...
[Request] Error: ...
```

### 使用浏览器测试API

1. 打开浏览器开发者工具（F12）
2. 在Console中执行：
```javascript
// 测试注册
fetch('http://localhost:3000/api/auth/register', {
  method: 'POST',
  headers: { 'Content-Type': 'application/json' },
  body: JSON.stringify({ nickname: 'test', password: '123456' })
}).then(r => r.json()).then(console.log)
```

## 🎯 快速修复清单

- [ ] 后端服务已启动（`npm start`）
- [ ] 数据库已初始化（执行 `init.sql`）
- [ ] 环境变量已配置（`.env` 文件）
- [ ] 前端 `BASE_URL` 已配置（真机使用IP）
- [ ] 真机和开发机在同一WiFi
- [ ] 防火墙允许3000端口
- [ ] 所有依赖已安装（`npm install`）

完成以上所有步骤后，登录注册功能应该可以正常工作了！

