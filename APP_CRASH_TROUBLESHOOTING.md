# 应用无法打开问题排查

## 已添加的修复

1. ✅ 添加了 `aboutToAppear` 的错误处理
2. ✅ 添加了延迟加载（setTimeout 100ms）
3. ✅ 添加了详细的日志输出
4. ✅ 添加了 fallback 机制

## 可能的原因和解决方案

### 1. 资源文件问题
**检查项：**
- [ ] 确认 `entry/src/main/resources/base/media/` 目录下有所有视频文件
- [ ] 确认视频文件格式正确（MP4）
- [ ] 确认资源文件大小不超过限制

**解决方案：**
```bash
# 检查资源文件
ls entry/src/main/resources/base/media/
# 应该看到：video1.mp4, video2.mp4, video3.mp4, video4.mp4, video5.mp4
```

### 2. 编译问题
**检查项：**
- [ ] 清理并重新编译项目
- [ ] 检查是否有编译错误

**解决方案：**
1. 在 DevEco Studio 中：Build → Clean Project
2. 然后：Build → Rebuild Project
3. 检查 Build 窗口是否有错误信息

### 3. 运行时错误
**检查项：**
- [ ] 查看 Logcat 或 HiLog 输出
- [ ] 查找崩溃日志

**解决方案：**
1. 打开 DevEco Studio 的 Log 窗口
2. 过滤 `com.example.myapplication`
3. 查找 ERROR 或 FATAL 级别的日志

### 4. 内存问题
**检查项：**
- [ ] 视频文件可能太大导致内存溢出

**解决方案：**
- 如果视频文件太大，可以先使用较小的测试视频
- 或者减少预加载数量（cachedCount）

### 5. 组件初始化问题
**检查项：**
- [ ] VideoCard 组件初始化可能有问题
- [ ] Swiper 组件可能有问题

**临时解决方案：**
如果问题持续，可以临时简化代码：

```typescript
// 临时简化版本，只显示文本，不加载视频
aboutToAppear() {
  console.info('[HomePage] aboutToAppear: 页面初始化')
  this.videoList = []  // 先不加载视频，确保页面能打开
}
```

## 调试步骤

### 步骤 1：检查日志
1. 打开 DevEco Studio
2. 查看 Logcat 窗口
3. 过滤应用包名：`com.example.myapplication`
4. 查找错误信息

### 步骤 2：简化测试
如果应用仍然无法打开，可以临时注释掉视频加载：

```typescript
aboutToAppear() {
  console.info('[HomePage] aboutToAppear: 页面初始化')
  // 临时注释掉视频加载，先确保页面能打开
  // this.loadVideos()
  this.videoList = []
}
```

### 步骤 3：逐步恢复
1. 先确保页面能打开（空列表）
2. 然后恢复视频加载
3. 最后恢复视频播放

## 常见错误信息

### 错误 1：资源文件未找到
```
Error: Resource not found: app.media.video1
```
**解决方案：** 检查资源文件路径和名称

### 错误 2：内存溢出
```
Error: Out of memory
```
**解决方案：** 减少视频文件大小或预加载数量

### 错误 3：组件初始化失败
```
Error: Component initialization failed
```
**解决方案：** 检查组件依赖和导入

## 下一步

1. **查看日志**：打开 Logcat，查找具体的错误信息
2. **简化测试**：如果仍然无法打开，临时注释掉视频加载代码
3. **逐步恢复**：确认页面能打开后，再逐步恢复功能

## 需要的信息

如果问题持续，请提供：
1. Logcat 中的完整错误日志
2. 编译时的警告或错误信息
3. 应用崩溃时的堆栈跟踪

