/**
 * comments.js
 * 评论相关路由
 */

const express = require('express');
const router = express.Router();
const CommentModel = require('../models/Comment');
const { authenticate, optionalAuth } = require('../middleware/auth');

/**
 * 获取视频的评论列表
 */
router.get('/video/:videoId', optionalAuth, async (req, res) => {
  try {
    const { videoId } = req.params;
    const { page = 1, pageSize = 20 } = req.query;
    const userId = req.user ? req.user.id : null;
    
    console.log('[Comments] ========== Get list request ==========');
    console.log('[Comments] videoId:', videoId);
    console.log('[Comments] page:', page);
    console.log('[Comments] pageSize:', pageSize);
    console.log('[Comments] userId:', userId);
    
    const comments = await CommentModel.getByVideoId(videoId, {
      page: parseInt(page),
      pageSize: parseInt(pageSize),
      userId
    });
    
    console.log('[Comments] Get list result count:', comments.length);
    console.log('[Comments] First comment sample:', comments.length > 0 ? JSON.stringify(comments[0], null, 2) : 'No comments');
    
    // 格式化数据
    const formattedComments = comments.map(comment => {
      try {
        return {
          id: comment.id ? comment.id.toString() : '',
          videoId: comment.video_id ? comment.video_id.toString() : '',
          content: comment.content || '',
          author: {
            id: comment.user_id ? comment.user_id.toString() : '',
            nickname: comment.nickname || '用户',
            avatar: comment.avatar || '',
            douyinId: comment.douyin_id || ''
          },
          likeCount: parseInt(comment.like_count) || 0,
          isLiked: comment.is_liked || false,
          replyCount: parseInt(comment.reply_count) || 0,
          replies: (comment.replies || []).map(reply => ({
            id: reply.id ? reply.id.toString() : '',
            videoId: reply.video_id ? reply.video_id.toString() : '',
            content: reply.content || '',
            parentId: reply.parent_id ? reply.parent_id.toString() : null,
            author: {
              id: reply.user_id ? reply.user_id.toString() : '',
              nickname: reply.nickname || '用户',
              avatar: reply.avatar || '',
              douyinId: reply.douyin_id || ''
            },
            likeCount: parseInt(reply.like_count) || 0,
            isLiked: reply.is_liked || false,
            createTime: reply.create_time ? new Date(reply.create_time).getTime() : Date.now()
          })),
          createTime: comment.create_time ? new Date(comment.create_time).getTime() : Date.now()
        };
      } catch (mapError) {
        console.error('[Comments] Error mapping comment:', mapError);
        console.error('[Comments] Comment data:', JSON.stringify(comment, null, 2));
        return null;
      }
    }).filter(comment => comment !== null);
    
    console.log('[Comments] Formatted comments count:', formattedComments.length);
    console.log('[Comments] ======================================');
    
    res.json({
      code: 200,
      message: '获取成功',
      data: formattedComments
    });
  } catch (error) {
    console.error('[Comments] ========== Get list error ==========');
    console.error('[Comments] Error type:', typeof error);
    console.error('[Comments] Error message:', error.message);
    console.error('[Comments] Error stack:', error.stack);
    if (error.code) {
      console.error('[Comments] Error code:', error.code);
    }
    if (error.detail) {
      console.error('[Comments] Error detail:', error.detail);
    }
    if (error.hint) {
      console.error('[Comments] Error hint:', error.hint);
    }
    console.error('[Comments] ======================================');
    res.status(500).json({
      code: 500,
      message: `获取评论列表失败: ${error.message}`,
      data: null
    });
  }
});

/**
 * 创建评论
 */
router.post('/', authenticate, async (req, res) => {
  try {
    const { videoId, content, parentId } = req.body;
    
    if (!videoId || !content) {
      return res.status(400).json({
        code: 400,
        message: '视频ID和评论内容不能为空',
        data: null
      });
    }
    
    const comment = await CommentModel.create({
      videoId,
      userId: req.user.id,
      content,
      parentId
    });
    
    res.json({
      code: 200,
      message: '评论成功',
      data: {
        id: comment.id.toString(),
        videoId: comment.video_id.toString(),
        content: comment.content,
        parentId: comment.parent_id ? comment.parent_id.toString() : null,
        likeCount: parseInt(comment.like_count),
        createTime: new Date(comment.create_time).getTime()
      }
    });
  } catch (error) {
    console.error('[Comments] Create error:', error);
    res.status(500).json({
      code: 500,
      message: '评论失败',
      data: null
    });
  }
});

/**
 * 点赞/取消点赞评论
 */
router.post('/:id/like', authenticate, async (req, res) => {
  try {
    const { id } = req.params;
    const result = await CommentModel.likeComment(id, req.user.id);
    
    res.json({
      code: 200,
      message: result.liked ? '点赞成功' : '取消点赞成功',
      data: result
    });
  } catch (error) {
    console.error('[Comments] Like error:', error);
    res.status(500).json({
      code: 500,
      message: '操作失败',
      data: null
    });
  }
});

/**
 * 删除评论
 */
router.delete('/:id', authenticate, async (req, res) => {
  try {
    const { id } = req.params;
    const deleted = await CommentModel.delete(id, req.user.id);
    
    if (!deleted) {
      return res.status(403).json({
        code: 403,
        message: '无权删除此评论',
        data: null
      });
    }
    
    res.json({
      code: 200,
      message: '删除成功',
      data: null
    });
  } catch (error) {
    console.error('[Comments] Delete error:', error);
    res.status(500).json({
      code: 500,
      message: '删除失败',
      data: null
    });
  }
});

module.exports = router;

