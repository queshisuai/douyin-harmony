/**
 * Notification.js
 * 系统通知模型和数据访问层
 */

const { query } = require('../config/database');

class NotificationModel {
  /**
   * 创建通知
   */
  static async create(notificationData) {
    const {
      userId,
      type,
      title,
      content,
      relatedUserId = null,
      relatedVideoId = null,
      relatedCommentId = null
    } = notificationData;
    
    const sql = `
      INSERT INTO notifications (
        user_id, type, title, content,
        related_user_id, related_video_id, related_comment_id,
        create_time
      )
      VALUES ($1, $2, $3, $4, $5, $6, $7, NOW())
      RETURNING *
    `;
    
    const result = await query(sql, [
      parseInt(userId),
      type,
      title,
      content,
      relatedUserId ? parseInt(relatedUserId) : null,
      relatedVideoId ? parseInt(relatedVideoId) : null,
      relatedCommentId ? parseInt(relatedCommentId) : null
    ]);
    
    return result.rows[0];
  }

  /**
   * 获取用户的通知列表
   */
  static async getByUserId(userId, options = {}) {
    const { page = 1, pageSize = 20, type = null } = options;
    const offset = (page - 1) * pageSize;
    
    let sql = `
      SELECT 
        n.*,
        u.nickname as related_user_nickname,
        u.avatar as related_user_avatar,
        u.douyin_id as related_user_douyin_id
      FROM notifications n
      LEFT JOIN users u ON n.related_user_id = u.id
      WHERE n.user_id = $1
    `;
    
    const params = [parseInt(userId)];
    
    if (type) {
      sql += ` AND n.type = $${params.length + 1}`;
      params.push(type);
    }
    
    sql += ` ORDER BY n.create_time DESC LIMIT $${params.length + 1} OFFSET $${params.length + 2}`;
    params.push(pageSize, offset);
    
    const result = await query(sql, params);
    return result.rows;
  }

  /**
   * 标记通知为已读
   */
  static async markAsRead(notificationId, userId) {
    const sql = `
      UPDATE notifications
      SET is_read = true, read_time = NOW()
      WHERE id = $1 AND user_id = $2 AND is_read = false
      RETURNING *
    `;
    
    const result = await query(sql, [notificationId, parseInt(userId)]);
    return result.rows[0];
  }

  /**
   * 标记所有通知为已读
   */
  static async markAllAsRead(userId) {
    const sql = `
      UPDATE notifications
      SET is_read = true, read_time = NOW()
      WHERE user_id = $1 AND is_read = false
      RETURNING COUNT(*) as count
    `;
    
    const result = await query(sql, [parseInt(userId)]);
    return parseInt(result.rows[0].count) || 0;
  }

  /**
   * 获取未读通知数
   */
  static async getUnreadCount(userId, type = null) {
    let sql = `
      SELECT COUNT(*) as count
      FROM notifications
      WHERE user_id = $1 AND is_read = false
    `;
    
    const params = [parseInt(userId)];
    
    if (type) {
      sql += ` AND type = $2`;
      params.push(type);
    }
    
    const result = await query(sql, params);
    return parseInt(result.rows[0].count) || 0;
  }

  /**
   * 删除通知
   */
  static async delete(notificationId, userId) {
    const sql = `
      DELETE FROM notifications
      WHERE id = $1 AND user_id = $2
      RETURNING *
    `;
    
    const result = await query(sql, [notificationId, parseInt(userId)]);
    return result.rows[0];
  }
}

module.exports = NotificationModel;

