# 🔍 登录问题快速诊断

## 📋 检查清单

### 1. 后端服务是否运行？

```bash
# 检查3000端口是否被占用
# Windows:
netstat -ano | findstr :3000

# 如果端口被占用，说明服务在运行
# 如果没有，需要启动服务：
cd server
npm start
```

**验证方法：**
- 浏览器访问：`http://localhost:3000/health`
- 应该返回：`{"code":200,"message":"服务运行正常"}`

### 2. 数据库是否正常？

```bash
cd server
node check-setup.js
```

这个脚本会检查：
- ✅ 环境变量配置
- ✅ 数据库连接
- ✅ 数据库表是否存在

### 3. API接口是否正常？

```bash
cd server
node test-api.js
```

这个脚本会测试：
- ✅ 健康检查接口
- ✅ 注册接口
- ✅ 登录接口

### 4. 前端API地址配置

打开 `entry/src/main/ets/common/utils/request.ts`，检查 `BASE_URL`：

**真机调试必须使用IP地址：**
```typescript
const BASE_URL = 'http://10.142.195.116:3000';  // 使用你的WLAN IP
```

**获取IP地址：**
- Windows: `ipconfig` → 查找 WLAN 的 IPv4 地址
- 你的WLAN IP是：`10.142.195.116`

### 5. 查看详细日志

现在代码已经添加了详细的日志，在DevEco Studio的Log窗口中查看：

**请求日志：**
```
[Request] POST http://10.142.195.116:3000/api/auth/login
[Request] Headers: {...}
[Request] Body: {...}
```

**响应日志：**
```
[Request] Response status: 200
[Request] Response body: {...}
```

**错误日志：**
```
[Request] ========== Request Error ==========
[Request] URL: ...
[Request] Error message: ...
```

## 🐛 常见错误及解决方案

### 错误1: "网络错误，请检查：1. 后端服务是否启动..."

**原因：** 无法连接到后端服务器

**解决方案：**
1. 确认后端服务已启动：`cd server && npm start`
2. 检查 `BASE_URL` 是否正确（真机必须使用IP）
3. 确认真机和电脑在同一WiFi网络

### 错误2: "服务器错误 (404)"

**原因：** API路径错误或后端路由未配置

**解决方案：**
1. 检查后端 `server/src/index.js` 中路由配置
2. 确认API路径：`/api/auth/login` 和 `/api/auth/register`

### 错误3: "服务器返回格式错误"

**原因：** 后端返回的不是JSON格式

**解决方案：**
1. 查看后端日志，确认返回内容
2. 检查后端错误处理中间件

### 错误4: "用户名或密码错误"

**原因：** 这是正常的业务错误，说明网络连接正常

**解决方案：**
1. 确认用户已注册
2. 检查密码是否正确
3. 查看后端日志确认具体原因

## 🔧 快速修复步骤

### 步骤1: 启动后端服务

```bash
cd server
npm start
```

**预期输出：**
```
[Server] TikTok Harmony Backend is running on port 3000
[Database] ✅ Connected to tiktok_harmony@localhost:5432
```

### 步骤2: 测试后端接口

```bash
cd server
node test-api.js
```

**预期输出：**
```
✅ 健康检查通过
✅ 注册接口正常
✅ 登录接口正常
```

### 步骤3: 配置前端API地址

编辑 `entry/src/main/ets/common/utils/request.ts`：

```typescript
// 使用你的WLAN IP（10.142.195.116）
const BASE_URL = 'http://10.142.195.116:3000';
```

### 步骤4: 重新运行应用

在DevEco Studio中：
1. 停止当前运行
2. 重新运行到真机
3. 查看Log窗口的详细日志

## 📝 调试技巧

### 查看后端日志

后端服务会输出详细日志：
```
[Auth] Register error: ...
[Database] Query error: ...
```

### 查看前端日志

在DevEco Studio的Log窗口中，过滤 `[Request]` 和 `[LoginPage]` 查看详细日志。

### 使用浏览器测试

在浏览器中测试API（确认后端正常）：
```javascript
// 测试登录
fetch('http://localhost:3000/api/auth/login', {
  method: 'POST',
  headers: { 'Content-Type': 'application/json' },
  body: JSON.stringify({ nickname: 'test', password: '123456' })
}).then(r => r.json()).then(console.log)
```

## ✅ 验证成功标志

1. ✅ 后端服务启动无错误
2. ✅ `node test-api.js` 全部通过
3. ✅ 前端Log显示请求已发送
4. ✅ 前端Log显示收到响应
5. ✅ 登录/注册成功，跳转到首页

如果以上都正常，但仍有问题，请查看Log窗口的详细错误信息。

