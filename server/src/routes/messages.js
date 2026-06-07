/**
 * messages.js
 * 消息相关路由
 */

const express = require('express');
const router = express.Router();
const ConversationModel = require('../models/Conversation');
const MessageModel = require('../models/Message');
const NotificationModel = require('../models/Notification');
const { authenticate } = require('../middleware/auth');

/**
 * 获取用户的会话列表
 */
router.get('/conversations', authenticate, async (req, res) => {
  try {
    const userId = req.user.id;
    const { page = 1, pageSize = 20 } = req.query;
    
    const conversations = await ConversationModel.getByUserId(userId, {
      page: parseInt(page),
      pageSize: parseInt(pageSize)
    });
    
    // 格式化数据
    const formattedConversations = conversations.map(conv => ({
      id: conv.id.toString(),
      otherUser: {
        id: conv.other_user_id ? conv.other_user_id.toString() : '',
        nickname: conv.other_user_nickname || '用户',
        avatar: conv.other_user_avatar || '',
        douyinId: conv.other_user_douyin_id || ''
      },
      lastMessage: conv.last_message_content || '',
      lastMessageTime: conv.last_message_time || conv.create_time,
      unreadCount: parseInt(conv.unread_count) || 0,
      createTime: conv.create_time
    }));
    
    res.json({
      code: 200,
      message: '获取会话列表成功',
      data: formattedConversations
    });
  } catch (error) {
    console.error('[Messages] 获取会话列表失败:', error);
    res.status(500).json({
      code: 500,
      message: '获取会话列表失败',
      data: null
    });
  }
});

/**
 * 获取会话的消息列表
 */
router.get('/conversations/:conversationId/messages', authenticate, async (req, res) => {
  try {
    const { conversationId } = req.params;
    const userId = req.user.id;
    const { page = 1, pageSize = 50 } = req.query;
    
    console.log('[Messages] 获取消息列表请求:', {
      conversationId: conversationId,
      userId: userId,
      page: page,
      pageSize: pageSize
    });
    
    // 验证会话是否属于当前用户
    const conversation = await ConversationModel.getById(conversationId, userId);
    if (!conversation) {
      console.warn('[Messages] 会话不存在:', { conversationId, userId });
      return res.status(404).json({
        code: 404,
        message: '会话不存在',
        data: null
      });
    }
    
    console.log('[Messages] 会话验证通过，开始查询消息');
    
    const messages = await MessageModel.getByConversationId(conversationId, {
      page: parseInt(page),
      pageSize: parseInt(pageSize)
    });
    
    console.log('[Messages] 查询到消息数量:', messages.length);
    
    // 格式化数据
    const formattedMessages = messages.map(msg => {
      // 确保时间戳格式正确（如果是 Date 对象，转换为 ISO 字符串）
      let createTime = msg.create_time;
      if (createTime instanceof Date) {
        createTime = createTime.toISOString();
      } else if (createTime) {
        createTime = createTime.toString();
      }
      
      let readTime = msg.read_time;
      if (readTime instanceof Date) {
        readTime = readTime.toISOString();
      } else if (readTime) {
        readTime = readTime.toString();
      }
      
      return {
        id: msg.id.toString(),
        conversationId: msg.conversation_id.toString(),
        sender: {
          id: msg.sender_id.toString(),
          nickname: msg.sender_nickname || '用户',
          avatar: msg.sender_avatar || '',
          douyinId: msg.sender_douyin_id || ''
        },
        content: msg.content || '',
        messageType: msg.message_type || 'text',
        mediaUrl: msg.media_url || '',
        isRead: msg.is_read || false,
        readTime: readTime,
        createTime: createTime
      };
    });
    
    res.json({
      code: 200,
      message: '获取消息列表成功',
      data: formattedMessages
    });
  } catch (error) {
    console.error('[Messages] 获取消息列表失败:', error);
    console.error('[Messages] 错误详情:', {
      message: error.message,
      stack: error.stack,
      conversationId: req.params.conversationId,
      userId: req.user?.id
    });
    res.status(500).json({
      code: 500,
      message: `获取消息列表失败: ${error.message}`,
      data: null
    });
  }
});

/**
 * 发送消息
 */
router.post('/conversations/:conversationId/messages', authenticate, async (req, res) => {
  try {
    const { conversationId } = req.params;
    const userId = req.user.id;
    const { content, messageType = 'text', mediaUrl = null } = req.body;
    
    console.log('[Messages] 发送消息请求:', {
      conversationId: conversationId,
      userId: userId,
      content: content,
      messageType: messageType
    });
    
    if (!content || content.trim().length === 0) {
      console.warn('[Messages] 消息内容为空');
      return res.status(400).json({
        code: 400,
        message: '消息内容不能为空',
        data: null
      });
    }
    
    // 验证会话是否属于当前用户
    const conversation = await ConversationModel.getById(conversationId, userId);
    if (!conversation) {
      console.warn('[Messages] 会话不存在:', { conversationId, userId });
      return res.status(404).json({
        code: 404,
        message: '会话不存在',
        data: null
      });
    }
    
    console.log('[Messages] 会话验证通过，会话信息:', {
      id: conversation.id,
      user1_id: conversation.user1_id,
      user2_id: conversation.user2_id
    });
    
    // 确定接收者
    const receiverId = conversation.user1_id === parseInt(userId) 
      ? conversation.user2_id 
      : conversation.user1_id;
    
    console.log('[Messages] 确定接收者:', {
      senderId: userId,
      receiverId: receiverId
    });
    
    // 创建消息
    const message = await MessageModel.create({
      conversationId,
      senderId: userId,
      receiverId,
      content: content.trim(),
      messageType,
      mediaUrl
    });
    
    console.log('[Messages] 消息创建成功:', {
      id: message.id,
      content: message.content
    });
    
    // 更新会话的最后一条消息
    await ConversationModel.updateLastMessage(
      conversationId,
      message.id,
      content.trim(),
      userId
    );
    
    // 格式化返回数据
    const formattedMessage = {
      id: message.id.toString(),
      conversationId: message.conversation_id.toString(),
      sender: {
        id: userId.toString(),
        nickname: req.user.nickname || '用户',
        avatar: req.user.avatar || '',
        douyinId: req.user.douyin_id || ''
      },
      content: message.content,
      messageType: message.message_type,
      mediaUrl: message.media_url || '',
      isRead: false,
      createTime: message.create_time
    };
    
    res.json({
      code: 200,
      message: '发送消息成功',
      data: formattedMessage
    });
  } catch (error) {
    console.error('[Messages] 发送消息失败:', error);
    console.error('[Messages] 错误详情:', {
      message: error.message,
      stack: error.stack,
      conversationId: req.params.conversationId,
      userId: req.user?.id,
      body: req.body
    });
    res.status(500).json({
      code: 500,
      message: `发送消息失败: ${error.message}`,
      data: null
    });
  }
});

/**
 * 创建或获取会话
 */
router.post('/conversations', authenticate, async (req, res) => {
  try {
    const userId = req.user.id;
    const { otherUserId } = req.body;
    
    if (!otherUserId) {
      return res.status(400).json({
        code: 400,
        message: '对方用户ID不能为空',
        data: null
      });
    }
    
    if (parseInt(userId) === parseInt(otherUserId)) {
      return res.status(400).json({
        code: 400,
        message: '不能与自己创建会话',
        data: null
      });
    }
    
    const conversation = await ConversationModel.getOrCreate(userId, otherUserId);
    
    // 格式化数据
    const formattedConversation = {
      id: conversation.id.toString(),
      otherUser: {
        id: conversation.user1_id === parseInt(userId) 
          ? conversation.user2_id.toString()
          : conversation.user1_id.toString(),
        nickname: '', // 需要查询用户信息
        avatar: '',
        douyinId: ''
      },
      lastMessage: conversation.last_message_content || '',
      lastMessageTime: conversation.last_message_time || conversation.create_time,
      unreadCount: 0,
      createTime: conversation.create_time
    };
    
    res.json({
      code: 200,
      message: '获取会话成功',
      data: formattedConversation
    });
  } catch (error) {
    console.error('[Messages] 创建会话失败:', error);
    res.status(500).json({
      code: 500,
      message: '创建会话失败',
      data: null
    });
  }
});

/**
 * 标记会话消息为已读
 */
router.put('/conversations/:conversationId/read', authenticate, async (req, res) => {
  try {
    const { conversationId } = req.params;
    const userId = req.user.id;
    
    // 验证会话是否属于当前用户
    const conversation = await ConversationModel.getById(conversationId, userId);
    if (!conversation) {
      return res.status(404).json({
        code: 404,
        message: '会话不存在',
        data: null
      });
    }
    
    // 标记消息为已读
    await MessageModel.markConversationAsRead(conversationId, userId);
    
    // 清除未读数
    await ConversationModel.clearUnread(conversationId, userId);
    
    res.json({
      code: 200,
      message: '标记已读成功',
      data: null
    });
  } catch (error) {
    console.error('[Messages] 标记已读失败:', error);
    console.error('[Messages] 错误详情:', {
      message: error.message,
      stack: error.stack,
      conversationId: req.params.conversationId,
      userId: req.user?.id
    });
    res.status(500).json({
      code: 500,
      message: `标记已读失败: ${error.message}`,
      data: null
    });
  }
});

/**
 * 获取系统通知列表
 */
router.get('/notifications', authenticate, async (req, res) => {
  try {
    const userId = req.user.id;
    const { page = 1, pageSize = 20, type = null } = req.query;
    
    const notifications = await NotificationModel.getByUserId(userId, {
      page: parseInt(page),
      pageSize: parseInt(pageSize),
      type
    });
    
    // 格式化数据
    const formattedNotifications = notifications.map(notif => ({
      id: notif.id.toString(),
      type: notif.type,
      title: notif.title || '',
      content: notif.content || '',
      relatedUser: notif.related_user_id ? {
        id: notif.related_user_id.toString(),
        nickname: notif.related_user_nickname || '用户',
        avatar: notif.related_user_avatar || '',
        douyinId: notif.related_user_douyin_id || ''
      } : null,
      relatedVideoId: notif.related_video_id ? notif.related_video_id.toString() : null,
      relatedCommentId: notif.related_comment_id ? notif.related_comment_id.toString() : null,
      isRead: notif.is_read || false,
      readTime: notif.read_time,
      createTime: notif.create_time
    }));
    
    res.json({
      code: 200,
      message: '获取通知列表成功',
      data: formattedNotifications
    });
  } catch (error) {
    console.error('[Messages] 获取通知列表失败:', error);
    res.status(500).json({
      code: 500,
      message: '获取通知列表失败',
      data: null
    });
  }
});

/**
 * 标记通知为已读
 */
router.put('/notifications/:notificationId/read', authenticate, async (req, res) => {
  try {
    const { notificationId } = req.params;
    const userId = req.user.id;
    
    const notification = await NotificationModel.markAsRead(notificationId, userId);
    
    if (!notification) {
      return res.status(404).json({
        code: 404,
        message: '通知不存在或已读',
        data: null
      });
    }
    
    res.json({
      code: 200,
      message: '标记已读成功',
      data: null
    });
  } catch (error) {
    console.error('[Messages] 标记通知已读失败:', error);
    res.status(500).json({
      code: 500,
      message: '标记通知已读失败',
      data: null
    });
  }
});

/**
 * 标记所有通知为已读
 */
router.put('/notifications/read-all', authenticate, async (req, res) => {
  try {
    const userId = req.user.id;
    
    const count = await NotificationModel.markAllAsRead(userId);
    
    res.json({
      code: 200,
      message: '标记所有通知已读成功',
      data: { count }
    });
  } catch (error) {
    console.error('[Messages] 标记所有通知已读失败:', error);
    res.status(500).json({
      code: 500,
      message: '标记所有通知已读失败',
      data: null
    });
  }
});

/**
 * 获取未读消息数
 */
router.get('/unread-count', authenticate, async (req, res) => {
  try {
    const userId = req.user.id;
    
    const messageCount = await MessageModel.getUnreadCount(userId);
    const notificationCount = await NotificationModel.getUnreadCount(userId);
    
    res.json({
      code: 200,
      message: '获取未读数成功',
      data: {
        messageCount,
        notificationCount,
        total: messageCount + notificationCount
      }
    });
  } catch (error) {
    console.error('[Messages] 获取未读数失败:', error);
    res.status(500).json({
      code: 500,
      message: '获取未读数失败',
      data: null
    });
  }
});

module.exports = router;

