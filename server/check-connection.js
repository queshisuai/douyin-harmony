/**
 * check-connection.js
 * 检查服务器连接和网络配置
 */

const http = require('http');
const os = require('os');

console.log('===========================================');
console.log('🔍 网络连接诊断工具');
console.log('===========================================\n');

// 1. 获取本机IP地址
console.log('📡 本机网络接口信息:');
const interfaces = os.networkInterfaces();
let localIPs = [];

for (const name of Object.keys(interfaces)) {
  for (const iface of interfaces[name]) {
    // 跳过内部（即127.0.0.1）和非IPv4地址
    if (iface.family === 'IPv4' && !iface.internal) {
      console.log(`   ${name}: ${iface.address}`);
      localIPs.push(iface.address);
    }
  }
}

console.log('\n💡 前端配置的IP地址: 10.142.195.116');
console.log('💡 请确认上述IP地址中是否包含 10.142.195.116\n');

// 2. 检查端口是否被占用
const net = require('net');
const PORT = process.env.PORT || 3000;

const server = net.createServer();
server.listen(PORT, '0.0.0.0', () => {
  console.log(`✅ 端口 ${PORT} 可用（可以启动服务器）`);
  server.close();
  
  // 3. 测试本地连接
  console.log('\n🔗 测试本地连接...');
  const testReq = http.request({
    hostname: 'localhost',
    port: PORT,
    path: '/health',
    method: 'GET',
    timeout: 5000
  }, (res) => {
    console.log(`✅ 本地连接成功: HTTP ${res.statusCode}`);
    let data = '';
    res.on('data', (chunk) => {
      data += chunk;
    });
    res.on('end', () => {
      console.log(`   响应: ${data}`);
      console.log('\n===========================================');
      console.log('📋 诊断建议:');
      console.log('===========================================');
      console.log('如果本地连接成功但设备连接超时，请检查:');
      console.log('1. Windows防火墙是否允许端口3000');
      console.log('2. 杀毒软件是否阻止了连接');
      console.log('3. 设备与电脑是否在同一WiFi网络');
      console.log('4. 路由器是否开启了AP隔离');
      console.log('\n🔧 解决步骤:');
      console.log('1. 打开Windows防火墙设置');
      console.log('2. 高级设置 → 入站规则 → 新建规则');
      console.log('3. 选择"端口" → TCP → 特定本地端口: 3000');
      console.log('4. 允许连接 → 应用到所有配置文件');
      console.log('===========================================\n');
    });
  });
  
  testReq.on('error', (err) => {
    console.log(`❌ 本地连接失败: ${err.message}`);
    console.log('\n💡 请先启动服务器: npm start');
    console.log('===========================================\n');
  });
  
  testReq.on('timeout', () => {
    console.log('❌ 本地连接超时');
    testReq.destroy();
  });
  
  testReq.end();
});

server.on('error', (err) => {
  if (err.code === 'EADDRINUSE') {
    console.log(`⚠️  端口 ${PORT} 已被占用`);
    console.log('💡 可能服务器已经在运行，或者有其他程序占用了该端口');
    console.log('\n🔧 解决方法:');
    console.log('1. 检查服务器是否已启动');
    console.log('2. 或者关闭占用端口的程序');
    console.log('3. 或者修改 .env 文件中的 PORT 配置');
  } else {
    console.log(`❌ 端口检查失败: ${err.message}`);
  }
  console.log('===========================================\n');
});

