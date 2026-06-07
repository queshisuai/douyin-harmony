/**
 * auth.js
 * 认证相关路由（注册、登录）
 */

const express = require('express');
const router = express.Router();
const UserModel = require('../models/User');

/**
 * 用户注册
 */
router.post('/register', async (req, res) => {
  try {
    const { nickname, password, avatar, signature } = req.body;
    
    if (!nickname || !password) {
      return res.status(400).json({
        code: 400,
        message: '昵称和密码不能为空',
        data: null
      });
    }
    
    // 检查用户是否已存在
    const existingUser = await UserModel.findByNickname(nickname);
    if (existingUser) {
      return res.status(400).json({
        code: 400,
        message: '该昵称已被使用',
        data: null
      });
    }
    
    // 创建用户
    const user = await UserModel.create({
      nickname,
      password,
      avatar,
      signature
    });
    
    // 生成Token
    const token = UserModel.generateToken(user);
    const mutualFollow = await UserModel.getMutualFollowCount(user.id);
    const likeSum = await UserModel.getLikeCountFromVideos(user.id);
    
    res.json({
      code: 200,
      message: '注册成功',
      data: {
        user: {
          id: user.id,
          nickname: user.nickname,
          avatar: user.avatar,
          signature: user.signature,
          douyinId: user.douyin_id,
          createTime: user.create_time,
          followerCount: user.follower_count || 0,
          followingCount: user.following_count || 0,
          likeCount: likeSum,
          videoCount: user.video_count || 0,
          mutualFollow: mutualFollow
        },
        token
      }
    });
  } catch (error) {
    console.error('[Auth] Register error:', error);
    console.error('[Auth] Error details:', error.message);
    res.status(500).json({
      code: 500,
      message: error.message || '注册失败',
      data: null
    });
  }
});

/**
 * 用户登录
 */
router.post('/login', async (req, res) => {
  try {
    const { nickname, password } = req.body;
    
    if (!nickname || !password) {
      return res.status(400).json({
        code: 400,
        message: '昵称和密码不能为空',
        data: null
      });
    }
    
    // 查找用户
    const user = await UserModel.findByNickname(nickname);
    if (!user) {
      return res.status(401).json({
        code: 401,
        message: '用户名或密码错误',
        data: null
      });
    }
    
    // 验证密码
    const isValid = await UserModel.verifyPassword(user, password);
    if (!isValid) {
      return res.status(401).json({
        code: 401,
        message: '用户名或密码错误',
        data: null
      });
    }
    
    // 生成Token
    const token = UserModel.generateToken(user);
    const mutualFollow = await UserModel.getMutualFollowCount(user.id);
    const likeSum = await UserModel.getLikeCountFromVideos(user.id);
    
    res.json({
      code: 200,
      message: '登录成功',
      data: {
        user: {
          id: user.id,
          nickname: user.nickname,
          avatar: user.avatar,
          signature: user.signature,
          douyinId: user.douyin_id,
          followerCount: user.follower_count || 0,
          followingCount: user.following_count || 0,
          likeCount: likeSum,
          videoCount: user.video_count || 0,
          createTime: user.create_time,
          mutualFollow: mutualFollow
        },
        token
      }
    });
  } catch (error) {
    console.error('[Auth] Login error:', error);
    console.error('[Auth] Error details:', error.message);
    res.status(500).json({
      code: 500,
      message: error.message || '登录失败',
      data: null
    });
  }
});

/**
 * 获取当前用户信息
 */
router.get('/me', require('../middleware/auth').authenticate, async (req, res) => {
  try {
    const user = await UserModel.findById(req.user.id);
    
    if (!user) {
      return res.status(404).json({
        code: 404,
        message: '用户不存在',
        data: null
      });
    }
    
    const mutualFollow = await UserModel.getMutualFollowCount(user.id);

    const mutualFollowMe = await UserModel.getMutualFollowCount(user.id);
    const likeSumMe = await UserModel.getLikeCountFromVideos(user.id);

    res.json({
      code: 200,
      message: '获取成功',
      data: {
        id: user.id,
        nickname: user.nickname,
        avatar: user.avatar,
        signature: user.signature,
        douyinId: user.douyin_id,
        followerCount: user.follower_count || 0,
        followingCount: user.following_count || 0,
        likeCount: likeSumMe,
        videoCount: user.video_count || 0,
        mutualFollow: mutualFollowMe,
        createTime: user.create_time
      }
    });
  } catch (error) {
    console.error('[Auth] Get me error:', error);
    res.status(500).json({
      code: 500,
      message: '获取用户信息失败',
      data: null
    });
  }
});

module.exports = router;

