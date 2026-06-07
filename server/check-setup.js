/**
 * check-setup.js
 * 检查后端服务配置是否正确
 */

require('dotenv').config();
const { Pool } = require('pg');

async function checkSetup() {
  console.log('===========================================');
  console.log('🔍 检查后端服务配置...');
  console.log('===========================================\n');

  // 1. 检查环境变量
  console.log('1️⃣ 检查环境变量:');
  const requiredEnvVars = ['DB_HOST', 'DB_PORT', 'DB_NAME', 'DB_USER', 'DB_PASSWORD', 'JWT_SECRET'];
  let envOk = true;
  
  requiredEnvVars.forEach(key => {
    const value = process.env[key];
    if (!value) {
      console.log(`   ❌ ${key}: 未设置`);
      envOk = false;
    } else {
      // 隐藏敏感信息
      const displayValue = key === 'DB_PASSWORD' || key === 'JWT_SECRET' 
        ? '*'.repeat(value.length) 
        : value;
      console.log(`   ✅ ${key}: ${displayValue}`);
    }
  });

  if (!envOk) {
    console.log('\n⚠️  请创建 .env 文件并配置环境变量！');
    console.log('   参考: cp .env.example .env');
    return false;
  }

  // 2. 检查数据库连接
  console.log('\n2️⃣ 检查数据库连接:');
  const pool = new Pool({
    host: process.env.DB_HOST,
    port: parseInt(process.env.DB_PORT),
    database: process.env.DB_NAME,
    user: process.env.DB_USER,
    password: process.env.DB_PASSWORD,
  });

  try {
    const result = await pool.query('SELECT NOW()');
    console.log('   ✅ 数据库连接成功');
    console.log(`   ✅ 数据库时间: ${result.rows[0].now}`);
  } catch (error) {
    console.log('   ❌ 数据库连接失败:', error.message);
    console.log('\n💡 可能的原因:');
    console.log('   1. PostgreSQL服务未启动');
    console.log('   2. 数据库配置错误');
    console.log('   3. 数据库不存在（需要先执行 database/init.sql）');
    await pool.end();
    return false;
  }

  // 3. 检查数据库表
  console.log('\n3️⃣ 检查数据库表:');
  const tables = ['users', 'videos', 'comments', 'video_likes'];
  let tablesOk = true;

  for (const table of tables) {
    try {
      const result = await pool.query(
        `SELECT EXISTS (
          SELECT FROM information_schema.tables 
          WHERE table_schema = 'public' 
          AND table_name = $1
        )`,
        [table]
      );
      
      if (result.rows[0].exists) {
        console.log(`   ✅ 表 ${table} 存在`);
      } else {
        console.log(`   ❌ 表 ${table} 不存在`);
        tablesOk = false;
      }
    } catch (error) {
      console.log(`   ❌ 检查表 ${table} 时出错:`, error.message);
      tablesOk = false;
    }
  }

  if (!tablesOk) {
    console.log('\n⚠️  请执行数据库初始化脚本！');
    console.log('   命令: psql -U postgres -d tiktok_harmony -f ../database/init.sql');
    await pool.end();
    return false;
  }

  // 4. 检查依赖
  console.log('\n4️⃣ 检查依赖包:');
  try {
    require('express');
    require('bcryptjs');
    require('jsonwebtoken');
    require('cors');
    console.log('   ✅ 所有依赖包已安装');
  } catch (error) {
    console.log('   ❌ 依赖包缺失:', error.message);
    console.log('\n💡 请运行: npm install');
    await pool.end();
    return false;
  }

  await pool.end();

  console.log('\n===========================================');
  console.log('✅ 所有检查通过！可以启动服务了');
  console.log('   启动命令: npm start 或 npm run dev');
  console.log('===========================================');
  
  return true;
}

// 运行检查
checkSetup().then(success => {
  process.exit(success ? 0 : 1);
}).catch(error => {
  console.error('检查过程中出错:', error);
  process.exit(1);
});

