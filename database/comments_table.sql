-- ============================================
-- 评论表结构说明
-- ============================================
-- 数据库: tiktok_harmony
-- 表名: comments
-- 功能: 存储视频评论内容，支持主评论和回复（二级评论）
-- ============================================

-- ============================================
-- 评论表 (comments)
-- ============================================
CREATE TABLE IF NOT EXISTS comments (
    id SERIAL PRIMARY KEY,                    -- 评论ID，自增主键
    video_id INTEGER NOT NULL,                -- 视频ID，外键关联videos表
    user_id INTEGER NOT NULL,                  -- 评论用户ID，外键关联users表
    content TEXT NOT NULL,                    -- 评论内容（支持长文本）
    parent_id INTEGER,                        -- 父评论ID（用于回复功能，NULL表示主评论）
    like_count INTEGER DEFAULT 0,             -- 评论点赞数
    create_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,  -- 创建时间
    
    -- 外键约束
    CONSTRAINT fk_comments_video FOREIGN KEY (video_id) 
        REFERENCES videos(id) ON DELETE CASCADE,
    CONSTRAINT fk_comments_user FOREIGN KEY (user_id) 
        REFERENCES users(id) ON DELETE CASCADE,
    CONSTRAINT fk_comments_parent FOREIGN KEY (parent_id) 
        REFERENCES comments(id) ON DELETE CASCADE
);

-- ============================================
-- 评论表索引
-- ============================================
-- 视频ID索引：快速查询某个视频的所有评论
CREATE INDEX IF NOT EXISTS idx_comments_video_id ON comments(video_id);

-- 用户ID索引：快速查询某个用户的所有评论
CREATE INDEX IF NOT EXISTS idx_comments_user_id ON comments(user_id);

-- 父评论ID索引：快速查询某个评论的所有回复
CREATE INDEX IF NOT EXISTS idx_comments_parent_id ON comments(parent_id);

-- 创建时间索引：按时间排序查询评论（降序）
CREATE INDEX IF NOT EXISTS idx_comments_create_time ON comments(create_time DESC);

-- ============================================
-- 评论点赞表 (comment_likes)
-- ============================================
-- 用于记录用户对评论的点赞关系，防止重复点赞
CREATE TABLE IF NOT EXISTS comment_likes (
    id SERIAL PRIMARY KEY,                    -- 点赞记录ID
    comment_id INTEGER NOT NULL,              -- 评论ID，外键关联comments表
    user_id INTEGER NOT NULL,                 -- 点赞用户ID，外键关联users表
    create_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,  -- 点赞时间
    
    -- 外键约束
    CONSTRAINT fk_comment_likes_comment FOREIGN KEY (comment_id) 
        REFERENCES comments(id) ON DELETE CASCADE,
    CONSTRAINT fk_comment_likes_user FOREIGN KEY (user_id) 
        REFERENCES users(id) ON DELETE CASCADE,
    
    -- 唯一约束：防止同一用户对同一评论重复点赞
    UNIQUE(comment_id, user_id)
);

-- ============================================
-- 评论点赞表索引
-- ============================================
-- 评论ID索引：快速查询某个评论的所有点赞用户
CREATE INDEX IF NOT EXISTS idx_comment_likes_comment_id ON comment_likes(comment_id);

-- 用户ID索引：快速查询某个用户点赞的所有评论
CREATE INDEX IF NOT EXISTS idx_comment_likes_user_id ON comment_likes(user_id);

-- ============================================
-- 表结构说明
-- ============================================
-- 
-- 1. comments 表字段说明：
--    - id: 评论唯一标识
--    - video_id: 关联的视频ID
--    - user_id: 评论作者ID
--    - content: 评论内容（TEXT类型，支持长文本）
--    - parent_id: 父评论ID（NULL表示主评论，有值表示回复）
--    - like_count: 点赞数（冗余字段，提高查询性能）
--    - create_time: 创建时间（自动记录）
--
-- 2. comment_likes 表字段说明：
--    - id: 点赞记录唯一标识
--    - comment_id: 被点赞的评论ID
--    - user_id: 点赞的用户ID
--    - create_time: 点赞时间
--    - UNIQUE约束：确保同一用户对同一评论只能点赞一次
--
-- 3. 级联删除：
--    - 删除视频时，自动删除该视频的所有评论
--    - 删除用户时，自动删除该用户的所有评论
--    - 删除评论时，自动删除该评论的所有回复和点赞记录
--
-- 4. 数据关系：
--    - 一个视频可以有多个评论（一对多）
--    - 一个评论可以有多个回复（一对多，通过parent_id关联）
--    - 一个评论可以被多个用户点赞（多对多，通过comment_likes表）
--    - 一个用户可以对多个评论点赞（多对多，通过comment_likes表）
--
-- ============================================
-- 使用示例
-- ============================================
-- 
-- 1. 创建主评论：
--    INSERT INTO comments (video_id, user_id, content) 
--    VALUES (1, 1, '这个视频真不错！');
--
-- 2. 创建回复评论：
--    INSERT INTO comments (video_id, user_id, content, parent_id) 
--    VALUES (1, 2, '我也觉得！', 1);
--
-- 3. 点赞评论：
--    INSERT INTO comment_likes (comment_id, user_id) 
--    VALUES (1, 2);
--
-- 4. 查询视频的所有主评论（带回复）：
--    SELECT c.*, u.nickname, u.avatar 
--    FROM comments c 
--    JOIN users u ON c.user_id = u.id 
--    WHERE c.video_id = 1 AND c.parent_id IS NULL 
--    ORDER BY c.create_time DESC;
--
-- 5. 查询某个评论的所有回复：
--    SELECT c.*, u.nickname, u.avatar 
--    FROM comments c 
--    JOIN users u ON c.user_id = u.id 
--    WHERE c.parent_id = 1 
--    ORDER BY c.create_time ASC;
--
-- ============================================

