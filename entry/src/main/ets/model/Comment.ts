/**
 * Comment.ts
 * 
 * 评论数据模型
 * 定义评论相关的数据结构
 */

import { User } from './User';

/**
 * 评论信息接口
 */
export interface Comment {
  id: string;
  videoId: string;
  content: string;
  author: User;
  likeCount: number;
  isLiked: boolean;
  replyCount?: number;
  replies?: Comment[];
  createTime: number;
  parentId?: string; // 父评论ID，用于回复功能
}

