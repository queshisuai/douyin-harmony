-- ============================================
-- 消息系统数据库表结构
-- ============================================
-- 数据库: tiktok_harmony
-- 功能: 存储用户私信、系统通知等消息记录
-- ============================================

-- ============================================
-- 会话表 (conversations)
-- ============================================
-- 用于存储用户之间的会话信息
CREATE TABLE IF NOT EXISTS conversations (
    id SERIAL PRIMARY KEY,                    -- 会话ID
    user1_id INTEGER NOT NULL,                -- 用户1 ID（较小的ID）
    user2_id INTEGER NOT NULL,                -- 用户2 ID（较大的ID）
    last_message_id INTEGER,                   -- 最后一条消息ID（外键关联messages表）
    last_message_content TEXT,                -- 最后一条消息内容（冗余字段，提高查询性能）
    last_message_time TIMESTAMP,              -- 最后一条消息时间
    unread_count_user1 INTEGER DEFAULT 0,     -- 用户1的未读数
    unread_count_user2 INTEGER DEFAULT 0,     -- 用户2的未读数
    create_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,  -- 创建时间
    update_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,  -- 更新时间
    
    -- 外键约束
    CONSTRAINT fk_conversations_user1 FOREIGN KEY (user1_id) 
        REFERENCES users(id) ON DELETE CASCADE,
    CONSTRAINT fk_conversations_user2 FOREIGN KEY (user2_id) 
        REFERENCES users(id) ON DELETE CASCADE,
    
    -- 唯一约束：确保两个用户之间只有一个会话
    UNIQUE(user1_id, user2_id),
    
    -- 检查约束：确保 user1_id < user2_id（便于查询和管理）
    CHECK(user1_id < user2_id)
);

-- 会话表索引
CREATE INDEX IF NOT EXISTS idx_conversations_user1_id ON conversations(user1_id);
CREATE INDEX IF NOT EXISTS idx_conversations_user2_id ON conversations(user2_id);
CREATE INDEX IF NOT EXISTS idx_conversations_last_message_time ON conversations(last_message_time DESC);
CREATE INDEX IF NOT EXISTS idx_conversations_user1_time ON conversations(user1_id, last_message_time DESC);
CREATE INDEX IF NOT EXISTS idx_conversations_user2_time ON conversations(user2_id, last_message_time DESC);

-- ============================================
-- 消息表 (messages)
-- ============================================
-- 用于存储用户之间的私信消息
CREATE TABLE IF NOT EXISTS messages (
    id SERIAL PRIMARY KEY,                    -- 消息ID
    conversation_id INTEGER NOT NULL,         -- 会话ID（外键关联conversations表）
    sender_id INTEGER NOT NULL,                -- 发送者ID（外键关联users表）
    receiver_id INTEGER NOT NULL,             -- 接收者ID（外键关联users表）
    content TEXT NOT NULL,                    -- 消息内容
    message_type VARCHAR(20) DEFAULT 'text',   -- 消息类型：text(文本)、image(图片)、video(视频)、audio(语音)
    media_url VARCHAR(500),                   -- 媒体文件URL（图片、视频、语音等）
    is_read BOOLEAN DEFAULT false,            -- 是否已读
    read_time TIMESTAMP,                      -- 已读时间
    create_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,  -- 创建时间
    
    -- 外键约束
    CONSTRAINT fk_messages_conversation FOREIGN KEY (conversation_id) 
        REFERENCES conversations(id) ON DELETE CASCADE,
    CONSTRAINT fk_messages_sender FOREIGN KEY (sender_id) 
        REFERENCES users(id) ON DELETE CASCADE,
    CONSTRAINT fk_messages_receiver FOREIGN KEY (receiver_id) 
        REFERENCES users(id) ON DELETE CASCADE
);

-- 消息表索引
CREATE INDEX IF NOT EXISTS idx_messages_conversation_id ON messages(conversation_id);
CREATE INDEX IF NOT EXISTS idx_messages_sender_id ON messages(sender_id);
CREATE INDEX IF NOT EXISTS idx_messages_receiver_id ON messages(receiver_id);
CREATE INDEX IF NOT EXISTS idx_messages_create_time ON messages(create_time DESC);
CREATE INDEX IF NOT EXISTS idx_messages_conversation_time ON messages(conversation_id, create_time DESC);
CREATE INDEX IF NOT EXISTS idx_messages_is_read ON messages(is_read);

-- ============================================
-- 系统通知表 (notifications)
-- ============================================
-- 用于存储系统通知、点赞通知、评论通知、关注通知等
CREATE TABLE IF NOT EXISTS notifications (
    id SERIAL PRIMARY KEY,                    -- 通知ID
    user_id INTEGER NOT NULL,                 -- 接收通知的用户ID（外键关联users表）
    type VARCHAR(20) NOT NULL,                -- 通知类型：like(点赞)、comment(评论)、follow(关注)、reply(回复)、system(系统通知)
    title VARCHAR(200),                       -- 通知标题
    content TEXT NOT NULL,                    -- 通知内容
    related_user_id INTEGER,                  -- 相关用户ID（如点赞者、评论者、关注者等）
    related_video_id INTEGER,                -- 相关视频ID（如被点赞/评论的视频）
    related_comment_id INTEGER,               -- 相关评论ID（如被回复的评论）
    is_read BOOLEAN DEFAULT false,            -- 是否已读
    read_time TIMESTAMP,                      -- 已读时间
    create_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,  -- 创建时间
    
    -- 外键约束
    CONSTRAINT fk_notifications_user FOREIGN KEY (user_id) 
        REFERENCES users(id) ON DELETE CASCADE,
    CONSTRAINT fk_notifications_related_user FOREIGN KEY (related_user_id) 
        REFERENCES users(id) ON DELETE SET NULL,
    CONSTRAINT fk_notifications_video FOREIGN KEY (related_video_id) 
        REFERENCES videos(id) ON DELETE SET NULL,
    CONSTRAINT fk_notifications_comment FOREIGN KEY (related_comment_id) 
        REFERENCES comments(id) ON DELETE SET NULL
);

-- 系统通知表索引
CREATE INDEX IF NOT EXISTS idx_notifications_user_id ON notifications(user_id);
CREATE INDEX IF NOT EXISTS idx_notifications_type ON notifications(type);
CREATE INDEX IF NOT EXISTS idx_notifications_is_read ON notifications(is_read);
CREATE INDEX IF NOT EXISTS idx_notifications_create_time ON notifications(create_time DESC);
CREATE INDEX IF NOT EXISTS idx_notifications_user_time ON notifications(user_id, create_time DESC);
CREATE INDEX IF NOT EXISTS idx_notifications_user_read ON notifications(user_id, is_read, create_time DESC);

-- ============================================
-- 表结构说明
-- ============================================
-- 
-- 1. conversations 表（会话表）：
--    - 存储两个用户之间的会话信息
--    - user1_id < user2_id 确保唯一性
--    - 冗余存储最后一条消息内容，提高查询性能
--    - 分别记录两个用户的未读数
--
-- 2. messages 表（消息表）：
--    - 存储具体的私信消息内容
--    - 支持文本、图片、视频、语音等多种消息类型
--    - 记录消息的已读状态和已读时间
--
-- 3. notifications 表（系统通知表）：
--    - 存储系统通知、点赞、评论、关注等通知
--    - 支持多种通知类型
--    - 关联相关的用户、视频、评论等信息
--    - 记录通知的已读状态
--
-- ============================================
-- 使用示例
-- ============================================
-- 
-- 1. 创建会话（自动确保 user1_id < user2_id）：
--    INSERT INTO conversations (user1_id, user2_id) 
--    VALUES (LEAST(1, 2), GREATEST(1, 2));
--
-- 2. 发送消息：
--    INSERT INTO messages (conversation_id, sender_id, receiver_id, content) 
--    VALUES (1, 1, 2, '你好，在吗？');
--
-- 3. 更新会话最后一条消息：
--    UPDATE conversations 
--    SET last_message_id = 1, 
--        last_message_content = '你好，在吗？',
--        last_message_time = NOW(),
--        unread_count_user2 = unread_count_user2 + 1
--    WHERE id = 1;
--
-- 4. 创建点赞通知：
--    INSERT INTO notifications (user_id, type, content, related_user_id, related_video_id) 
--    VALUES (1, 'like', '用户2点赞了你的视频', 2, 1);
--
-- 5. 查询用户的会话列表：
--    SELECT c.*, 
--           u1.nickname as user1_nickname, u1.avatar as user1_avatar,
--           u2.nickname as user2_nickname, u2.avatar as user2_avatar
--    FROM conversations c
--    JOIN users u1 ON c.user1_id = u1.id
--    JOIN users u2 ON c.user2_id = u2.id
--    WHERE c.user1_id = 1 OR c.user2_id = 1
--    ORDER BY c.last_message_time DESC;
--
-- 6. 查询会话的消息列表：
--    SELECT m.*, 
--           u.nickname as sender_nickname, u.avatar as sender_avatar
--    FROM messages m
--    JOIN users u ON m.sender_id = u.id
--    WHERE m.conversation_id = 1
--    ORDER BY m.create_time ASC;
--
-- 7. 查询用户的未读通知：
--    SELECT * FROM notifications 
--    WHERE user_id = 1 AND is_read = false 
--    ORDER BY create_time DESC;
--
-- ============================================

