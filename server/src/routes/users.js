/**
 * users.js
 * 用户相关路由
 */

const express = require('express');
const router = express.Router();
const UserModel = require('../models/User');
const VideoModel = require('../models/Video');
const { authenticate, optionalAuth } = require('../middleware/auth');
const uploadAvatar = require('../middleware/uploadAvatar');
const path = require('path');
const fs = require('fs');

/**
 * 获取互相关注的用户列表（好友列表）
 * 必须在 /:id 路由之前定义，否则 /friends 会被当作 id 参数
 */
router.get('/friends', authenticate, async (req, res) => {
  try {
    const userId = req.user.id;
    const { page = 1, pageSize = 50 } = req.query;
    
    console.log('[Users] Get friends - userId:', userId, 'page:', page, 'pageSize:', pageSize);
    
    const friends = await UserModel.getMutualFollows(userId, {
      page: parseInt(page),
      pageSize: parseInt(pageSize)
    });
    
    console.log('[Users] Get friends - Found', friends.length, 'friends');
    
    // 格式化数据
    const formattedFriends = friends.map(friend => ({
      id: friend.id ? friend.id.toString() : '',
      nickname: friend.nickname || '用户',
      avatar: friend.avatar || '',
      signature: friend.signature || '',
      douyinId: friend.douyin_id || '',
      followerCount: parseInt(friend.follower_count) || 0,
      followingCount: parseInt(friend.following_count) || 0,
      videoCount: parseInt(friend.video_count) || 0,
      createTime: friend.create_time ? new Date(friend.create_time).getTime() : Date.now()
    }));
    
    res.json({
      code: 200,
      message: '获取好友列表成功',
      data: formattedFriends
    });
  } catch (error) {
    console.error('[Users] Get friends error:', error);
    console.error('[Users] Get friends error stack:', error.stack);
    console.error('[Users] Get friends error message:', error.message);
    res.status(500).json({
      code: 500,
      message: `获取好友列表失败: ${error.message || '未知错误'}`,
      data: null
    });
  }
});

/**
 * 获取用户的作品列表
 * 必须在 /:id 路由之前定义，否则 /:id/videos 会被当作 id 参数
 */
router.get('/:id/videos', optionalAuth, async (req, res) => {
  try {
    const { id } = req.params;
    const { page = 1, pageSize = 20 } = req.query;
    const userId = req.user ? req.user.id : null;
    
    console.log('[Users] Get user videos request:', { id, page, pageSize, userId });
    
    const videos = await VideoModel.getList({
      page: parseInt(page),
      pageSize: parseInt(pageSize),
      userId,
      authorId: parseInt(id)
    });
    
    console.log('[Users] Get user videos result:', { count: videos.length });
    
    const formattedVideos = videos.map(video => {
      // 安全解析 tags：可能是 null / string / 对象
      let parsedTags = [];
      if (video.tags) {
        try {
          if (typeof video.tags === 'string') {
            parsedTags = JSON.parse(video.tags);
          } else {
            parsedTags = video.tags;
          }
        } catch (e) {
          console.warn('[Users] tags 解析失败，使用空数组:', e);
          parsedTags = [];
        }
      }
      
      return {
        id: video.id.toString(),
        title: video.title,
        coverUrl: video.cover_url || '', // 确保 coverUrl 不为 null，与头像处理逻辑一致
        videoUrl: video.video_url || '',
        author: {
          id: video.author_id.toString(),
          nickname: video.author_nickname || '用户',
          avatar: video.author_avatar || '', // 确保 avatar 不为 null，与封面处理逻辑一致
          douyinId: video.author_douyin_id || ''
        },
        likeCount: parseInt(video.like_count) || 0,
        commentCount: parseInt(video.comment_count) || 0,
        shareCount: parseInt(video.share_count) || 0,
        isLiked: video.is_liked || false,
        duration: parseInt(video.duration) || 0,
        tags: parsedTags,
        createTime: new Date(video.create_time).getTime()
      };
    });
    
    res.json({
      code: 200,
      message: '获取成功',
      data: formattedVideos
    });
  } catch (error) {
    console.error('[Users] Get videos error:', error);
    console.error('[Users] Get videos error stack:', error.stack);
    res.status(500).json({
      code: 500,
      message: `获取作品列表失败: ${error.message || '未知错误'}`,
      data: null
    });
  }
});

/**
 * 获取用户信息
 */
router.get('/:id', optionalAuth, async (req, res) => {
  try {
    const { id } = req.params;
    const user = await UserModel.findById(id);
    
    if (!user) {
      return res.status(404).json({
        code: 404,
        message: '用户不存在',
        data: null
      });
    }
    const mutualFollow = await UserModel.getMutualFollowCount(user.id);
    const likeSum = await UserModel.getLikeCountFromVideos(user.id);

    res.json({
      code: 200,
      message: '获取成功',
      data: {
        id: user.id.toString(),
        nickname: user.nickname,
        avatar: user.avatar,
        signature: user.signature,
        douyinId: user.douyin_id,
        followerCount: parseInt(user.follower_count) || 0,
        followingCount: parseInt(user.following_count) || 0,
        likeCount: likeSum,
        videoCount: parseInt(user.video_count) || 0,
        mutualFollow: mutualFollow,
        createTime: new Date(user.create_time).getTime()
      }
    });
  } catch (error) {
    console.error('[Users] Get user error:', error);
    res.status(500).json({
      code: 500,
      message: '获取用户信息失败',
      data: null
    });
  }
});

/**
 * 更新用户信息
 */
router.put('/:id', authenticate, async (req, res) => {
  try {
    const { id } = req.params;
    
    // 只能更新自己的信息
    if (parseInt(id) !== req.user.id) {
      return res.status(403).json({
        code: 403,
        message: '无权修改他人信息',
        data: null
      });
    }
    
    const user = await UserModel.update(id, req.body);
    const mutualFollow = await UserModel.getMutualFollowCount(user.id);
    const likeSum = await UserModel.getLikeCountFromVideos(user.id);
    
    res.json({
      code: 200,
      message: '更新成功',
      data: {
        id: user.id.toString(),
        nickname: user.nickname,
        avatar: user.avatar,
        signature: user.signature,
        douyinId: user.douyin_id,
        followerCount: parseInt(user.follower_count) || 0,
        followingCount: parseInt(user.following_count) || 0,
        likeCount: likeSum,
        videoCount: parseInt(user.video_count) || 0,
        mutualFollow: mutualFollow,
        createTime: new Date(user.create_time).getTime()
      }
    });
  } catch (error) {
    console.error('[Users] Update user error:', error);
    res.status(500).json({
      code: 500,
      message: '更新用户信息失败',
      data: null
    });
  }
});

/**
 * 上传头像
 * POST /api/users/uploadAvatar
 */
router.post('/uploadAvatar', authenticate, uploadAvatar.single('avatar'), async (req, res) => {
  try {
    if (!req.file) {
      return res.status(400).json({
        code: 400,
        message: '请选择要上传的头像文件',
        data: null
      });
    }

    // 构建头像URL（相对路径）
    const avatarUrl = `/uploads/avatars/${req.file.filename}`;
    
    console.log('[Users] 头像上传成功:', {
      filename: req.file.filename,
      originalName: req.file.originalname,
      size: req.file.size,
      mimetype: req.file.mimetype,
      avatarUrl: avatarUrl
    });

    res.json({
      code: 200,
      message: '上传成功',
      data: {
        avatarUrl: avatarUrl,
        filename: req.file.filename,
        originalName: req.file.originalname,
        size: req.file.size,
        mimetype: req.file.mimetype
      }
    });
  } catch (error) {
    console.error('[Users] Upload avatar error:', error);
    
    // 如果上传失败，删除已上传的文件
    if (req.file && req.file.path) {
      try {
        fs.unlinkSync(req.file.path);
      } catch (unlinkError) {
        console.error('[Users] Failed to delete uploaded file:', unlinkError);
      }
    }
    
    res.status(500).json({
      code: 500,
      message: error.message || '头像上传失败',
      data: null
    });
  }
});

/**
 * 关注用户
 * POST /api/users/:id/follow
 */
router.post('/:id/follow', authenticate, async (req, res) => {
  try {
    const { id } = req.params;
    const followerId = req.user.id;
    const followingId = parseInt(id);
    
    if (followerId === followingId) {
      return res.status(400).json({
        code: 400,
        message: '不能关注自己',
        data: null
      });
    }
    
    const { pool } = require('../config/database');
    
    // 检查是否已关注
    const checkResult = await pool.query(
      'SELECT id FROM user_follows WHERE follower_id = $1 AND following_id = $2',
      [followerId, followingId]
    );
    
    if (checkResult.rows.length > 0) {
      return res.json({
        code: 200,
        message: '已关注',
        data: { following: true }
      });
    }
    
    // 添加关注关系
    await pool.query(
      'INSERT INTO user_follows (follower_id, following_id) VALUES ($1, $2)',
      [followerId, followingId]
    );
    
    // 更新用户的关注数和被关注数
    await pool.query(
      'UPDATE users SET following_count = following_count + 1 WHERE id = $1',
      [followerId]
    );
    await pool.query(
      'UPDATE users SET follower_count = follower_count + 1 WHERE id = $1',
      [followingId]
    );
    
    console.log(`[Users] 用户 ${followerId} 关注了用户 ${followingId}`);
    
    res.json({
      code: 200,
      message: '关注成功',
      data: { following: true }
    });
  } catch (error) {
    console.error('[Users] Follow error:', error);
    res.status(500).json({
      code: 500,
      message: '关注失败',
      data: null
    });
  }
});

/**
 * 通过抖音号关注用户
 * POST /api/users/follow/byDouyinId
 * body: { douyinId: string }
 */
router.post('/follow/byDouyinId', authenticate, async (req, res) => {
  try {
    const { douyinId } = req.body;
    const followerId = req.user.id;
    if (!douyinId || String(douyinId).trim().length === 0) {
      return res.status(400).json({
        code: 400,
        message: '抖音号不能为空',
        data: null
      });
    }

    // 根据抖音号查找目标用户
    const targetUser = await UserModel.findByDouyinId(String(douyinId).trim());
    if (!targetUser) {
      return res.status(404).json({
        code: 404,
        message: '用户不存在',
        data: null
      });
    }

    const followingId = parseInt(targetUser.id);
    if (followerId === followingId) {
      return res.status(400).json({
        code: 400,
        message: '不能关注自己',
        data: null
      });
    }

    const { pool } = require('../config/database');

    // 检查是否已关注
    const checkResult = await pool.query(
      'SELECT id FROM user_follows WHERE follower_id = $1 AND following_id = $2',
      [followerId, followingId]
    );

    if (checkResult.rows.length > 0) {
      return res.json({
        code: 200,
        message: '已关注',
        data: { following: true }
      });
    }

    // 添加关注关系
    await pool.query(
      'INSERT INTO user_follows (follower_id, following_id) VALUES ($1, $2)',
      [followerId, followingId]
    );

    // 更新用户的关注数和被关注数
    await pool.query(
      'UPDATE users SET following_count = following_count + 1 WHERE id = $1',
      [followerId]
    );
    await pool.query(
      'UPDATE users SET follower_count = follower_count + 1 WHERE id = $1',
      [followingId]
    );

    console.log(`[Users] 用户 ${followerId} 通过抖音号 ${douyinId} 关注了用户 ${followingId}`);

    res.json({
      code: 200,
      message: '关注成功',
      data: { following: true }
    });
  } catch (error) {
    console.error('[Users] Follow by douyinId error:', error);
    res.status(500).json({
      code: 500,
      message: '关注失败',
      data: null
    });
  }
});

/**
 * 取消关注用户
 * DELETE /api/users/:id/follow
 */
router.delete('/:id/follow', authenticate, async (req, res) => {
  try {
    const { id } = req.params;
    const followerId = req.user.id;
    const followingId = parseInt(id);
    
    const { pool } = require('../config/database');
    
    // 删除关注关系
    const result = await pool.query(
      'DELETE FROM user_follows WHERE follower_id = $1 AND following_id = $2 RETURNING id',
      [followerId, followingId]
    );
    
    if (result.rows.length > 0) {
      // 更新用户的关注数和被关注数
      await pool.query(
        'UPDATE users SET following_count = GREATEST(following_count - 1, 0) WHERE id = $1',
        [followerId]
      );
      await pool.query(
        'UPDATE users SET follower_count = GREATEST(follower_count - 1, 0) WHERE id = $1',
        [followingId]
      );
      
      console.log(`[Users] 用户 ${followerId} 取消关注了用户 ${followingId}`);
    } else {
      console.log(`[Users] 取消关注幂等：用户 ${followerId} 原本未关注 ${followingId}`);
    }
    
    res.json({
      code: 200,
      message: '取消关注成功',
      data: { following: false }
    });
  } catch (error) {
    console.error('[Users] Unfollow error:', error);
    res.status(500).json({
      code: 500,
      message: '取消关注失败',
      data: null
    });
  }
});

/**
 * 获取互相关注的用户列表（好友列表）
 */
router.get('/friends', authenticate, async (req, res) => {
  try {
    const userId = req.user.id;
    const { page = 1, pageSize = 50 } = req.query;
    
    const friends = await UserModel.getMutualFollows(userId, {
      page: parseInt(page),
      pageSize: parseInt(pageSize)
    });
    
    // 格式化数据
    const formattedFriends = friends.map(friend => ({
      id: friend.id.toString(),
      nickname: friend.nickname || '用户',
      avatar: friend.avatar || '',
      signature: friend.signature || '',
      douyinId: friend.douyin_id || '',
      followerCount: parseInt(friend.follower_count) || 0,
      followingCount: parseInt(friend.following_count) || 0,
      videoCount: parseInt(friend.video_count) || 0,
      createTime: new Date(friend.create_time).getTime()
    }));
    
    res.json({
      code: 200,
      message: '获取好友列表成功',
      data: formattedFriends
    });
  } catch (error) {
    console.error('[Users] Get friends error:', error);
    console.error('[Users] Get friends error stack:', error.stack);
    console.error('[Users] Get friends error message:', error.message);
    res.status(500).json({
      code: 500,
      message: `获取好友列表失败: ${error.message || '未知错误'}`,
      data: null
    });
  }
});

/**
 * 获取互相关注的用户列表（好友列表）
 */
router.get('/friends', authenticate, async (req, res) => {
  try {
    const userId = req.user.id;
    const { page = 1, pageSize = 50 } = req.query;
    
    console.log('[Users] Get friends - userId:', userId, 'page:', page, 'pageSize:', pageSize);
    
    const friends = await UserModel.getMutualFollows(userId, {
      page: parseInt(page),
      pageSize: parseInt(pageSize)
    });
    
    console.log('[Users] Get friends - Found', friends.length, 'friends');
    
    // 格式化数据
    const formattedFriends = friends.map(friend => ({
      id: friend.id ? friend.id.toString() : '',
      nickname: friend.nickname || '用户',
      avatar: friend.avatar || '',
      signature: friend.signature || '',
      douyinId: friend.douyin_id || '',
      followerCount: parseInt(friend.follower_count) || 0,
      followingCount: parseInt(friend.following_count) || 0,
      videoCount: parseInt(friend.video_count) || 0,
      createTime: friend.create_time ? new Date(friend.create_time).getTime() : Date.now()
    }));
    
    res.json({
      code: 200,
      message: '获取好友列表成功',
      data: formattedFriends
    });
  } catch (error) {
    console.error('[Users] Get friends error:', error);
    console.error('[Users] Get friends error stack:', error.stack);
    console.error('[Users] Get friends error message:', error.message);
    res.status(500).json({
      code: 500,
      message: `获取好友列表失败: ${error.message || '未知错误'}`,
      data: null
    });
  }
});

module.exports = router;

