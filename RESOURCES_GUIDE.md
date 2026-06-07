# 抖音风格短视频首页 - 资源文件指南

## 📁 视频文件放置位置

将以下5个MP4视频文件放置在：
```
entry/src/main/resources/rawfile/
```

**必需文件：**
- `video1.mp4`
- `video2.mp4`
- `video3.mp4`
- `video4.mp4`
- `video5.mp4`

**要求：**
- 格式：MP4
- 分辨率：720p 或更高
- 时长：10-30秒
- 文件大小：< 20MB（推荐）

## 🎨 图标资源文件

将以下图标文件放置在：
```
entry/src/main/resources/base/media/
```

### 顶部栏图标

| 文件名 | 尺寸 | 说明 | 用途 |
|--------|------|------|------|
| `ic_menu.png` | 28x28 | 三横菜单图标（白色） | 顶部栏左侧菜单按钮 |
| `ic_search.png` | 26x26 | 放大镜搜索图标（黑色） | 顶部栏右侧搜索按钮 |

### 视频卡片图标

| 文件名 | 尺寸 | 说明 | 用途 |
|--------|------|------|------|
| `avatar_default.png` | 56x56 | 默认头像（圆形） | 右侧操作栏头像 |
| `plus_red.png` | 28x28 | 红色加号图标 | 关注按钮 |
| `heart.png` | 42x42 | 心形图标（通过fillColor改变颜色） | 点赞按钮 |
| `heart_filled.png` | 130x130 | 大爱心图标（填充） | 双击动画 |
| `comment.png` | 42x42 | 评论图标（白色） | 评论按钮 |
| `favorites.png` | 42x42 | 收藏图标（白色） | 收藏按钮 |
| `share.png` | 42x42 | 分享图标（白色） | 分享按钮 |
| `music.png` | 18x18 | 音乐图标（白色） | 音乐标签 |

## 📋 图标资源清单

### 必需图标（共10个）

1. ✅ `ic_menu.png` - 顶部栏菜单
2. ✅ `ic_search.png` - 顶部栏搜索
3. ✅ `avatar_default.png` - 用户头像
4. ✅ `plus_red.png` - 关注按钮
5. ✅ `heart.png` - 点赞按钮（通过fillColor改变颜色）
6. ✅ `heart_filled.png` - 双击大爱心
7. ✅ `comment.png` - 评论按钮
8. ✅ `favorites.png` - 收藏按钮
9. ✅ `share.png` - 分享按钮
10. ✅ `music.png` - 音乐标签

## 🔧 权限配置

已在 `module.json5` 中配置：
```json
{
  "requestPermissions": [
    {
      "name": "ohos.permission.READ_MEDIA",
      "reason": "$string:read_media_permission_reason",
      "usedScene": {
        "abilities": ["EntryAbility"],
        "when": "inuse"
      }
    }
  ]
}
```

## 📝 代码文件说明

### 核心文件

1. **HomePage.ets** - 主页面
   - 透明沉浸式顶部栏
   - Swiper视频流
   - 全局底部导航栏

2. **VideoCard.ets** - 视频卡片组件
   - VideoController视频播放
   - 双击大爱心动画
   - 右侧操作栏
   - 底部信息区

3. **EntryAbility.ets** - 应用入口
   - 设置状态栏样式（黑色文字）

### 数据模型

- `VideoItem` 接口：定义视频数据结构
- `mockData`：5条本地视频数据
- `VideoDataSource`：LazyForEach数据源

## 🚀 运行说明

1. **放置视频文件**
   - 将5个MP4文件放入 `entry/src/main/resources/rawfile/`

2. **放置图标文件**
   - 将10个图标文件放入 `entry/src/main/resources/base/media/`

3. **编译运行**
   - 使用 DevEco Studio 5.0.3.800
   - 在真机（Mate60/Pura70）上运行
   - 确保已授予媒体读取权限

## ⚠️ 注意事项

1. **图标颜色**
   - `ic_menu.png` 和 `ic_search.png` 需要适配黑色背景（白色/黑色）
   - 其他图标建议使用白色，代码中可通过 `fillColor` 调整颜色

2. **视频路径**
   - 视频路径格式：`resource:///rawfile/video1.mp4`
   - 确保文件名与 `mockData` 中的 `filename` 一致

3. **状态栏样式**
   - 在 `EntryAbility.ets` 中已设置状态栏文字为黑色
   - 适配透明顶部栏

4. **性能优化**
   - `cachedCount(4)` 预加载上下各4个视频
   - 使用 `LazyForEach` 实现懒加载
   - 只有当前激活的视频才会播放

## 🎯 功能特性

✅ 透明沉浸式顶部栏（2025最新版）
✅ 全屏视频流（Swiper + LazyForEach）
✅ 视频自动播放/暂停（根据isActive）
✅ 双击大爱心动画
✅ 右侧操作栏（头像、点赞、评论、收藏、分享）
✅ 底部信息区（作者、描述、音乐）
✅ 全局底部导航栏（AppBottomNavBar）
✅ 预加载优化（cachedCount=4）
✅ 系统级视频播放器（VideoController）

## 📞 技术支持

如遇到问题，请检查：
1. 视频文件是否放置在正确位置
2. 图标文件是否完整
3. 权限是否已授予
4. 控制台日志是否有错误信息

