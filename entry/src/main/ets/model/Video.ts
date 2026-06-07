/**
 * Video.ts
 * 
 * 视频数据模型
 * 定义视频相关的数据结构
 */

import { User } from './User';

/**
 * 视频信息接口
 */
export interface Video {
  id: string;
  title: string;
  coverUrl: string;
  videoUrl: string;
  author: User;
  likeCount: number;
  commentCount: number;
  shareCount: number;
  isLiked: boolean;
  createTime: number;
  duration?: number;
  tags?: string[];
}

