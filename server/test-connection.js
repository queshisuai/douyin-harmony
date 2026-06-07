/**
 * test-connection.js
 * 测试从外部IP访问后端服务
 */

const http = require('http');

const testIPs = [
  'localhost',
  '127.0.0.1',
  '10.142.195.116',
  '0.0.0.0'
];

console.log('===========================================');
console.log('🔍 测试后端服务连接');
console.log('===========================================\n');

testIPs.forEach((ip, index) => {
  setTimeout(() => {
    const url = `http://${ip}:3000/health`;
    console.log(`测试 ${index + 1}: ${url}`);
    
    const req = http.get(url, (res) => {
      let data = '';
      res.on('data', (chunk) => {
        data += chunk;
      });
      res.on('end', () => {
        if (res.statusCode === 200) {
          console.log(`   ✅ 成功 (${res.statusCode})`);
        } else {
          console.log(`   ⚠️  状态码: ${res.statusCode}`);
        }
      });
    });
    
    req.on('error', (error) => {
      console.log(`   ❌ 失败: ${error.message}`);
    });
    
    req.setTimeout(3000, () => {
      req.destroy();
      console.log(`   ⏱️  超时`);
    });
  }, index * 500);
});

setTimeout(() => {
  console.log('\n===========================================');
  console.log('💡 如果所有测试都失败，请检查：');
  console.log('   1. 防火墙是否允许3000端口');
  console.log('   2. 服务是否绑定到 0.0.0.0（已配置）');
  console.log('   3. 网络连接是否正常');
  console.log('===========================================\n');
}, 3000);

