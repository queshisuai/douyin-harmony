/**
 * Conversation.js
 * 会话模型和数据访问层
 */

const { query } = require('../config/database');

class ConversationModel {
  /**
   * 获取或创建会话
   * 确保 user1_id < user2_id
   */
  static async getOrCreate(userId1, userId2) {
    const user1Id = Math.min(parseInt(userId1), parseInt(userId2));
    const user2Id = Math.max(parseInt(userId1), parseInt(userId2));
    
    // 先查找是否存在
    const findSql = `
      SELECT * FROM conversations
      WHERE user1_id = $1 AND user2_id = $2
    `;
    
    const findResult = await query(findSql, [user1Id, user2Id]);
    
    if (findResult.rows.length > 0) {
      return findResult.rows[0];
    }
    
    // 不存在则创建
    const createSql = `
      INSERT INTO conversations (user1_id, user2_id, create_time, update_time)
      VALUES ($1, $2, NOW(), NOW())
      RETURNING *
    `;
    
    const createResult = await query(createSql, [user1Id, user2Id]);
    return createResult.rows[0];
  }

  /**
   * 获取用户的会话列表
   */
  static async getByUserId(userId, options = {}) {
    const { page = 1, pageSize = 20 } = options;
    const offset = (page - 1) * pageSize;
    const userIdInt = parseInt(userId);
    
    const sql = `
      SELECT 
        c.*,
        CASE 
          WHEN c.user1_id = $1 THEN u2.id
          ELSE u1.id
        END as other_user_id,
        CASE 
          WHEN c.user1_id = $1 THEN u2.nickname
          ELSE u1.nickname
        END as other_user_nickname,
        CASE 
          WHEN c.user1_id = $1 THEN u2.avatar
          ELSE u1.avatar
        END as other_user_avatar,
        CASE 
          WHEN c.user1_id = $1 THEN u2.douyin_id
          ELSE u1.douyin_id
        END as other_user_douyin_id,
        CASE 
          WHEN c.user1_id = $1 THEN c.unread_count_user1
          ELSE c.unread_count_user2
        END as unread_count
      FROM conversations c
      LEFT JOIN users u1 ON c.user1_id = u1.id
      LEFT JOIN users u2 ON c.user2_id = u2.id
      WHERE c.user1_id = $1 OR c.user2_id = $1
      ORDER BY c.last_message_time DESC NULLS LAST, c.create_time DESC
      LIMIT $2 OFFSET $3
    `;
    
    const result = await query(sql, [userIdInt, pageSize, offset]);
    return result.rows;
  }

  /**
   * 更新会话的最后一条消息
   */
  static async updateLastMessage(conversationId, messageId, messageContent, senderId) {
    const conversation = await query('SELECT * FROM conversations WHERE id = $1', [conversationId]);
    
    if (conversation.rows.length === 0) {
      throw new Error('Conversation not found');
    }
    
    const conv = conversation.rows[0];
    const isUser1 = parseInt(senderId) === conv.user1_id;
    
    // 更新最后一条消息信息
    const updateSql = `
      UPDATE conversations
      SET last_message_id = $1,
          last_message_content = $2,
          last_message_time = NOW(),
          update_time = NOW(),
          ${isUser1 ? 'unread_count_user2' : 'unread_count_user1'} = ${isUser1 ? 'unread_count_user2' : 'unread_count_user1'} + 1
      WHERE id = $3
      RETURNING *
    `;
    
    const result = await query(updateSql, [messageId, messageContent, conversationId]);
    return result.rows[0];
  }

  /**
   * 清除未读数
   */
  static async clearUnread(conversationId, userId) {
    const conversation = await query('SELECT * FROM conversations WHERE id = $1', [conversationId]);
    
    if (conversation.rows.length === 0) {
      throw new Error('Conversation not found');
    }
    
    const conv = conversation.rows[0];
    const isUser1 = parseInt(userId) === conv.user1_id;
    
    const updateSql = `
      UPDATE conversations
      SET ${isUser1 ? 'unread_count_user1' : 'unread_count_user2'} = 0,
          update_time = NOW()
      WHERE id = $1
      RETURNING *
    `;
    
    const result = await query(updateSql, [conversationId]);
    return result.rows[0];
  }

  /**
   * 获取会话详情
   */
  static async getById(conversationId, userId) {
    const sql = `
      SELECT 
        c.*,
        CASE 
          WHEN c.user1_id = $2 THEN u2.id
          ELSE u1.id
        END as other_user_id,
        CASE 
          WHEN c.user1_id = $2 THEN u2.nickname
          ELSE u1.nickname
        END as other_user_nickname,
        CASE 
          WHEN c.user1_id = $2 THEN u2.avatar
          ELSE u1.avatar
        END as other_user_avatar,
        CASE 
          WHEN c.user1_id = $2 THEN u2.douyin_id
          ELSE u1.douyin_id
        END as other_user_douyin_id,
        CASE 
          WHEN c.user1_id = $2 THEN c.unread_count_user1
          ELSE c.unread_count_user2
        END as unread_count
      FROM conversations c
      LEFT JOIN users u1 ON c.user1_id = u1.id
      LEFT JOIN users u2 ON c.user2_id = u2.id
      WHERE c.id = $1 AND (c.user1_id = $2 OR c.user2_id = $2)
    `;
    
    const result = await query(sql, [conversationId, parseInt(userId)]);
    return result.rows[0] || null;
  }
}

module.exports = ConversationModel;

