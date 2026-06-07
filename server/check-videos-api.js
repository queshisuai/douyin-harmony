/**
 * 检查视频列表 API 的诊断脚本
 */

const { query } = require('./src/config/database');

async function checkDatabase() {
  try {
    console.log('===========================================');
    console.log('🔍 检查数据库状态...\n');
    
    // 1. 检查 videos 表是否存在
    console.log('1. 检查 videos 表...');
    const videosTable = await query(`
      SELECT EXISTS (
        SELECT FROM information_schema.tables 
        WHERE table_name = 'videos'
      )
    `);
    console.log('   videos 表存在:', videosTable.rows[0].exists);
    
    if (videosTable.rows[0].exists) {
      const videosCount = await query('SELECT COUNT(*) as count FROM videos');
      console.log('   videos 表记录数:', videosCount.rows[0].count);
    }
    
    // 2. 检查 users 表是否存在
    console.log('\n2. 检查 users 表...');
    const usersTable = await query(`
      SELECT EXISTS (
        SELECT FROM information_schema.tables 
        WHERE table_name = 'users'
      )
    `);
    console.log('   users 表存在:', usersTable.rows[0].exists);
    
    if (usersTable.rows[0].exists) {
      const usersCount = await query('SELECT COUNT(*) as count FROM users');
      console.log('   users 表记录数:', usersCount.rows[0].count);
    }
    
    // 3. 检查 video_likes 表是否存在
    console.log('\n3. 检查 video_likes 表...');
    const likesTable = await query(`
      SELECT EXISTS (
        SELECT FROM information_schema.tables 
        WHERE table_name = 'video_likes'
      )
    `);
    console.log('   video_likes 表存在:', likesTable.rows[0].exists);
    
    // 4. 测试 JOIN 查询
    console.log('\n4. 测试 JOIN 查询...');
    try {
      const joinTest = await query(`
        SELECT 
          v.id, v.title, v.cover_url, v.video_url, v.like_count, 
          v.comment_count, v.share_count, v.duration, v.tags, v.create_time,
          u.id as author_id, u.nickname as author_nickname, u.avatar as author_avatar,
          u.douyin_id as author_douyin_id
        FROM videos v
        JOIN users u ON v.author_id = u.id
        ORDER BY v.create_time DESC
        LIMIT 5
      `);
      console.log('   JOIN 查询成功，返回记录数:', joinTest.rows.length);
      if (joinTest.rows.length > 0) {
        console.log('   第一条记录:', JSON.stringify(joinTest.rows[0], null, 2));
      }
    } catch (error) {
      console.error('   JOIN 查询失败:', error.message);
      console.error('   错误详情:', error.stack);
    }
    
    // 5. 检查 videos 表的字段
    console.log('\n5. 检查 videos 表字段...');
    const videosColumns = await query(`
      SELECT column_name, data_type 
      FROM information_schema.columns 
      WHERE table_name = 'videos'
      ORDER BY ordinal_position
    `);
    console.log('   videos 表字段:');
    videosColumns.rows.forEach(col => {
      console.log(`     - ${col.column_name} (${col.data_type})`);
    });
    
    // 6. 检查 users 表的字段
    console.log('\n6. 检查 users 表字段...');
    const usersColumns = await query(`
      SELECT column_name, data_type 
      FROM information_schema.columns 
      WHERE table_name = 'users'
      ORDER BY ordinal_position
    `);
    console.log('   users 表字段:');
    usersColumns.rows.forEach(col => {
      console.log(`     - ${col.column_name} (${col.data_type})`);
    });
    
    console.log('\n===========================================');
    console.log('✅ 检查完成');
    
  } catch (error) {
    console.error('\n❌ 检查失败:', error.message);
    console.error('错误详情:', error.stack);
    process.exit(1);
  } finally {
    process.exit(0);
  }
}

checkDatabase();

