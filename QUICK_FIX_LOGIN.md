# ⚡ 登录注册快速修复指南

## 🎯 3步快速修复

### 步骤1: 配置后端环境

```bash
cd server

# 创建环境变量文件
cp .env.example .env

# 编辑 .env 文件，设置数据库密码
# DB_PASSWORD=你的数据库密码
```

### 步骤2: 初始化数据库

```bash
# 确保PostgreSQL运行中
# 创建数据库
psql -U postgres
CREATE DATABASE tiktok_harmony;
\q

# 执行初始化脚本
psql -U postgres -d tiktok_harmony -f ../database/init.sql
```

### 步骤3: 启动后端服务

**Windows:**
```bash
cd server
start.bat
```

**macOS/Linux:**
```bash
cd server
chmod +x start.sh
./start.sh
```

**或手动启动:**
```bash
cd server
npm install  # 首次运行
npm start
```

---

## 🔍 验证步骤

### 1. 检查后端是否运行

访问：`http://localhost:3000/health`

应该返回：
```json
{
  "code": 200,
  "message": "服务运行正常"
}
```

### 2. 检查前端API地址

打开 `entry/src/main/ets/common/utils/request.ts`

**真机调试：** 必须使用电脑IP（不是localhost）
```typescript
const BASE_URL = 'http://192.168.1.100:3000';  // 替换为你的IP
```

**获取IP地址：**
- Windows: `ipconfig`
- macOS/Linux: `ifconfig`

### 3. 测试登录注册

在HarmonyOS应用中：
1. 打开登录页面
2. 点击"立即注册"
3. 输入昵称和密码（至少6位）
4. 点击"注册"

---

## 🐛 常见问题

| 问题 | 解决方案 |
|------|---------|
| 后端启动失败 | `cd server && npm install` |
| 数据库连接失败 | 检查PostgreSQL是否运行，检查`.env`配置 |
| 前端无法连接 | 真机必须使用IP地址，不能用localhost |
| 注册失败 | 检查后端日志，确认数据库表已创建 |

---

## 📝 详细文档

完整故障排查指南：`LOGIN_REGISTER_FIX.md`

---

## ✅ 检查清单

- [ ] 后端服务已启动（`npm start`）
- [ ] 数据库已初始化（执行 `init.sql`）
- [ ] `.env` 文件已配置
- [ ] 前端 `BASE_URL` 已改为电脑IP（真机调试）
- [ ] 真机和电脑在同一WiFi

完成以上步骤后，登录注册功能即可正常使用！

