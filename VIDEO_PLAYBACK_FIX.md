# 视频播放问题修复指南

## 问题诊断

根据错误日志 `Video media player set media source failed`，主要可能原因：

1. **视频编码格式不支持**（最常见）
2. **视频文件过大**（> 20MB）
3. **视频文件路径问题**
4. **权限问题**

## 快速修复步骤

### 步骤 1: 检查视频文件

```powershell
cd C:\Users\Administrator\Desktop\TikTokHarmony\entry\src\main\resources\rawfile
Get-ChildItem *.mp4 | ForEach-Object { 
    Write-Host "文件: $($_.Name)"
    Write-Host "大小: $([math]::Round($_.Length/1MB, 2)) MB"
    Write-Host "---"
}
```

### 步骤 2: 使用 VLC 压缩视频（推荐）

如果文件 > 20MB，需要压缩：

1. **打开 VLC 媒体播放器**
2. **媒体 → 转换/保存**
3. **添加视频文件**（选择 `video1.mp4`）
4. **转换/保存**
5. **配置文件选择：Video - H.264 + MP3 (MP4)**
6. **点击"扳手"图标进行自定义：**
   - **分辨率：** 720p（降低分辨率可减小文件）
   - **视频比特率：** 1500 kbps（降低比特率可减小文件）
   - **音频比特率：** 128 kbps
7. **目标文件：** 覆盖原文件或创建新文件
8. **开始转换**
9. **等待转换完成**（目标：文件大小 < 20MB）
10. **对所有视频文件重复此过程**（video1.mp4 到 video5.mp4）

### 步骤 3: 验证视频编码

转换后，使用 VLC 验证：
1. 右键视频文件 → **打开方式 → VLC**
2. 播放视频 → **工具 → 编解码器信息**
3. 确认：
   - **视频编解码器：** H264 - MPEG-4 AVC
   - **音频编解码器：** MPEG AAC Audio
   - **容器：** MP4

### 步骤 4: 重新构建项目

在 DevEco Studio 中：
1. **Build → Clean Project**
2. **Build → Rebuild Project**
3. 重新运行应用

## 代码优化（已实现）

### 1. 视频路径处理优化

`VideoCard.ets` 中的 `getVideoSrc()` 方法已优化，支持：
- `resource:///rawfile/video1.mp4`（完整路径）
- `video1.mp4`（文件名，自动构建路径）
- `http://...`（网络地址）

### 2. 视频准备状态检查

添加了 `isVideoPrepared` 状态，确保视频完全准备好后才开始播放。

### 3. 错误日志增强

添加了详细的错误日志，帮助诊断问题。

## 测试步骤

1. **检查日志输出：**
   - 查看 `[VideoCard]` 开头的日志
   - 确认视频路径是否正确
   - 确认是否触发了 `onPrepared` 回调

2. **检查视频文件：**
   - 确认文件存在于 `entry/src/main/resources/rawfile/`
   - 确认文件大小 < 20MB
   - 确认文件编码为 H.264 + AAC

3. **测试播放：**
   - 打开应用首页
   - 查看第一个视频是否自动播放
   - 尝试手动点击播放按钮

## 常见问题

### Q: 视频仍然无法播放？

**A:** 检查以下几点：
1. 视频编码必须是 **H.264 (AVC)**
2. 音频编码必须是 **AAC**
3. 容器格式必须是 **MP4**
4. 文件大小建议 < 20MB
5. 确保文件路径正确：`entry/src/main/resources/rawfile/video1.mp4`

### Q: 如何确认视频编码格式？

**A:** 使用以下方法之一：
1. **VLC 媒体播放器：** 播放视频 → 工具 → 编解码器信息
2. **在线工具：** 上传视频到 https://www.mediainfo.org/
3. **Windows 属性：** 右键文件 → 属性 → 详细信息（可能不显示编码信息）

### Q: 视频文件太大怎么办？

**A:** 使用 VLC 压缩：
- 分辨率：720p 或 480p
- 视频比特率：1000-1500 kbps
- 音频比特率：128 kbps

### Q: 控制条无法点击？

**A:** 已优化 `zIndex` 和 `padding`，确保控制条可见且可点击。

## 下一步

如果按照以上步骤操作后仍然无法播放，请提供：
1. 完整的错误日志（从应用启动到视频加载失败）
2. 视频文件信息（大小、编码格式）
3. 设备信息（真机/模拟器、HarmonyOS 版本）

