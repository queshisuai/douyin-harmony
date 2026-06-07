/**
 * Message.js
 * 消息模型和数据访问层
 */

const { query } = require('../config/database');

class MessageModel {
  /**
   * 创建消息
   */
  static async create(messageData) {
    const { conversationId, senderId, receiverId, content, messageType = 'text', mediaUrl = null } = messageData;
    
    // 确保类型正确
    const convId = parseInt(conversationId);
    const sendId = parseInt(senderId);
    const recvId = parseInt(receiverId);
    
    console.log('[MessageModel] 创建消息:', {
      conversationId: convId,
      senderId: sendId,
      receiverId: recvId,
      content: content,
      messageType: messageType
    });
    
    const sql = `
      INSERT INTO messages (conversation_id, sender_id, receiver_id, content, message_type, media_url, create_time)
      VALUES ($1, $2, $3, $4, $5, $6, NOW())
      RETURNING *
    `;
    
    try {
      const result = await query(sql, [
        convId,
        sendId,
        recvId,
        content,
        messageType,
        mediaUrl
      ]);
      
      console.log('[MessageModel] 消息创建成功:', result.rows[0]);
      return result.rows[0];
    } catch (error) {
      console.error('[MessageModel] 创建消息失败:', error);
      throw error;
    }
  }

  /**
   * 获取会话的消息列表
   */
  static async getByConversationId(conversationId, options = {}) {
    const { page = 1, pageSize = 50 } = options;
    const offset = (page - 1) * pageSize;
    
    // 确保 conversationId 是整数
    const convId = parseInt(conversationId);
    
    console.log('[MessageModel] 获取消息列表:', {
      conversationId: convId,
      page: page,
      pageSize: pageSize,
      offset: offset
    });
    
    const sql = `
      SELECT 
        m.*,
        u.nickname as sender_nickname,
        u.avatar as sender_avatar,
        u.douyin_id as sender_douyin_id
      FROM messages m
      LEFT JOIN users u ON m.sender_id = u.id
      WHERE m.conversation_id = $1
      ORDER BY m.create_time DESC
      LIMIT $2 OFFSET $3
    `;
    
    try {
      const result = await query(sql, [convId, pageSize, offset]);
      console.log('[MessageModel] 查询到消息数量:', result.rows.length);
      if (result.rows.length > 0) {
        console.log('[MessageModel] 第一条消息:', {
          id: result.rows[0].id,
          content: result.rows[0].content,
          sender_id: result.rows[0].sender_id,
          sender_nickname: result.rows[0].sender_nickname
        });
      }
      return result.rows.reverse(); // 反转顺序，让最早的消息在前
    } catch (error) {
      console.error('[MessageModel] 获取消息列表失败:', error);
      throw error;
    }
  }

  /**
   * 标记消息为已读
   */
  static async markAsRead(messageId, userId) {
    const sql = `
      UPDATE messages
      SET is_read = true, read_time = NOW()
      WHERE id = $1 AND receiver_id = $2 AND is_read = false
      RETURNING *
    `;
    
    const result = await query(sql, [messageId, parseInt(userId)]);
    return result.rows[0];
  }

  /**
   * 标记会话的所有消息为已读
   */
  static async markConversationAsRead(conversationId, userId) {
    // 确保类型正确
    const convId = parseInt(conversationId);
    const uId = parseInt(userId);
    
    console.log('[MessageModel] 标记已读:', {
      conversationId: convId,
      userId: uId
    });
    
    const sql = `
      UPDATE messages
      SET is_read = true, read_time = NOW()
      WHERE conversation_id = $1 AND receiver_id = $2 AND is_read = false
    `;
    
    try {
      const result = await query(sql, [convId, uId]);
      console.log('[MessageModel] 标记已读成功，更新行数:', result.rowCount);
      
      // 返回更新的行数
      return {
        count: result.rowCount || 0
      };
    } catch (error) {
      console.error('[MessageModel] 标记已读失败:', error);
      throw error;
    }
  }

  /**
   * 获取未读消息数
   */
  static async getUnreadCount(userId) {
    const sql = `
      SELECT COUNT(*) as count
      FROM messages
      WHERE receiver_id = $1 AND is_read = false
    `;
    
    const result = await query(sql, [parseInt(userId)]);
    return parseInt(result.rows[0].count) || 0;
  }
}

module.exports = MessageModel;

