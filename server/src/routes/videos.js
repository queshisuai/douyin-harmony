/**
 * videos.js
 * 视频相关路由
 */

const express = require('express');
const router = express.Router();
const VideoModel = require('../models/Video');
const { authenticate, optionalAuth } = require('../middleware/auth');
const upload = require('../middleware/upload');
const path = require('path');
const { spawn } = require('child_process');
const uploadCover = require('../middleware/uploadCover');

/**
 * 获取视频列表（推荐）
 */
router.get('/list', optionalAuth, async (req, res) => {
  try {
    const { page = 1, pageSize = 20, authorId } = req.query;
    const userId = req.user ? req.user.id : null;
    
    console.log('[Videos] Get list request:', { page, pageSize, userId, authorId });
    
    const videos = await VideoModel.getList({
      page: parseInt(page),
      pageSize: parseInt(pageSize),
      userId,
      authorId: authorId ? parseInt(authorId) : null
    });
    
    console.log('[Videos] Get list result:', { count: videos.length });
    
    // 格式化数据
    const formattedVideos = videos.map(video => {
      // 安全解析 tags
      let parsedTags = [];
      if (video.tags) {
        try {
          if (typeof video.tags === 'string') {
            parsedTags = JSON.parse(video.tags);
          } else {
            parsedTags = video.tags;
          }
        } catch (e) {
          console.warn('[Videos] tags 解析失败，使用空数组:', e);
          parsedTags = [];
        }
      }
      
      return {
        id: video.id.toString(),
        title: video.title,
        coverUrl: video.cover_url || '', // 确保 coverUrl 不为 null，与头像处理逻辑一致
        videoUrl: video.video_url,
        author: {
          id: video.author_id.toString(),
          nickname: video.author_nickname,
          avatar: video.author_avatar || '', // 确保 avatar 不为 null，与封面处理逻辑一致
          douyinId: video.author_douyin_id,
          isFollowing: video.is_following || false
        },
        likeCount: parseInt(video.like_count),
        commentCount: parseInt(video.comment_count),
        shareCount: parseInt(video.share_count),
        isLiked: video.is_liked || false,
        duration: parseInt(video.duration),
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
    console.error('[Videos] Get list error:', error);
    console.error('[Videos] Error stack:', error.stack);
    res.status(500).json({
      code: 500,
      message: '获取视频列表失败',
      data: null,
      error: process.env.NODE_ENV === 'development' ? error.message : undefined
    });
  }
});

/**
 * 获取用户点赞的视频列表
 */
router.get('/liked', authenticate, async (req, res) => {
  try {
    const { page = 1, pageSize = 20 } = req.query;
    const userId = req.user.id;
    
    const videos = await VideoModel.getLikedVideos(userId, {
      page: parseInt(page),
      pageSize: parseInt(pageSize)
    });
    
    console.log('[Videos] Get liked videos result:', { count: videos.length });
    
    // 格式化数据
    const formattedVideos = videos.map(video => {
      let parsedTags = [];
      if (video.tags) {
        try {
          if (typeof video.tags === 'string') {
            parsedTags = JSON.parse(video.tags);
          } else {
            parsedTags = video.tags;
          }
        } catch (e) {
          console.warn('[Videos] tags 解析失败，使用空数组:', e);
          parsedTags = [];
        }
      }
      
      return {
        id: video.id.toString(),
        title: video.title,
        coverUrl: video.cover_url || '', // 确保 coverUrl 不为 null，与头像处理逻辑一致
        videoUrl: video.video_url,
        author: {
          id: video.author_id.toString(),
          nickname: video.author_nickname,
          avatar: video.author_avatar || '', // 确保 avatar 不为 null，与封面处理逻辑一致
          douyinId: video.author_douyin_id,
          isFollowing: video.is_following || false
        },
        likeCount: parseInt(video.like_count),
        commentCount: parseInt(video.comment_count),
        shareCount: parseInt(video.share_count),
        isLiked: video.is_liked || false,
        duration: parseInt(video.duration),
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
    console.error('[Videos] Get liked videos error:', error);
    console.error('[Videos] Error stack:', error.stack);
    res.status(500).json({
      code: 500,
      message: '获取点赞视频列表失败: ' + (error.message || '未知错误'),
      data: null
    });
  }
});

/**
 * 获取关注用户的视频列表
 */
router.get('/following', authenticate, async (req, res) => {
  try {
    const { page = 1, pageSize = 20 } = req.query;
    const userId = req.user.id;

    const videos = await VideoModel.getFollowingVideos(userId, {
      page: parseInt(page),
      pageSize: parseInt(pageSize)
    });

    console.log('[Videos] Get following videos result:', { count: videos.length, userId });

    const formattedVideos = videos.map(video => {
      let parsedTags = [];
      if (video.tags) {
        try {
          if (typeof video.tags === 'string') {
            parsedTags = JSON.parse(video.tags);
          } else {
            parsedTags = video.tags;
          }
        } catch (e) {
          console.warn('[Videos] tags 解析失败，使用空数组:', e);
          parsedTags = [];
        }
      }

      return {
        id: video.id.toString(),
        title: video.title,
        coverUrl: video.cover_url || '',
        videoUrl: video.video_url,
        author: {
          id: video.author_id.toString(),
          nickname: video.author_nickname,
          avatar: video.author_avatar || '',
          douyinId: video.author_douyin_id,
          isFollowing: true
        },
        likeCount: parseInt(video.like_count),
        commentCount: parseInt(video.comment_count),
        shareCount: parseInt(video.share_count),
        isLiked: video.is_liked || false,
        duration: parseInt(video.duration),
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
    console.error('[Videos] Get following videos error:', error);
    console.error('[Videos] Error stack:', error.stack);
    res.status(500).json({
      code: 500,
      message: '获取关注视频列表失败: ' + (error.message || '未知错误'),
      data: null
    });
  }
});

/**
 * 获取视频详情
 */
router.get('/:id', optionalAuth, async (req, res) => {
  try {
    const { id } = req.params;
    const userId = req.user ? req.user.id : null;
    
    console.log('[Videos] 获取视频详情请求:', { id, userId });
    
    const video = await VideoModel.findById(id, userId);
    
    if (!video) {
      console.warn('[Videos] 视频不存在:', { id });
      return res.status(404).json({
        code: 404,
        message: '视频不存在',
        data: null
      });
    }
    
    // 安全解析 tags
    let parsedTags = [];
    if (video.tags) {
      try {
        if (typeof video.tags === 'string') {
          parsedTags = JSON.parse(video.tags);
        } else {
          parsedTags = video.tags;
        }
      } catch (e) {
        console.warn('[Videos] tags 解析失败，使用空数组:', e);
        parsedTags = [];
      }
    }
    
    console.log('[Videos] ✅ 视频详情获取成功:', { id: video.id, title: video.title });
    
    res.json({
      code: 200,
      message: '获取成功',
      data: {
        id: video.id.toString(),
        title: video.title,
        coverUrl: video.cover_url || '', // 确保 coverUrl 不为 null，与头像处理逻辑一致
        videoUrl: video.video_url,
        author: {
          id: video.author_id.toString(),
          nickname: video.author_nickname,
          avatar: video.author_avatar || '', // 确保 avatar 不为 null，与封面处理逻辑一致
          douyinId: video.author_douyin_id
        },
        likeCount: parseInt(video.like_count) || 0,
        commentCount: parseInt(video.comment_count) || 0,
        shareCount: parseInt(video.share_count) || 0,
        isLiked: video.is_liked || false,
        duration: parseInt(video.duration) || 0,
        tags: parsedTags,
        createTime: new Date(video.create_time).getTime()
      }
    });
  } catch (error) {
    console.error('[Videos] Get detail error:', error);
    console.error('[Videos] Error stack:', error.stack);
    res.status(500).json({
      code: 500,
      message: `获取视频详情失败: ${error.message || '未知错误'}`,
      data: null
    });
  }
});

/**
 * 上传视频文件
 */
router.post('/upload', authenticate, upload.single('video'), async (req, res) => {
  try {
    console.log('[Videos] 上传请求接收');
    console.log('[Videos] req.file:', req.file ? {
      filename: req.file.filename,
      originalname: req.file.originalname,
      mimetype: req.file.mimetype,
      size: req.file.size,
      path: req.file.path
    } : 'null');
    console.log('[Videos] req.body:', req.body);
    
    if (!req.file) {
      console.error('[Videos] 没有接收到文件');
      return res.status(400).json({
        code: 400,
        message: '请选择视频文件',
        data: null
      });
    }

    // 验证文件是否真的保存成功
    const fs = require('fs');
    const path = require('path');
    const filePath = path.join(__dirname, '../../uploads/videos', req.file.filename);
    const coverDir = path.join(__dirname, '../../uploads/covers');
    
    if (!fs.existsSync(filePath)) {
      console.error('[Videos] 文件保存失败，路径不存在:', filePath);
      return res.status(500).json({
        code: 500,
        message: '文件保存失败',
        data: null
      });
    }
    
    const stat = fs.statSync(filePath);
    console.log('[Videos] 文件保存成功，大小:', stat.size, 'bytes');

    // 确保封面目录存在
    if (!fs.existsSync(coverDir)) {
      fs.mkdirSync(coverDir, { recursive: true });
    }

    // 构建视频URL（实际项目中应该使用CDN或对象存储）
    const videoUrl = `/uploads/videos/${req.file.filename}`;
    const fileSize = req.file.size;

    // 生成封面缩略图（使用 ffmpeg）
    // 注意：只有成功生成封面文件时才返回coverUrl，否则返回空字符串
    const coverFilename = `${path.parse(req.file.filename).name}.jpg`;
    const coverPath = path.join(coverDir, coverFilename);
    let coverUrl = ''; // 默认为空，只有成功生成封面才设置

    const generateThumbnail = () => new Promise((resolve, reject) => {
      const ff = spawn('ffmpeg', [
        '-y',
        '-ss', '00:00:01',
        '-i', filePath,
        '-vframes', '1',
        '-vf', 'scale=480:-1',
        coverPath
      ]);
      ff.on('exit', (code) => {
        if (code === 0) {
          resolve(true);
        } else {
          reject(new Error(`ffmpeg exit code ${code}`));
        }
      });
      ff.on('error', reject);
    });

    try {
      await generateThumbnail();
      // 验证封面文件是否真的生成成功
      if (fs.existsSync(coverPath)) {
        coverUrl = `/uploads/covers/${coverFilename}`;
        console.log('[Videos] ✅ 封面生成成功:', coverPath);
      } else {
        console.warn('[Videos] ⚠️ 封面生成失败，文件不存在:', coverPath);
      }
    } catch (e) {
      console.warn('[Videos] ⚠️ 封面生成失败，继续返回无封面:', e.message);
      // coverUrl 保持为空字符串
    }

    console.log('[Videos] 返回视频URL:', videoUrl);
    console.log('[Videos] 返回封面URL:', coverUrl || '(无封面)');

    res.json({
      code: 200,
      message: '上传成功',
      data: {
        videoUrl: videoUrl,
        coverUrl: coverUrl, // 只有成功生成封面时才返回，否则为空字符串
        filename: req.file.filename,
        originalName: req.file.originalname,
        size: fileSize,
        mimetype: req.file.mimetype
      }
    });
  } catch (error) {
    console.error('[Videos] Upload error:', error);
    console.error('[Videos] Error stack:', error.stack);
    res.status(500).json({
      code: 500,
      message: error.message || '上传失败',
      data: null
    });
  }
});

/**
 * 上传封面图片
 */
router.post('/uploadCover', authenticate, uploadCover.single('cover'), async (req, res) => {
  try {
    console.log('[Videos] 上传封面请求接收');
    console.log('[Videos] cover req.file:', req.file ? {
      filename: req.file.filename,
      originalname: req.file.originalname,
      mimetype: req.file.mimetype,
      size: req.file.size,
      path: req.file.path
    } : 'null');

    if (!req.file) {
      console.error('[Videos] 没有接收到封面文件');
      return res.status(400).json({
        code: 400,
        message: '请选择封面图片',
        data: null
      });
    }

    const fs = require('fs');
    const path = require('path');
    const filePath = path.join(__dirname, '../../uploads/covers', req.file.filename);

    if (!fs.existsSync(filePath)) {
      console.error('[Videos] 封面保存失败，路径不存在:', filePath);
      return res.status(500).json({
        code: 500,
        message: '封面保存失败',
        data: null
      });
    }

    const stat = fs.statSync(filePath);
    console.log('[Videos] 封面保存成功，大小:', stat.size, 'bytes');

    const coverUrl = `/uploads/covers/${req.file.filename}`;

    res.json({
      code: 200,
      message: '上传成功',
      data: {
        coverUrl,
        filename: req.file.filename,
        originalName: req.file.originalname,
        size: req.file.size,
        mimetype: req.file.mimetype
      }
    });
  } catch (error) {
    console.error('[Videos] Upload cover error:', error);
    console.error('[Videos] Error stack:', error.stack);
    res.status(500).json({
      code: 500,
      message: error.message || '上传封面失败',
      data: null
    });
  }
});

/**
 * 创建视频（保存到数据库）
 */
router.post('/', authenticate, async (req, res) => {
  try {
    console.log('[Videos] 创建视频请求');
    console.log('[Videos] req.body:', req.body);
    console.log('[Videos] req.user:', req.user ? { id: req.user.id } : 'null');
    
    const { title, coverUrl, videoUrl, duration, tags, description } = req.body;
    
    if (!videoUrl) {
      console.error('[Videos] 视频URL为空');
      return res.status(400).json({
        code: 400,
        message: '视频地址不能为空',
        data: null
      });
    }
    
    console.log('[Videos] 准备创建视频记录到数据库');
    console.log('[Videos] 视频数据:', {
      title: title || '无标题',
      coverUrl: coverUrl || '',
      videoUrl: videoUrl,
      authorId: req.user.id,
      duration: duration || 0,
      tags: tags || [],
      description: description || ''
    });
    
    const video = await VideoModel.create({
      title: title || '无标题',
      coverUrl: coverUrl || '',
      videoUrl: videoUrl,
      authorId: req.user.id,
      duration: duration || 0,
      tags: tags || [],
      description: description || ''
    });
    
    console.log('[Videos] 视频创建成功，ID:', video.id);
    
    res.json({
      code: 200,
      message: '发布成功',
      data: {
        id: video.id.toString(),
        title: video.title,
        coverUrl: video.cover_url || '', // 确保 coverUrl 不为 null，与头像处理逻辑一致
        videoUrl: video.video_url,
        likeCount: parseInt(video.like_count),
        commentCount: parseInt(video.comment_count),
        shareCount: parseInt(video.share_count),
        createTime: new Date(video.create_time).getTime()
      }
    });
  } catch (error) {
    console.error('[Videos] Create error:', error);
    console.error('[Videos] Error stack:', error.stack);
    res.status(500).json({
      code: 500,
      message: '发布视频失败: ' + error.message,
      data: null
    });
  }
});

/**
 * 点赞/取消点赞视频
 */
router.post('/:id/like', authenticate, async (req, res) => {
  try {
    const { id } = req.params;
    const result = await VideoModel.likeVideo(id, req.user.id);
    
    // 获取最新的点赞数
    const { pool } = require('../config/database');
    const videoResult = await pool.query(
      'SELECT like_count FROM videos WHERE id = $1',
      [id]
    );
    const likeCount = videoResult.rows.length > 0 ? parseInt(videoResult.rows[0].like_count) : 0;
    
    res.json({
      code: 200,
      message: result.liked ? '点赞成功' : '取消点赞成功',
      data: {
        liked: result.liked,
        likeCount: likeCount
      }
    });
  } catch (error) {
    console.error('[Videos] Like error:', error);
    res.status(500).json({
      code: 500,
      message: '操作失败',
      data: null
    });
  }
});

/**
 * 获取用户点赞的视频列表
 */
router.get('/liked', authenticate, async (req, res) => {
  try {
    const { page = 1, pageSize = 20 } = req.query;
    const userId = req.user.id;
    
    const videos = await VideoModel.getLikedVideos(userId, {
      page: parseInt(page),
      pageSize: parseInt(pageSize)
    });
    
    console.log('[Videos] Get liked videos result:', { count: videos.length });
    
    // 格式化数据
    const formattedVideos = videos.map(video => {
      let parsedTags = [];
      if (video.tags) {
        try {
          if (typeof video.tags === 'string') {
            parsedTags = JSON.parse(video.tags);
          } else {
            parsedTags = video.tags;
          }
        } catch (e) {
          console.warn('[Videos] tags 解析失败，使用空数组:', e);
          parsedTags = [];
        }
      }
      
      return {
        id: video.id.toString(),
        title: video.title,
        coverUrl: video.cover_url || '', // 确保 coverUrl 不为 null，与头像处理逻辑一致
        videoUrl: video.video_url,
        author: {
          id: video.author_id.toString(),
          nickname: video.author_nickname,
          avatar: video.author_avatar || '', // 确保 avatar 不为 null，与封面处理逻辑一致
          douyinId: video.author_douyin_id,
          isFollowing: video.is_following || false
        },
        likeCount: parseInt(video.like_count),
        commentCount: parseInt(video.comment_count),
        shareCount: parseInt(video.share_count),
        isLiked: video.is_liked || false,
        duration: parseInt(video.duration),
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
    console.error('[Videos] Get liked videos error:', error);
    console.error('[Videos] Error stack:', error.stack);
    res.status(500).json({
      code: 500,
      message: '获取点赞视频列表失败: ' + (error.message || '未知错误'),
      data: null
    });
  }
});

/**
 * 删除视频
 */
router.delete('/:id', authenticate, async (req, res) => {
  try {
    const { id } = req.params;
    const userId = req.user.id;
    
    console.log('[Videos] 删除视频请求:', { id, userId, userIdType: typeof userId });
    
    // 确保类型正确
    const videoId = parseInt(id);
    const authorId = parseInt(userId);
    
    if (isNaN(videoId) || isNaN(authorId)) {
      console.error('[Videos] 无效的ID参数:', { id, userId, videoId, authorId });
      return res.status(400).json({
        code: 400,
        message: '无效的视频ID',
        data: null
      });
    }
    
    const deleted = await VideoModel.delete(videoId, authorId);
    
    if (!deleted) {
      console.warn('[Videos] ⚠️ 视频删除失败，可能是视频不存在或无权删除:', { videoId, authorId });
      return res.status(403).json({
        code: 403,
        message: '无权删除此视频',
        data: null
      });
    }
    
    console.log('[Videos] ✅ 视频删除成功:', { videoId, authorId });
    
    res.json({
      code: 200,
      message: '删除成功',
      data: null
    });
  } catch (error) {
    console.error('[Videos] Delete error:', error);
    console.error('[Videos] Error stack:', error.stack);
    res.status(500).json({
      code: 500,
      message: `删除失败: ${error.message || '未知错误'}`,
      data: null
    });
  }
});

module.exports = router;

