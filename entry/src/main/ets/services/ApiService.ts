/**
 * ApiService.ts
 * 
 * API 服务层 - 封装所有后端接口调用
 */

import { get, post, put, del } from '../common/utils/request';
import { User } from '../model/User';
import { Video } from '../model/Video';
import { Comment } from '../model/Comment';
import { Message, Conversation, Notification, MessageType, NotificationType } from '../model/Message';

/**
 * API 响应接口
 */
interface ApiResponse<T> {
  code: number;
  message: string;
  data: T;
}

/**
 * 认证服务
 */
export class AuthService {
  /**
   * 用户注册
   */
  static async register(data: {
    nickname: string;
    password: string;
    avatar?: string;
    signature?: string;
  }): Promise<ApiResponse<{ user: User; token: string }>> {
    return await post('/api/auth/register', data);
  }

  /**
   * 用户登录
   */
  static async login(nickname: string, password: string): Promise<ApiResponse<{ user: User; token: string }>> {
    return await post('/api/auth/login', { nickname, password });
  }

  /**
   * 获取当前用户信息
   */
  static async getCurrentUser(): Promise<ApiResponse<User>> {
    return await get('/api/auth/me');
  }
}

/**
 * 视频服务
 */
export class VideoService {
  /**
   * 获取视频列表
   */
  static async getVideoList(params?: {
    page?: number;
    pageSize?: number;
    authorId?: string;
  }): Promise<ApiResponse<Video[]>> {
    return await get('/api/videos/list', params);
  }

  /**
   * 获取关注用户的视频列表
   */
  static async getFollowingVideos(params?: {
    page?: number;
    pageSize?: number;
  }): Promise<ApiResponse<Video[]>> {
    return await get('/api/videos/following', params);
  }

  /**
   * 获取视频详情
   */
  static async getVideoDetail(id: string): Promise<ApiResponse<Video>> {
    return await get(`/api/videos/${id}`);
  }

  /**
   * 上传视频文件
   */
  static async uploadVideo(filePath: string): Promise<ApiResponse<{
    videoUrl: string;
    coverUrl?: string;
    filename: string;
    originalName: string;
    size: number;
    mimetype: string;
  }>> {
    const { uploadFile } = await import('../common/utils/request');
    return await uploadFile('/api/videos/upload', filePath, 'video');
  }

  /**
   * 上传封面图片
   */
  static async uploadCover(filePath: string): Promise<ApiResponse<{
    coverUrl: string;
    filename: string;
    originalName: string;
    size: number;
    mimetype: string;
  }>> {
    const { uploadFile } = await import('../common/utils/request');
    return await uploadFile('/api/videos/uploadCover', filePath, 'cover');
  }

  /**
   * 发布视频
   */
  static async createVideo(data: {
    title: string;
    coverUrl?: string;
    videoUrl: string;
    duration?: number;
    tags?: string[];
    description?: string;
  }): Promise<ApiResponse<Video>> {
    return await post('/api/videos', data);
  }

  /**
   * 点赞/取消点赞视频
   */
  static async likeVideo(id: string): Promise<ApiResponse<{ liked: boolean; likeCount?: number }>> {
    return await post(`/api/videos/${id}/like`);
  }

  /**
   * 获取用户点赞的视频列表
   */
  static async getLikedVideos(params?: {
    page?: number;
    pageSize?: number;
  }): Promise<ApiResponse<Video[]>> {
    return await get('/api/videos/liked', params);
  }

  /**
   * 删除视频
   */
  static async deleteVideo(id: string): Promise<ApiResponse<null>> {
    return await del(`/api/videos/${id}`);
  }
}

/**
 * 评论服务
 */
export class CommentService {
  /**
   * 获取视频评论列表
   */
  static async getComments(videoId: string, params?: {
    page?: number;
    pageSize?: number;
  }): Promise<ApiResponse<Comment[]>> {
    return await get(`/api/comments/video/${videoId}`, params);
  }

  /**
   * 创建评论
   */
  static async createComment(data: {
    videoId: string;
    content: string;
    parentId?: string;
  }): Promise<ApiResponse<Comment>> {
    return await post('/api/comments', data);
  }

  /**
   * 点赞/取消点赞评论
   */
  static async likeComment(id: string): Promise<ApiResponse<{ liked: boolean; likeCount?: number }>> {
    return await post(`/api/comments/${id}/like`);
  }

  /**
   * 删除评论
   */
  static async deleteComment(id: string): Promise<ApiResponse<null>> {
    return await del(`/api/comments/${id}`);
  }
}

/**
 * 用户服务
 */
export class UserService {
  /**
   * 获取用户信息
   */
  static async getUserInfo(id: string): Promise<ApiResponse<User>> {
    return await get(`/api/users/${id}`);
  }

  /**
   * 更新用户信息
   */
  static async updateUserInfo(id: string, data: {
    nickname?: string;
    avatar?: string;
    signature?: string;
    gender?: string;
    location?: string;
  }): Promise<ApiResponse<User>> {
    return await put(`/api/users/${id}`, data);
  }

  /**
   * 上传头像
   * 尝试多个接口路径，兼容不同的后端实现
   */
  static async uploadAvatar(filePath: string): Promise<ApiResponse<{
    avatarUrl: string;
    filename: string;
    originalName: string;
    size: number;
    mimetype: string;
  }>> {
    const { uploadFile } = await import('../common/utils/request');
    
    // 尝试的接口路径列表（按优先级排序）
    const uploadEndpoints = [
      { url: '/api/users/uploadAvatar', fieldName: 'avatar', type: 'avatar' },
      { url: '/api/upload/avatar', fieldName: 'avatar', type: 'avatar' },
      { url: '/api/upload', fieldName: 'file', type: 'generic' },
      { url: '/api/videos/uploadCover', fieldName: 'cover', type: 'cover' }
    ];
    
    let lastError: Error | null = null;
    
    // 依次尝试每个接口
    for (const endpoint of uploadEndpoints) {
      try {
        console.info(`[UserService] 尝试上传头像到: ${endpoint.url}`);
        const response = await uploadFile(endpoint.url, filePath, endpoint.fieldName);
        
        if (response.code === 200 && response.data) {
          // 根据不同的返回格式处理
          let avatarUrl: string;
          
          if (endpoint.type === 'cover' && 'coverUrl' in response.data) {
            // 封面上传接口返回 coverUrl，需要映射为 avatarUrl
            avatarUrl = (response.data as any).coverUrl;
          } else if ('avatarUrl' in response.data) {
            // 头像上传接口返回 avatarUrl
            avatarUrl = (response.data as any).avatarUrl;
          } else if ('url' in response.data) {
            // 通用上传接口可能返回 url
            avatarUrl = (response.data as any).url;
          } else if ('fileUrl' in response.data) {
            // 通用上传接口可能返回 fileUrl
            avatarUrl = (response.data as any).fileUrl;
          } else {
            // 如果都不匹配，尝试使用第一个字符串属性
            const data = response.data as any;
            avatarUrl = data.url || data.avatarUrl || data.coverUrl || data.fileUrl || '';
          }
          
          if (avatarUrl) {
            console.info(`[UserService] ✅ 头像上传成功: ${avatarUrl}`);
            return {
              code: response.code,
              message: response.message,
              data: {
                avatarUrl: avatarUrl,
                filename: (response.data as any).filename || '',
                originalName: (response.data as any).originalName || '',
                size: (response.data as any).size || 0,
                mimetype: (response.data as any).mimetype || 'image/jpeg'
              }
            };
          }
        }
        
        // 如果响应码不是 200，继续尝试下一个接口
        if (response.code !== 200) {
          console.warn(`[UserService] 接口 ${endpoint.url} 返回错误: ${response.code} - ${response.message}`);
          lastError = new Error(`上传失败 (${response.code}): ${response.message}`);
          continue;
        }
      } catch (error) {
        const err = error as Error;
        console.warn(`[UserService] 接口 ${endpoint.url} 请求失败:`, err.message);
        lastError = err;
        // 继续尝试下一个接口
        continue;
      }
    }
    
    // 所有接口都失败
    const errorMessage = lastError ? lastError.message : '所有上传接口都失败';
    console.error(`[UserService] ❌ 头像上传失败: ${errorMessage}`);
    throw new Error(`头像上传失败: ${errorMessage}`);
  }

  /**
   * 关注用户
   */
  static async followUser(userId: string): Promise<ApiResponse<{ following: boolean }>> {
    return await post(`/api/users/${userId}/follow`);
  }

  /**
   * 取消关注用户
   */
  static async unfollowUser(userId: string): Promise<ApiResponse<{ following: boolean }>> {
    return await del(`/api/users/${userId}/follow`);
  }

  /**
   * 根据抖音号关注用户
   */
  static async followUserByDouyinId(douyinId: string): Promise<ApiResponse<{ following: boolean }>> {
    return await post('/api/users/follow/byDouyinId', { douyinId });
  }

  /**
   * 获取好友列表（互相关注的用户）
   */
  static async getFriends(params?: {
    page?: number;
    pageSize?: number;
  }): Promise<ApiResponse<User[]>> {
    return await get('/api/users/friends', params);
  }

  /**
   * 获取用户作品列表
   * 尝试多种接口路径，兼容不同的后端实现
   */
  static async getUserVideos(userId: string, params?: {
    page?: number;
    pageSize?: number;
  }): Promise<ApiResponse<Video[]>> {
    // 优先尝试使用用户视频接口（更直接）
    try {
      const response = await get(`/api/users/${userId}/videos`, params);
      if (response.code === 200) {
        return response;
      }
    } catch (error) {
      console.warn(`[UserService] /api/users/${userId}/videos 接口失败，尝试其他接口:`, error);
    }
    
    // 如果失败，尝试使用 authorId 参数过滤
    try {
      const response = await get('/api/videos/list', {
        ...params,
        authorId: userId
      });
      // 如果返回成功，直接返回
      if (response.code === 200) {
        return response;
      }
    } catch (error) {
      console.warn(`[UserService] /api/videos/list 接口失败:`, error);
    }
    
    // 如果都失败，返回错误响应
    return {
      code: 404,
      message: '接口不存在，请检查后端服务',
      data: []
    };
  }
}

/**
 * 消息服务
 */
export class MessageService {
  /**
   * 获取会话列表
   */
  static async getConversations(params?: {
    page?: number;
    pageSize?: number;
  }): Promise<ApiResponse<Conversation[]>> {
    return await get('/api/messages/conversations', params);
  }

  /**
   * 创建或获取会话
   */
  static async getOrCreateConversation(otherUserId: string): Promise<ApiResponse<Conversation>> {
    return await post('/api/messages/conversations', { otherUserId });
  }

  /**
   * 获取会话的消息列表
   */
  static async getMessages(conversationId: string, params?: {
    page?: number;
    pageSize?: number;
  }): Promise<ApiResponse<Message[]>> {
    return await get(`/api/messages/conversations/${conversationId}/messages`, params);
  }

  /**
   * 发送消息
   */
  static async sendMessage(conversationId: string, data: {
    content: string;
    messageType?: MessageType;
    mediaUrl?: string;
  }): Promise<ApiResponse<Message>> {
    return await post(`/api/messages/conversations/${conversationId}/messages`, data);
  }

  /**
   * 标记会话消息为已读
   */
  static async markConversationAsRead(conversationId: string): Promise<ApiResponse<null>> {
    return await put(`/api/messages/conversations/${conversationId}/read`);
  }

  /**
   * 获取系统通知列表
   */
  static async getNotifications(params?: {
    page?: number;
    pageSize?: number;
    type?: NotificationType;
  }): Promise<ApiResponse<Notification[]>> {
    return await get('/api/messages/notifications', params);
  }

  /**
   * 标记通知为已读
   */
  static async markNotificationAsRead(notificationId: string): Promise<ApiResponse<null>> {
    return await put(`/api/messages/notifications/${notificationId}/read`);
  }

  /**
   * 标记所有通知为已读
   */
  static async markAllNotificationsAsRead(): Promise<ApiResponse<{ count: number }>> {
    return await put('/api/messages/notifications/read-all');
  }

  /**
   * 获取未读消息数
   */
  static async getUnreadCount(): Promise<ApiResponse<{
    messageCount: number;
    notificationCount: number;
    total: number;
  }>> {
    return await get('/api/messages/unread-count');
  }
}

