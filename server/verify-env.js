/**
 * verify-env.js
 * 验证环境变量是否正确加载
 */

const path = require('path');
require('dotenv').config({ path: path.join(__dirname, '.env') });

console.log('===========================================');
console.log('🔍 验证环境变量配置');
console.log('===========================================\n');

const requiredVars = {
  'PORT': process.env.PORT,
  'DB_HOST': process.env.DB_HOST,
  'DB_PORT': process.env.DB_PORT,
  'DB_NAME': process.env.DB_NAME,
  'DB_USER': process.env.DB_USER,
  'DB_PASSWORD': process.env.DB_PASSWORD ? '***' : null,
  'JWT_SECRET': process.env.JWT_SECRET ? '***' : null,
  'JWT_EXPIRES_IN': process.env.JWT_EXPIRES_IN
};

let allOk = true;

for (const [key, value] of Object.entries(requiredVars)) {
  if (value === null || value === undefined) {
    console.log(`❌ ${key}: 未设置`);
    allOk = false;
  } else {
    console.log(`✅ ${key}: ${value}`);
  }
}

console.log('\n===========================================');
if (allOk) {
  console.log('✅ 所有环境变量已正确配置');
} else {
  console.log('❌ 部分环境变量缺失，请检查 .env 文件');
  console.log('💡 确保 .env 文件在 server 目录下');
}
console.log('===========================================');

