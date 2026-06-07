# 🏠 本地开发配置指南

## 📋 问题说明

**真机调试时无法使用 `localhost`**，因为：
- `localhost` 指向设备本身，不是你的开发电脑
- 真机和开发电脑在不同的设备上，需要通过局域网IP连接

## 🔧 配置步骤

### 1. 获取你的电脑IP地址

**Windows:**
```bash
ipconfig
```
查找 **WLAN** 或 **以太网适配器** 的 **IPv4 地址**

**macOS/Linux:**
```bash
ifconfig
```
查找局域网IP（通常是 192.168.x.x 或 10.x.x.x）

### 2. 修改前端API地址

打开 `entry/src/main/ets/common/utils/request.ts`，找到：

```typescript
const BASE_URL = 'http://10.142.195.116:3000';  // 请根据你的实际IP修改
```

**将IP地址改为你的电脑IP**

例如：
- 如果你的IP是 `192.168.1.100`，改为：`http://192.168.1.100:3000`
- 如果你的IP是 `10.0.0.5`，改为：`http://10.0.0.5:3000`

### 3. 确保后端服务运行

```bash
cd server
npm start
```

应该看到：
```
🚀 Server is running on http://0.0.0.0:3000
```

### 4. 确保真机和电脑在同一网络

- ✅ 真机和开发电脑连接**同一个WiFi**
- ✅ 或者真机通过USB连接并开启USB网络共享

### 5. 测试连接

在真机浏览器中访问（如果支持）：
```
http://你的IP:3000/health
```

应该返回：
```json
{"code":200,"message":"服务运行正常"}
```

## 🐛 常见问题

### 问题1: 仍然无法连接

**检查清单：**
- [ ] 后端服务是否运行（`npm start`）
- [ ] IP地址是否正确（`ipconfig` 查看）
- [ ] 真机和电脑是否在同一WiFi
- [ ] 防火墙是否阻止3000端口

**Windows防火墙设置：**
1. 控制面板 → Windows Defender防火墙
2. 允许应用通过防火墙
3. 找到 Node.js，勾选"专用"和"公用"

### 问题2: IP地址经常变化

**解决方案：**
1. 在路由器中为电脑设置静态IP
2. 或者每次启动时重新获取IP并更新配置

### 问题3: 使用模拟器

如果使用HarmonyOS模拟器，可以：
- 使用 `http://localhost:3000`
- 或使用 `http://10.0.2.2:3000`（Android模拟器常用）

## 📝 快速检查命令

```bash
# 1. 检查后端是否运行
netstat -ano | findstr :3000

# 2. 获取IP地址
ipconfig | findstr IPv4

# 3. 测试后端接口
curl http://localhost:3000/health
```

## ✅ 验证成功

配置成功后，在HarmonyOS应用中：
- ✅ 登录/注册功能正常
- ✅ 可以获取视频列表
- ✅ 网络请求成功

如果还有问题，查看DevEco Studio的Log窗口，会有详细的错误信息。

