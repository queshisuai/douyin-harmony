/**
 * User.ts
 * 
 * 用户数据模型
 * 定义用户相关的数据结构
 */

/**
 * 用户信息接口
 */
export interface User {
  id: string;
  nickname: string;
  avatar: string;
  signature: string;
  douyinId?: string;
  gender?: 'male' | 'female' | 'unknown';
  birthday?: number;
  location?: string;
  followerCount?: number;
  followingCount?: number;
  likeCount?: number;
  videoCount?: number;
  createTime?: number;
  isFollowing?: boolean;  // 是否已关注该用户（用于视频作者信息）
  // 互关相关（后端可选返回）
  mutualFollow?: number;
  mutualFollowCount?: number;
}

