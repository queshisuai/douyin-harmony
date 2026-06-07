/**
 * Message.ts
 * 
 * 消息数据模型
 * 定义消息相关的数据结构
 */

import { User } from './User';

/**
 * 消息类型
 */
export type MessageType = 'text' | 'image' | 'video' | 'audio';

/**
 * 消息信息接口
 */
export interface Message {
  id: string;
  conversationId: string;
  sender: User;
  content: string;
  messageType: MessageType;
  mediaUrl?: string;
  isRead: boolean;
  readTime?: number;
  createTime: number;
}

/**
 * 会话信息接口
 */
export interface Conversation {
  id: string;
  otherUser: User;
  lastMessage: string;
  lastMessageTime: number;
  unreadCount: number;
  createTime: number;
}

/**
 * 通知类型
 */
export type NotificationType = 'like' | 'comment' | 'follow' | 'reply' | 'system';

/**
 * 系统通知接口
 */
export interface Notification {
  id: string;
  type: NotificationType;
  title?: string;
  content: string;
  relatedUser?: User;
  relatedVideoId?: string;
  relatedCommentId?: string;
  isRead: boolean;
  readTime?: number;
  createTime: number;
}

