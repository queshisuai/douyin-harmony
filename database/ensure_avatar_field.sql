-- ============================================
-- 确保 users 表的 avatar 字段存在且配置正确
-- ============================================

-- 检查并添加/更新 avatar 字段
DO $$
BEGIN
    -- 检查字段是否存在
    IF NOT EXISTS (
        SELECT 1 
        FROM information_schema.columns 
        WHERE table_name = 'users' 
        AND column_name = 'avatar'
    ) THEN
        -- 如果不存在，添加 avatar 字段
        ALTER TABLE users ADD COLUMN avatar VARCHAR(500) DEFAULT '';
        RAISE NOTICE 'avatar 字段已添加到 users 表';
    ELSE
        -- 如果存在，检查字段长度是否足够（可选：如果需要更长的 URL，可以扩展）
        -- 当前 VARCHAR(500) 应该足够存储大多数头像 URL
        -- 如果需要支持更长的 URL，可以取消下面的注释
        -- ALTER TABLE users ALTER COLUMN avatar TYPE VARCHAR(1000);
        RAISE NOTICE 'avatar 字段已存在，当前类型: VARCHAR(500)';
    END IF;
END $$;

-- 验证字段配置
SELECT 
    column_name, 
    data_type, 
    character_maximum_length,
    column_default,
    is_nullable
FROM information_schema.columns 
WHERE table_name = 'users' 
AND column_name = 'avatar';

-- 添加字段注释（PostgreSQL 支持）
COMMENT ON COLUMN users.avatar IS '用户头像 URL，支持完整 URL 或相对路径';

-- 显示当前 users 表结构（包含 avatar 字段）
SELECT 
    column_name,
    data_type,
    character_maximum_length,
    column_default,
    is_nullable
FROM information_schema.columns
WHERE table_name = 'users'
ORDER BY ordinal_position;

