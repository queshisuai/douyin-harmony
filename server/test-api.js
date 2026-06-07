/**
 * test-api.js
 * 测试API接口是否正常工作
 */

require('dotenv').config();
const http = require('http');

const BASE_URL = process.env.BASE_URL || 'http://localhost:3000';

console.log('===========================================');
console.log('🧪 测试API接口');
console.log('===========================================\n');

// 测试健康检查
console.log('1️⃣ 测试健康检查接口...');
const healthOptions = {
  hostname: 'localhost',
  port: 3000,
  path: '/health',
  method: 'GET'
};

const healthReq = http.request(healthOptions, (res) => {
  let data = '';
  res.on('data', (chunk) => {
    data += chunk;
  });
  res.on('end', () => {
    console.log(`   状态码: ${res.statusCode}`);
    console.log(`   响应: ${data}`);
    if (res.statusCode === 200) {
      console.log('   ✅ 健康检查通过\n');
      testRegister();
    } else {
      console.log('   ❌ 健康检查失败\n');
      process.exit(1);
    }
  });
});

healthReq.on('error', (error) => {
  console.error('   ❌ 连接失败:', error.message);
  console.error('\n💡 请确保后端服务已启动: cd server && npm start');
  process.exit(1);
});

healthReq.end();

// 测试注册接口
function testRegister() {
  console.log('2️⃣ 测试注册接口...');
  const postData = JSON.stringify({
    nickname: 'test_' + Date.now(),
    password: '123456'
  });

  const registerOptions = {
    hostname: 'localhost',
    port: 3000,
    path: '/api/auth/register',
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      'Content-Length': Buffer.byteLength(postData)
    }
  };

  const registerReq = http.request(registerOptions, (res) => {
    let data = '';
    res.on('data', (chunk) => {
      data += chunk;
    });
    res.on('end', () => {
      console.log(`   状态码: ${res.statusCode}`);
      console.log(`   响应: ${data}`);
      try {
        const result = JSON.parse(data);
        if (result.code === 200) {
          console.log('   ✅ 注册接口正常\n');
          testLogin(result.data.user.nickname);
        } else {
          console.log(`   ⚠️  注册返回错误: ${result.message}\n`);
          process.exit(1);
        }
      } catch (e) {
        console.log('   ❌ 响应解析失败\n');
        process.exit(1);
      }
    });
  });

  registerReq.on('error', (error) => {
    console.error('   ❌ 请求失败:', error.message);
    process.exit(1);
  });

  registerReq.write(postData);
  registerReq.end();
}

// 测试登录接口
function testLogin(nickname) {
  console.log('3️⃣ 测试登录接口...');
  const postData = JSON.stringify({
    nickname: nickname,
    password: '123456'
  });

  const loginOptions = {
    hostname: 'localhost',
    port: 3000,
    path: '/api/auth/login',
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      'Content-Length': Buffer.byteLength(postData)
    }
  };

  const loginReq = http.request(loginOptions, (res) => {
    let data = '';
    res.on('data', (chunk) => {
      data += chunk;
    });
    res.on('end', () => {
      console.log(`   状态码: ${res.statusCode}`);
      console.log(`   响应: ${data.substring(0, 200)}...`);
      try {
        const result = JSON.parse(data);
        if (result.code === 200) {
          console.log('   ✅ 登录接口正常');
          console.log('\n===========================================');
          console.log('✅ 所有接口测试通过！');
          console.log('===========================================');
          console.log('\n📝 前端配置提示:');
          console.log('   如果使用真机调试，请修改 request.ts 中的 BASE_URL');
          console.log('   例如: const BASE_URL = \'http://192.168.1.100:3000\';');
          console.log('   获取IP: Windows使用 ipconfig, macOS/Linux使用 ifconfig');
          console.log('===========================================\n');
        } else {
          console.log(`   ⚠️  登录返回错误: ${result.message}\n`);
          process.exit(1);
        }
      } catch (e) {
        console.log('   ❌ 响应解析失败\n');
        process.exit(1);
      }
    });
  });

  loginReq.on('error', (error) => {
    console.error('   ❌ 请求失败:', error.message);
    process.exit(1);
  });

  loginReq.write(postData);
  loginReq.end();
}

