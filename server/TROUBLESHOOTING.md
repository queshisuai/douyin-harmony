# 连接超时问题排查指南

## 问题现象
- 后端服务器已启动
- 前端应用连接超时
- 错误信息：`Timeout was reached`

## 常见原因和解决方法

### 1. 防火墙阻止连接

**Windows防火墙设置：**
1. 打开"Windows Defender 防火墙"
2. 点击"高级设置"
3. 选择"入站规则" → "新建规则"
4. 选择"端口" → 下一步
5. 选择"TCP" → 输入"3000" → 下一步
6. 选择"允许连接" → 下一步
7. 勾选所有配置文件（域、专用、公用）→ 下一步
8. 输入名称："Node.js Server 3000" → 完成

**或者使用命令行（管理员权限）：**
```powershell
netsh advfirewall firewall add rule name="Node.js Server 3000" dir=in action=allow protocol=TCP localport=3000
```

### 2. IP地址配置不正确

**检查步骤：**
1. 运行诊断脚本：
   ```bash
   cd server
   node check-connection.js
   ```

2. 查看本机IP地址：
   ```bash
   # Windows
   ipconfig
   
   # Mac/Linux
   ifconfig
   ```

3. 确认前端配置的IP地址（`entry/src/main/ets/common/utils/request.ts`）：
   ```typescript
   const BASE_URL = 'http://10.142.195.116:3000';  // 修改为你的实际IP
   ```

### 3. 网络连接问题

**检查项：**
- ✅ 设备与电脑是否在同一WiFi网络
- ✅ 路由器是否开启了AP隔离（需要关闭）
- ✅ 是否有VPN或代理影响连接

**测试连接：**
```bash
# 在设备浏览器中访问
http://10.142.195.116:3000/health

# 或在电脑命令行测试
curl http://10.142.195.116:3000/health
```

### 4. 服务器监听地址

**确认服务器配置（`server/src/index.js`）：**
```javascript
app.listen(PORT, '0.0.0.0', () => {  // ✅ 正确：监听所有接口
  // ...
});
```

**错误配置：**
```javascript
app.listen(PORT, 'localhost', () => {  // ❌ 错误：只能本地访问
  // ...
});
```

### 5. 杀毒软件阻止

某些杀毒软件可能会阻止网络连接：
- 临时关闭杀毒软件测试
- 或将Node.js添加到白名单

### 6. 端口被占用

**检查端口占用：**
```bash
# Windows
netstat -ano | findstr :3000

# Mac/Linux
lsof -i :3000
```

**解决方法：**
- 关闭占用端口的程序
- 或修改服务器端口（修改 `.env` 文件中的 `PORT`）

## 快速诊断步骤

1. **运行诊断脚本：**
   ```bash
   cd server
   node check-connection.js
   ```

2. **测试本地连接：**
   ```bash
   curl http://localhost:3000/health
   ```

3. **测试局域网连接：**
   ```bash
   curl http://10.142.195.116:3000/health
   ```

4. **检查防火墙：**
   - Windows防火墙设置
   - 杀毒软件设置

5. **确认网络：**
   - 设备与电脑在同一WiFi
   - 关闭VPN/代理

## 常见错误信息

| 错误信息 | 可能原因 | 解决方法 |
|---------|---------|---------|
| `Timeout was reached` | 防火墙阻止/网络不通 | 检查防火墙和网络 |
| `Connection refused` | 服务器未启动/端口错误 | 启动服务器/检查端口 |
| `Network is unreachable` | IP地址错误/网络不通 | 检查IP配置/网络连接 |

## 联系支持

如果以上方法都无法解决，请提供：
1. 诊断脚本输出
2. 服务器启动日志
3. 前端错误日志
4. 网络配置信息

