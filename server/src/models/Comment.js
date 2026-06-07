/**
 * Comment.js
 * 评论模型和数据访问层
 */

const { query } = require('../config/database');

class CommentModel {
  /**
   * 创建评论
   */
  static async create(commentData) {
    const { videoId, userId, content, parentId } = commentData;
    
    const sql = `
      INSERT INTO comments (video_id, user_id, content, parent_id, create_time)
      VALUES ($1, $2, $3, $4, NOW())
      RETURNING id, video_id, user_id, content, parent_id, like_count, create_time
    `;
    
    const result = await query(sql, [videoId, userId, content, parentId || null]);
    
    // 更新视频评论数
    await query('UPDATE videos SET comment_count = comment_count + 1 WHERE id = $1', [videoId]);
    
    return result.rows[0];
  }

  /**
   * 获取视频的评论列表
   */
  static async getByVideoId(videoId, options = {}) {
    try {
      const { page = 1, pageSize = 20, userId = null } = options;
      const offset = (page - 1) * pageSize;
      
      // 确保 videoId 是整数
      const videoIdInt = parseInt(videoId);
      if (isNaN(videoIdInt)) {
        throw new Error(`Invalid videoId: ${videoId}`);
      }
      
      // 确保 userId 是整数或 null
      const userIdInt = userId ? parseInt(userId) : null;
      
      // 先检查表是否存在，如果不存在返回空数组
      try {
        const checkTableSql = `
          SELECT EXISTS (
            SELECT FROM information_schema.tables 
            WHERE table_schema = 'public' 
            AND table_name = 'comments'
          );
        `;
        const tableExists = await query(checkTableSql);
        if (!tableExists.rows[0] || !tableExists.rows[0].exists) {
          console.warn('[CommentModel] comments table does not exist');
          return [];
        }
      } catch (checkError) {
        console.error('[CommentModel] Error checking table existence:', checkError);
        // 继续执行，让SQL错误自然抛出
      }
      
      // 简化SQL查询，先不包含点赞状态和回复数
      let sql = `
        SELECT 
          c.id, c.video_id, c.content, c.parent_id, c.like_count, c.create_time,
          u.id as user_id, u.nickname, u.avatar, u.douyin_id
        FROM comments c
        JOIN users u ON c.user_id = u.id
        WHERE c.video_id = $1 AND (c.parent_id IS NULL OR c.parent_id = 0)
        ORDER BY c.create_time DESC
        LIMIT $2 OFFSET $3
      `;
      
      console.log('[CommentModel] getByVideoId SQL:', sql);
      console.log('[CommentModel] getByVideoId params:', [videoIdInt, pageSize, offset]);
      
      let result;
      try {
        result = await query(sql, [videoIdInt, pageSize, offset]);
        console.log('[CommentModel] Query executed successfully, rows:', result.rows.length);
      } catch (queryError) {
        console.error('[CommentModel] SQL Query Error:', queryError);
        console.error('[CommentModel] SQL Query Error Details:', {
          message: queryError.message,
          code: queryError.code,
          detail: queryError.detail,
          hint: queryError.hint
        });
        throw queryError;
      }
      
      console.log('[CommentModel] getByVideoId result count:', result.rows.length);
      
      // 处理每条评论，添加点赞状态和回复数
      for (let comment of result.rows) {
        // 设置默认值
        comment.is_liked = false;
        comment.reply_count = 0;
        comment.replies = [];
        
        // 如果用户已登录，检查点赞状态
        if (userIdInt) {
          try {
            const likeCheckSql = 'SELECT 1 FROM comment_likes WHERE comment_id = $1 AND user_id = $2 LIMIT 1';
            const likeCheck = await query(likeCheckSql, [comment.id, userIdInt]);
            comment.is_liked = likeCheck.rows.length > 0;
          } catch (likeError) {
            console.warn('[CommentModel] Error checking like status:', likeError);
            // 忽略错误，使用默认值 false
          }
        }
        
        // 获取回复数
        try {
          const replyCountSql = 'SELECT COUNT(*) as count FROM comments WHERE parent_id = $1';
          const replyCountResult = await query(replyCountSql, [comment.id]);
          comment.reply_count = parseInt(replyCountResult.rows[0]?.count || 0);
        } catch (replyCountError) {
          console.warn('[CommentModel] Error getting reply count:', replyCountError);
          comment.reply_count = 0;
        }
        
        // 获取回复列表（最多5条）
        try {
          const repliesSql = `
            SELECT 
              c.id, c.video_id, c.content, c.parent_id, c.like_count, c.create_time,
              u.id as user_id, u.nickname, u.avatar, u.douyin_id
            FROM comments c
            JOIN users u ON c.user_id = u.id
            WHERE c.parent_id = $1
            ORDER BY c.create_time ASC
            LIMIT 5
          `;
          
          const repliesResult = await query(repliesSql, [comment.id]);
          
          // 处理回复的点赞状态
          for (let reply of repliesResult.rows) {
            reply.is_liked = false;
            if (userIdInt) {
              try {
                const replyLikeCheck = await query(
                  'SELECT 1 FROM comment_likes WHERE comment_id = $1 AND user_id = $2 LIMIT 1',
                  [reply.id, userIdInt]
                );
                reply.is_liked = replyLikeCheck.rows.length > 0;
              } catch (e) {
                // 忽略错误
              }
            }
          }
          
          comment.replies = repliesResult.rows;
        } catch (repliesError) {
          console.warn('[CommentModel] Error getting replies:', repliesError);
          comment.replies = [];
        }
      }
      
      return result.rows;
    } catch (error) {
      console.error('[CommentModel] getByVideoId error:', error);
      console.error('[CommentModel] getByVideoId error message:', error.message);
      console.error('[CommentModel] getByVideoId error stack:', error.stack);
      throw error;
    }
  }

  /**
   * 点赞评论
   */
  static async likeComment(commentId, userId) {
    const checkSql = 'SELECT id FROM comment_likes WHERE comment_id = $1 AND user_id = $2';
    const checkResult = await query(checkSql, [commentId, userId]);
    
    if (checkResult.rows.length > 0) {
      // 取消点赞
      await query('DELETE FROM comment_likes WHERE comment_id = $1 AND user_id = $2', [commentId, userId]);
      await query('UPDATE comments SET like_count = GREATEST(like_count - 1, 0) WHERE id = $1', [commentId]);
      
      // 获取更新后的点赞数
      const countResult = await query('SELECT like_count FROM comments WHERE id = $1', [commentId]);
      const likeCount = countResult.rows.length > 0 ? parseInt(countResult.rows[0].like_count) : 0;
      
      return { liked: false, likeCount: likeCount };
    } else {
      // 点赞
      await query('INSERT INTO comment_likes (comment_id, user_id, create_time) VALUES ($1, $2, NOW())', [commentId, userId]);
      await query('UPDATE comments SET like_count = like_count + 1 WHERE id = $1', [commentId]);
      
      // 获取更新后的点赞数
      const countResult = await query('SELECT like_count FROM comments WHERE id = $1', [commentId]);
      const likeCount = countResult.rows.length > 0 ? parseInt(countResult.rows[0].like_count) : 0;
      
      return { liked: true, likeCount: likeCount };
    }
  }

  /**
   * 删除评论
   */
  static async delete(id, userId) {
    const sql = 'DELETE FROM comments WHERE id = $1 AND user_id = $2';
    const result = await query(sql, [id, userId]);
    
    if (result.rowCount > 0) {
      await query('UPDATE videos SET comment_count = GREATEST(comment_count - 1, 0) WHERE id = (SELECT video_id FROM comments WHERE id = $1)', [id]);
    }
    
    return result.rowCount > 0;
  }
}

module.exports = CommentModel;

