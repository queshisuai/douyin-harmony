/**
 * Video.js
 * 视频模型和数据访问层
 */

const { query } = require('../config/database');

class VideoModel {
  /**
   * 创建视频
   */
  static async create(videoData) {
    const { title, coverUrl, videoUrl, authorId, duration, tags, description } = videoData;
    
    // 检查是否有description字段（兼容旧表结构）
    const hasDescription = await this.hasDescriptionColumn();
    
    // 检查是否有users_id字段
    const hasUsersId = await this.hasUsersIdColumn();
    
    // 构建SQL语句，同时支持author_id和users_id
    let sql, params;
    
    if (hasDescription && hasUsersId) {
      sql = `
        INSERT INTO videos (title, cover_url, video_url, author_id, users_id, duration, tags, description, create_time)
        VALUES ($1, $2, $3, $4, $5, $6, $7, $8, NOW())
        RETURNING id, title, cover_url, video_url, author_id, users_id, like_count, 
                   comment_count, share_count, duration, tags, create_time
      `;
      params = [
        title,
        coverUrl || null, // 如果coverUrl为空字符串，存储为null（不存储默认封面）
        videoUrl,
        authorId,
        authorId, // users_id 使用与 author_id 相同的值
        duration || 0,
        tags ? JSON.stringify(tags) : null,
        description || ''
      ];
    } else if (hasDescription) {
      sql = `
        INSERT INTO videos (title, cover_url, video_url, author_id, duration, tags, description, create_time)
        VALUES ($1, $2, $3, $4, $5, $6, $7, NOW())
        RETURNING id, title, cover_url, video_url, author_id, like_count, 
                   comment_count, share_count, duration, tags, create_time
      `;
      params = [
        title,
        coverUrl || null, // 如果coverUrl为空字符串，存储为null（不存储默认封面）
        videoUrl,
        authorId,
        duration || 0,
        tags ? JSON.stringify(tags) : null,
        description || ''
      ];
    } else if (hasUsersId) {
      sql = `
        INSERT INTO videos (title, cover_url, video_url, author_id, users_id, duration, tags, create_time)
        VALUES ($1, $2, $3, $4, $5, $6, $7, NOW())
        RETURNING id, title, cover_url, video_url, author_id, users_id, like_count, 
                   comment_count, share_count, duration, tags, create_time
      `;
      params = [
        title,
        coverUrl || null, // 如果coverUrl为空字符串，存储为null（不存储默认封面）
        videoUrl,
        authorId,
        authorId, // users_id 使用与 author_id 相同的值
        duration || 0,
        tags ? JSON.stringify(tags) : null
      ];
    } else {
      sql = `
      INSERT INTO videos (title, cover_url, video_url, author_id, duration, tags, create_time)
      VALUES ($1, $2, $3, $4, $5, $6, NOW())
      RETURNING id, title, cover_url, video_url, author_id, like_count, 
                 comment_count, share_count, duration, tags, create_time
    `;
      params = [
      title,
      coverUrl || null, // 如果coverUrl为空字符串，存储为null（不存储默认封面）
      videoUrl,
      authorId,
      duration || 0,
      tags ? JSON.stringify(tags) : null
      ];
    }
    
    const result = await query(sql, params);
    
    // 更新用户的视频数量
    await query(
      'UPDATE users SET video_count = video_count + 1 WHERE id = $1',
      [authorId]
    );
    
    return result.rows[0];
  }

  /**
   * 根据ID查找视频（包含作者信息）
   */
  static async findById(id, userId = null) {
    // 确保 id 是整数
    const videoId = parseInt(id);
    const queryUserId = userId ? parseInt(userId) : null;
    
    if (isNaN(videoId)) {
      console.error('[VideoModel] findById: 无效的视频ID', { id, videoId });
      throw new Error('无效的视频ID');
    }
    
    console.log('[VideoModel] 查找视频:', { videoId, queryUserId });
    
    const sql = `
      SELECT 
        v.id, v.title, v.cover_url, v.video_url, v.like_count, 
        v.comment_count, v.share_count, v.duration, v.tags, v.create_time,
        u.id as author_id, u.nickname as author_nickname, u.avatar as author_avatar,
        u.douyin_id as author_douyin_id,
        CASE WHEN $2 IS NOT NULL THEN 
          EXISTS(SELECT 1 FROM video_likes WHERE video_id = v.id AND user_id = $2)
        ELSE false END as is_liked
      FROM videos v
      JOIN users u ON v.author_id = u.id
      WHERE v.id = $1
    `;
    
    const result = await query(sql, [videoId, queryUserId]);
    
    if (result.rows.length === 0) {
      console.warn('[VideoModel] 视频不存在:', { videoId });
      return null;
    }
    
    console.log('[VideoModel] ✅ 视频查找成功:', { videoId, title: result.rows[0].title });
    return result.rows[0];
  }

  /**
   * 获取视频列表（推荐/热门）
   */
  static async getList(options = {}) {
    const { page = 1, pageSize = 20, userId = null, authorId = null } = options;
    const offset = (page - 1) * pageSize;
    
    try {
    let sql = `
      SELECT 
        v.id, v.title, v.cover_url, v.video_url, v.like_count, 
        v.comment_count, v.share_count, v.duration, v.tags, v.create_time,
        u.id as author_id, u.nickname as author_nickname, u.avatar as author_avatar,
        u.douyin_id as author_douyin_id,
          CASE WHEN $1::INT IS NOT NULL THEN 
            EXISTS(SELECT 1 FROM video_likes WHERE video_id = v.id AND user_id = $1::INT)
          ELSE false END as is_liked,
          CASE WHEN $1::INT IS NOT NULL THEN 
            EXISTS(SELECT 1 FROM user_follows WHERE follower_id = $1::INT AND following_id = u.id)
          ELSE false END as is_following
      FROM videos v
      JOIN users u ON v.author_id = u.id
      WHERE 1=1
    `;
    
    const params = [userId];
    let paramIndex = 2;
    
    if (authorId) {
      sql += ` AND v.author_id = $${paramIndex++}`;
      params.push(authorId);
    }
    
    // 随机顺序返回视频，避免按时间顺序固定排序
    sql += ` ORDER BY RANDOM() LIMIT $${paramIndex++}`;
    params.push(pageSize);
      
      console.log('[VideoModel] getList SQL:', sql);
      console.log('[VideoModel] getList params:', params);
    
    const result = await query(sql, params);
      console.log('[VideoModel] getList result count:', result.rows.length);
    return result.rows;
    } catch (error) {
      console.error('[VideoModel] getList error:', error);
      console.error('[VideoModel] getList error stack:', error.stack);
      throw error;
    }
  }

  /**
   * 获取关注用户的视频列表
   */
  static async getFollowingVideos(userId, options = {}) {
    const { page = 1, pageSize = 20 } = options;
    const offset = (page - 1) * pageSize;

    try {
      const sql = `
        SELECT 
          v.id, v.title, v.cover_url, v.video_url, v.like_count, 
          v.comment_count, v.share_count, v.duration, v.tags, v.create_time,
          u.id as author_id, u.nickname as author_nickname, u.avatar as author_avatar,
          u.douyin_id as author_douyin_id,
          true as is_following,
          EXISTS(SELECT 1 FROM video_likes WHERE video_id = v.id AND user_id = $1::INT) as is_liked
        FROM videos v
        JOIN user_follows uf ON uf.following_id = v.author_id AND uf.follower_id = $1::INT
        JOIN users u ON v.author_id = u.id
        ORDER BY v.create_time DESC
        LIMIT $2 OFFSET $3
      `;

      const params = [userId, pageSize, offset];
      console.log('[VideoModel] getFollowingVideos SQL:', sql);
      console.log('[VideoModel] getFollowingVideos params:', params);

      const result = await query(sql, params);
      console.log('[VideoModel] getFollowingVideos result count:', result.rows.length);
      return result.rows;
    } catch (error) {
      console.error('[VideoModel] getFollowingVideos error:', error);
      console.error('[VideoModel] getFollowingVideos stack:', error.stack);
      throw error;
    }
  }

  /**
   * 点赞视频
   */
  static async likeVideo(videoId, userId) {
    // 获取视频作者ID，用于同步作者获赞数
    const authorResult = await query('SELECT author_id FROM videos WHERE id = $1', [videoId]);
    const authorId = authorResult.rows.length > 0 ? authorResult.rows[0].author_id : null;

    // 检查是否已点赞
    const checkSql = 'SELECT id FROM video_likes WHERE video_id = $1 AND user_id = $2';
    const checkResult = await query(checkSql, [videoId, userId]);
    
    if (checkResult.rows.length > 0) {
      // 取消点赞
      await query('DELETE FROM video_likes WHERE video_id = $1 AND user_id = $2', [videoId, userId]);
      await query('UPDATE videos SET like_count = GREATEST(like_count - 1, 0) WHERE id = $1', [videoId]);
      if (authorId) {
        await query('UPDATE users SET like_count = GREATEST(COALESCE(like_count, 0) - 1, 0) WHERE id = $1', [authorId]);
      }
      return { liked: false };
    } else {
      // 点赞
      await query('INSERT INTO video_likes (video_id, user_id, create_time) VALUES ($1, $2, NOW())', [videoId, userId]);
      await query('UPDATE videos SET like_count = like_count + 1 WHERE id = $1', [videoId]);
      if (authorId) {
        await query('UPDATE users SET like_count = COALESCE(like_count, 0) + 1 WHERE id = $1', [authorId]);
      }
      return { liked: true };
    }
  }

  /**
   * 获取用户点赞的视频列表
   */
  static async getLikedVideos(userId, options = {}) {
    const { page = 1, pageSize = 20 } = options;
    const offset = (page - 1) * pageSize;
    
    const sql = `
      SELECT 
        v.id, v.title, v.cover_url, v.video_url, v.like_count, 
        v.comment_count, v.share_count, v.duration, v.tags, v.create_time,
        u.id as author_id, u.nickname as author_nickname, u.avatar as author_avatar,
        u.douyin_id as author_douyin_id,
        true as is_liked,
        EXISTS(SELECT 1 FROM user_follows WHERE follower_id = $1 AND following_id = u.id) as is_following
      FROM video_likes vl
      JOIN videos v ON v.id = vl.video_id
      JOIN users u ON v.author_id = u.id
      WHERE vl.user_id = $1
      ORDER BY vl.create_time DESC
      LIMIT $2 OFFSET $3
    `;
    
    const result = await query(sql, [userId, pageSize, offset]);
    return result.rows;
  }

  /**
   * 删除视频
   */
  static async delete(id, authorId) {
    // 确保 id 和 authorId 都是整数
    const videoId = parseInt(id);
    const userId = parseInt(authorId);
    
    if (isNaN(videoId) || isNaN(userId)) {
      console.error('[VideoModel] delete: 无效的ID参数', { id, authorId, videoId, userId });
      return false;
    }
    
    console.log('[VideoModel] 删除视频:', { videoId, userId });
    
    const sql = 'DELETE FROM videos WHERE id = $1 AND author_id = $2';
    const result = await query(sql, [videoId, userId]);
    
    console.log('[VideoModel] 删除结果:', { rowCount: result.rowCount, videoId, userId });
    
    if (result.rowCount > 0) {
      // 更新用户的视频数量
      await query('UPDATE users SET video_count = GREATEST(video_count - 1, 0) WHERE id = $1', [userId]);
      console.log('[VideoModel] ✅ 视频删除成功，已更新用户视频数量');
    } else {
      console.warn('[VideoModel] ⚠️ 视频删除失败，可能是视频不存在或无权删除');
    }
    
    return result.rowCount > 0;
  }

  /**
   * 检查表是否有description字段
   */
  /**
   * 检查是否有 users_id 字段
   */
  static async hasUsersIdColumn() {
    try {
      const result = await query(`
        SELECT column_name 
        FROM information_schema.columns 
        WHERE table_name = 'videos' 
        AND column_name = 'users_id'
      `);
      return result.rows.length > 0;
    } catch (error) {
      console.error('[VideoModel] Error checking users_id column:', error);
      return false;
    }
  }

  /**
   * 检查是否有 description 字段
   */
  static async hasDescriptionColumn() {
    try {
      const sql = `
        SELECT column_name 
        FROM information_schema.columns 
        WHERE table_name = 'videos' AND column_name = 'description'
      `;
      const result = await query(sql);
      return result.rows.length > 0;
    } catch (error) {
      return false;
    }
  }
}

module.exports = VideoModel;

