/**
 * User.js
 * 用户模型和数据访问层
 */

require('dotenv').config(); // 确保加载环境变量
const { query } = require('../config/database');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');

class UserModel {
  /**
   * 创建用户
   */
  static async create(userData) {
    const { nickname, password, avatar, signature, gender, location } = userData;
    
    // 加密密码
    const hashedPassword = await bcrypt.hash(password, 10);
    
    // 生成抖音号（随机8位数字）
    const douyinId = Math.floor(10000000 + Math.random() * 90000000).toString();
    
    const sql = `
      INSERT INTO users (nickname, password, avatar, signature, gender, location, douyin_id, create_time)
      VALUES ($1, $2, $3, $4, $5, $6, $7, NOW())
      RETURNING id, nickname, avatar, signature, gender, location, douyin_id, create_time
    `;
    
    const result = await query(sql, [
      nickname,
      hashedPassword,
      avatar || '',
      signature || '',
      gender || 'unknown',
      location || '',
      douyinId
    ]);
    
    return result.rows[0];
  }

  /**
   * 根据ID查找用户
   */
  static async findById(id) {
    const sql = `
      SELECT id, nickname, avatar, signature, gender, location, douyin_id, 
             follower_count, following_count, like_count, video_count, create_time
      FROM users
      WHERE id = $1
    `;
    
    const result = await query(sql, [id]);
    return result.rows[0];
  }

  /**
   * 根据抖音号查找用户
   */
  static async findByDouyinId(douyinId) {
    const sql = `
      SELECT id, nickname, avatar, signature, gender, location, douyin_id,
             follower_count, following_count, like_count, video_count, create_time
      FROM users
      WHERE douyin_id = $1
    `;
    
    const result = await query(sql, [douyinId]);
    return result.rows[0];
  }

  /**
   * 获取互关数量（双方互相关注）
   */
  static async getMutualFollowCount(userId) {
    const sql = `
      SELECT COUNT(*) AS mutual_count
      FROM user_follows uf1
      JOIN user_follows uf2
        ON uf1.follower_id = uf2.following_id
       AND uf1.following_id = uf2.follower_id
      WHERE uf1.follower_id = $1
    `;
    const result = await query(sql, [userId]);
    const count = result.rows.length > 0 ? parseInt(result.rows[0].mutual_count) : 0;
    return isNaN(count) ? 0 : count;
  }

  /**
   * 获取互相关注的用户列表（好友列表）
   */
  static async getMutualFollows(userId, options = {}) {
    try {
      const { page = 1, pageSize = 50 } = options;
      const offset = (page - 1) * pageSize;
      
      // 确保userId是整数
      const userIdInt = parseInt(userId);
      if (isNaN(userIdInt)) {
        throw new Error(`Invalid userId: ${userId}`);
      }
      
      console.log('[UserModel] getMutualFollows - userId:', userIdInt, 'page:', page, 'pageSize:', pageSize);
      
      // 查询互相关注的用户
      // uf1: 当前用户关注的人 (follower_id = 当前用户, following_id = 被关注用户)
      // uf2: 被关注用户也关注了当前用户 (follower_id = 被关注用户, following_id = 当前用户)
      const sql = `
        SELECT 
          u.id,
          u.nickname,
          u.avatar,
          u.signature,
          u.douyin_id,
          u.follower_count,
          u.following_count,
          u.video_count,
          u.create_time
        FROM user_follows uf1
        INNER JOIN user_follows uf2
          ON uf1.following_id = uf2.follower_id
         AND uf1.follower_id = uf2.following_id
        INNER JOIN users u
          ON uf1.following_id = u.id
        WHERE uf1.follower_id = $1
        ORDER BY u.create_time DESC
        LIMIT $2 OFFSET $3
      `;
      
      console.log('[UserModel] getMutualFollows - SQL:', sql);
      console.log('[UserModel] getMutualFollows - Params:', [userIdInt, pageSize, offset]);
      
      const result = await query(sql, [userIdInt, pageSize, offset]);
      
      console.log('[UserModel] getMutualFollows - Result count:', result.rows.length);
      
      return result.rows;
    } catch (error) {
      console.error('[UserModel] getMutualFollows error:', error);
      console.error('[UserModel] getMutualFollows error stack:', error.stack);
      throw error;
    }
  }

  /**
   * 获取获赞总数（该用户所有作品的 like_count 之和）
   */
  static async getLikeCountFromVideos(userId) {
    const sql = `
      SELECT COALESCE(SUM(like_count), 0) AS like_sum
      FROM videos
      WHERE author_id = $1
    `;
    const result = await query(sql, [userId]);
    const sum = result.rows.length > 0 ? parseInt(result.rows[0].like_sum) : 0;
    return isNaN(sum) ? 0 : sum;
  }

  /**
   * 根据昵称查找用户
   */
  static async findByNickname(nickname) {
    const sql = `
      SELECT id, nickname, password, avatar, signature, gender, location, douyin_id,
             follower_count, following_count, like_count, video_count, create_time
      FROM users
      WHERE nickname = $1
    `;
    
    const result = await query(sql, [nickname]);
    return result.rows[0];
  }

  /**
   * 验证用户密码
   */
  static async verifyPassword(user, password) {
    return await bcrypt.compare(password, user.password);
  }

  /**
   * 生成JWT Token
   */
  static generateToken(user) {
    const secret = process.env.JWT_SECRET;
    if (!secret) {
      console.error('[User] JWT_SECRET is not set in environment variables');
      throw new Error('JWT_SECRET配置缺失，请检查.env文件');
    }
    
    return jwt.sign(
      { id: user.id, nickname: user.nickname },
      secret,
      { expiresIn: process.env.JWT_EXPIRES_IN || '7d' }
    );
  }

  /**
   * 更新用户信息
   */
  static async update(id, updateData) {
    const fields = [];
    const values = [];
    let paramIndex = 1;

    if (updateData.nickname) {
      fields.push(`nickname = $${paramIndex++}`);
      values.push(updateData.nickname);
    }
    if (updateData.avatar) {
      fields.push(`avatar = $${paramIndex++}`);
      values.push(updateData.avatar);
    }
    if (updateData.signature) {
      fields.push(`signature = $${paramIndex++}`);
      values.push(updateData.signature);
    }
    if (updateData.gender) {
      fields.push(`gender = $${paramIndex++}`);
      values.push(updateData.gender);
    }
    if (updateData.location) {
      fields.push(`location = $${paramIndex++}`);
      values.push(updateData.location);
    }

    if (fields.length === 0) {
      return await this.findById(id);
    }

    values.push(id);
    const sql = `
      UPDATE users
      SET ${fields.join(', ')}, update_time = NOW()
      WHERE id = $${paramIndex}
      RETURNING id, nickname, avatar, signature, gender, location, douyin_id,
                 follower_count, following_count, like_count, video_count, create_time
    `;

    const result = await query(sql, values);
    return result.rows[0];
  }

  /**
   * 更新统计数据
   */
  static async updateStats(userId, stats) {
    const fields = [];
    const values = [];
    let paramIndex = 1;

    if (stats.followerCount !== undefined) {
      fields.push(`follower_count = $${paramIndex++}`);
      values.push(stats.followerCount);
    }
    if (stats.followingCount !== undefined) {
      fields.push(`following_count = $${paramIndex++}`);
      values.push(stats.followingCount);
    }
    if (stats.likeCount !== undefined) {
      fields.push(`like_count = $${paramIndex++}`);
      values.push(stats.likeCount);
    }
    if (stats.videoCount !== undefined) {
      fields.push(`video_count = $${paramIndex++}`);
      values.push(stats.videoCount);
    }

    if (fields.length === 0) return;

    values.push(userId);
    const sql = `
      UPDATE users
      SET ${fields.join(', ')}
      WHERE id = $${paramIndex}
    `;

    await query(sql, values);
  }
}

module.exports = UserModel;

