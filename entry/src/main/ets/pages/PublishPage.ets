/**
 * PublishPage.ets
 * 
 * 发布视频页：用户可以通过此页面选择、编辑和发布视频
 * 支持从相册选择视频或拍摄新视频
 */

import { AppBottomNavBar } from '../components/AppBottomNavBar';
import { Color } from '../common/constants/Color';
import { VideoService } from '../services/ApiService';
import { StorageUtil } from '../common/utils/storage';
import { validateVideoFile, getCompressionSuggestion } from '../common/utils/videoCompress';
import router from '@ohos.router';
import picker from '@ohos.file.picker';
import fs from '@ohos.file.fs';
import common from '@ohos.app.ability.common';

// BASE_URL常量（与request.ts保持一致）
const BASE_URL = 'http://10.142.195.116:3000';  // 模拟器使用 localhost，真机调试需要改为实际IP

@Entry
@Component
struct PublishPage {
  @State videoPath: string = ''; // 选中的视频路径
  @State videoTitle: string = ''; // 视频标题
  @State videoDesc: string = ''; // 视频描述
  @State coverPath: string = ''; // 选中的封面路径
  @State isUploading: boolean = false; // 是否正在上传
  @State uploadProgress: number = 0; // 上传进度
  @State errorMessage: string = ''; // 错误信息
  @State videoFileSize: number = 0; // 视频文件大小（MB）
  @State compressionSuggestion: string = ''; // 压缩建议

  build() {
    Column() {
      // 顶部标题栏
      Row() {
        Text('发布视频')
          .fontSize(18)
          .fontColor(Color.TEXT_BLACK)
          .fontWeight(FontWeight.Bold)
        
        Blank()
        
        // 发布按钮
        Button('发布')
          .type(ButtonType.Normal)
          .backgroundColor(this.canPublish() ? Color.PRIMARY : Color.BACKGROUND_LIGHT_GRAY)
          .fontColor(this.canPublish() ? Color.TEXT_WHITE : Color.TEXT_DARK_GRAY)
          .fontSize(14)
          .height(32)
          .padding({ left: 16, right: 16 })
          .enabled(this.canPublish() && !this.isUploading)
          .onClick(() => {
            this.handlePublish();
          })
      }
      .width('100%')
      .height(56)
      .padding({ left: 16, right: 16 })
      .justifyContent(FlexAlign.SpaceBetween)
      .alignItems(VerticalAlign.Center)
      .backgroundColor(Color.BACKGROUND_LIGHT)

      // 可滚动内容区域
      Scroll() {
      Column() {
          // 视频选择/预览区域
          this.buildVideoArea()

      // 封面选择/预览
      this.buildCoverPreview()
          
          // 标题输入
          this.buildTitleInput()
          
          // 描述输入
          this.buildDescInput()
          
          // 上传进度（如果正在上传）
          if (this.isUploading) {
            this.buildUploadProgress()
          }
          
          // 压缩建议提示
          if (this.compressionSuggestion) {
            this.buildCompressionSuggestion()
          }
          
          // 错误提示
          if (this.errorMessage) {
            this.buildErrorMessage()
          }
        }
        .width('100%')
        .padding({ bottom: 20 })
      }
      .layoutWeight(1)
      .width('100%')
      .scrollBar(BarState.Auto)

      // 底部导航栏（发布页面不在主导航中，不显示激活状态）
      AppBottomNavBar({ currentTab: 'publish' })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.BACKGROUND_LIGHT)
  }

  // 构建视频选择/预览区域
  @Builder
  buildVideoArea() {
    Column() {
      if (this.videoPath) {
        // 显示选中的视频（预览）
        Video({
          src: this.videoPath,
          controller: new VideoController()
        })
          .width('100%')
          .height(400)
          .objectFit(ImageFit.Contain)
          .controls(true)
          .autoPlay(false)
          .onPrepared(() => {
            console.info('[PublishPage] ✅ 视频准备完成:', this.videoPath);
            this.errorMessage = '';
          })
          .onError(() => {
            console.error('[PublishPage] ❌ 视频加载错误:', this.videoPath);
            // 不显示错误信息，让Video组件自己处理
            // Video组件支持多种格式，如果确实无法播放，控制条会显示错误状态
            this.errorMessage = '';
          })
      } else {
        // 选择视频按钮
        Column() {
          Text('📹')
            .fontSize(64)
            .margin({ bottom: 16 })
          
          Text('选择视频')
            .fontSize(18)
            .fontColor(Color.TEXT_BLACK)
            .fontWeight(FontWeight.Medium)
            .margin({ bottom: 8 })
          
          Text('点击选择视频文件')
            .fontSize(14)
            .fontColor(Color.TEXT_DARK_GRAY)
          Text('（支持从电脑拖拽或选择）')
            .fontSize(12)
            .fontColor(Color.TEXT_DARK_GRAY)
            .margin({ top: 4 })
        }
        .width('100%')
        .height(400)
        .backgroundColor(Color.BACKGROUND_LIGHT_GRAY)
        .borderRadius(12)
        .border({ width: 1, color: '#E0E0E0' })
        .justifyContent(FlexAlign.Center)
        .onClick(() => {
          this.selectVideo();
        })
      }
      
      // 重新选择按钮（如果已选择视频）
      if (this.videoPath) {
        Button('重新选择')
          .type(ButtonType.Normal)
          .backgroundColor(Color.BACKGROUND_LIGHT_GRAY)
          .fontColor(Color.TEXT_DARK)
          .fontSize(14)
          .height(36)
          .margin({ top: 12 })
          .onClick(() => {
            this.selectVideo();
          })
      }
    }
    .width('100%')
    .padding(16)
  }

  // 构建封面选择/预览
  @Builder
  buildCoverPreview() {
    Column() {
      Row() {
        Text('封面')
          .fontSize(16)
          .fontColor(Color.TEXT_BLACK)
          .fontWeight(FontWeight.Medium)
          .alignSelf(ItemAlign.Start)
        Blank()
        Button(this.coverPath ? '重新选择封面' : '选择封面')
          .type(ButtonType.Normal)
          .fontSize(14)
          .height(32)
          .onClick(() => {
            this.selectCover();
          })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 8 })

      if (this.coverPath) {
        // 显示封面预览图片
        Image(this.coverPath)
          .width('100%')
          .height(200)
          .objectFit(ImageFit.Cover)
          .borderRadius(8)
          .margin({ left: 16, right: 16, top: 8, bottom: 8 })
          .alt($r('app.media.douyin'))
          .onError(() => {
            console.warn('[PublishPage] 封面预览加载失败:', this.coverPath);
          })
        
        Text(this.coverPath)
          .fontSize(12)
          .fontColor(Color.TEXT_DARK_GRAY)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .padding({ left: 16, right: 16, bottom: 8 })
      } else {
        // 未选择封面时的提示
        Column() {
          Text('📷')
            .fontSize(48)
            .margin({ bottom: 8 })
          Text('未选择封面')
            .fontSize(14)
            .fontColor(Color.TEXT_DARK_GRAY)
        }
        .width('100%')
        .height(200)
        .backgroundColor(Color.BACKGROUND_LIGHT_GRAY)
        .borderRadius(8)
        .margin({ left: 16, right: 16, top: 8, bottom: 8 })
        .justifyContent(FlexAlign.Center)
        .onClick(() => {
          this.selectCover();
        })
      }
    }
    .width('100%')
  }

  // 构建标题输入
  @Builder
  buildTitleInput() {
    Column() {
      Text('标题')
        .fontSize(16)
        .fontColor(Color.TEXT_BLACK)
        .fontWeight(FontWeight.Medium)
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 8 })
      
      TextInput({ placeholder: '输入视频标题（可选）', text: this.videoTitle })
        .width('100%')
        .height(48)
        .backgroundColor(Color.BACKGROUND_LIGHT)
        .borderRadius(8)
        .border({ width: 1, color: '#E0E0E0' })
        .padding({ left: 16, right: 16 })
        .fontColor(Color.TEXT_BLACK)
        .placeholderColor(Color.TEXT_DARK_GRAY)
        .onChange((value: string) => {
          this.videoTitle = value;
        })
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 16, bottom: 16 })
  }

  // 构建描述输入
  @Builder
  buildDescInput() {
    Column() {
      Text('描述')
        .fontSize(16)
        .fontColor(Color.TEXT_BLACK)
        .fontWeight(FontWeight.Medium)
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 8 })
      
      TextArea({ placeholder: '添加视频描述，让更多人看到你的作品...', text: this.videoDesc })
        .width('100%')
        .height(120)
        .backgroundColor(Color.BACKGROUND_LIGHT)
        .borderRadius(8)
        .border({ width: 1, color: '#E0E0E0' })
        .padding({ left: 16, right: 16, top: 12, bottom: 12 })
        .fontColor(Color.TEXT_BLACK)
        .placeholderColor(Color.TEXT_DARK_GRAY)
        .maxLength(500)
        .onChange((value: string) => {
          this.videoDesc = value;
        })
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 16, bottom: 16 })
  }

  // 构建上传进度
  @Builder
  buildUploadProgress() {
    Column() {
      Text(`上传中... ${this.uploadProgress}%`)
        .fontSize(14)
        .fontColor(Color.TEXT_DARK)
        .margin({ bottom: 8 })
      
      Progress({ value: this.uploadProgress, total: 100, type: ProgressType.Linear })
        .width('90%')
        .color(Color.PRIMARY)
    }
    .width('100%')
    .padding(16)
    .backgroundColor(Color.BACKGROUND_LIGHT_GRAY)
    .borderRadius(12)
    .border({ width: 1, color: '#E0E0E0' })
    .margin({ left: 16, right: 16, top: 16 })
  }

  // 构建压缩建议提示
  @Builder
  buildCompressionSuggestion() {
    Column() {
      Row() {
        Text('⚠️')
          .fontSize(16)
          .margin({ right: 8 })
        
        Column({ space: 4 }) {
          Text('视频文件较大，建议压缩')
            .fontSize(14)
            .fontColor('#FF9800')
            .fontWeight(FontWeight.Medium)
          
          Text(`当前大小: ${this.videoFileSize.toFixed(2)} MB`)
            .fontSize(12)
            .fontColor(Color.TEXT_DARK_GRAY)
          
          Text('建议使用 VLC 压缩到 20MB 以下')
            .fontSize(12)
            .fontColor(Color.TEXT_DARK_GRAY)
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .padding(12)
      .backgroundColor('#FFF3E0')
      .borderRadius(8)
      .border({ width: 1, color: '#FFB74D' })
    }
    .width('100%')
    .margin({ top: 16, left: 16, right: 16 })
  }

  // 构建错误信息
  @Builder
  buildErrorMessage() {
    Text(this.errorMessage)
      .fontSize(14)
      .fontColor('#FF5A5F')
      .width('90%')
      .textAlign(TextAlign.Center)
      .padding(12)
      .backgroundColor('#1AFF5A5F')
      .borderRadius(8)
      .margin({ left: 16, right: 16, top: 16 })
  }

  // 检查是否可以发布
  canPublish(): boolean {
    return this.videoPath.length > 0 && !this.isUploading;
  }

  // 选择视频（从电脑/文件系统选择）
  async selectVideo() {
    try {
      console.info('[PublishPage] 开始选择视频文件');
      
      // 使用DocumentViewPicker选择视频文件（支持从电脑选择）
      const documentViewPicker = new picker.DocumentViewPicker();
      const documentSelectOptions = new picker.DocumentSelectOptions();
      
      // 设置文件类型为视频（不限制格式，Video组件支持多种视频格式）
      documentSelectOptions.maxSelectNumber = 1;
      // 不限制文件格式，让用户选择任何视频文件
      // Video组件支持多种格式：MP4, AVI, MOV, WMV, FLV, MKV, WebM等
      // documentSelectOptions.fileSuffixFilters = ['.mp4', '.avi', '.mov', '.wmv', '.flv', '.mkv', '.webm'];
      
      const result = await documentViewPicker.select(documentSelectOptions);
      
      if (result && result.length > 0) {
        const fileUri = result[0];
        console.info('[PublishPage] 选择的文件URI:', fileUri);
        
        // 获取应用文件目录
        const context = getContext(this) as common.UIAbilityContext;
        const filesDir = context.filesDir;
        const fileName = `video_${Date.now()}.mp4`;
        const destPath = `${filesDir}/${fileName}`;
        
        console.info('[PublishPage] 目标路径:', destPath);
        
        // 存储选择的URI（后续上传前再检查可用性）
        this.videoPath = fileUri;
        this.errorMessage = '';
        console.info('[PublishPage] 已记录选择的URI:', this.videoPath);
        
        // 如果是文件路径（不是URI），尝试验证文件大小
        if (fileUri.startsWith('/') && !fileUri.startsWith('//') || fileUri.startsWith('file://')) {
          try {
            await this.validateAndCheckCompression();
          } catch (e) {
            console.info('[PublishPage] 文件验证失败，但继续使用');
          }
        } else {
          // URI格式，跳过文件系统验证，提示用户尽量选择本地路径
          this.videoFileSize = 0;
          this.compressionSuggestion = '如无法上传，请将视频保存到 /sdcard/Download 后重新选择';
        }
      } else {
        console.info('[PublishPage] 用户取消选择文件');
      }
    } catch (error) {
      console.error('[PublishPage] 选择视频失败:', error);
      
      // 处理错误信息
      let errorMsg = '选择视频失败，请重试';
      if (error && typeof error === 'object') {
        const errorObj = error as Record<string, Object>;
        if (errorObj['message']) {
          errorMsg = String(errorObj['message']);
        }
      } else if (typeof error === 'string') {
        errorMsg = error;
      }
      
      this.errorMessage = errorMsg;
    }
  }

  // 选择封面图片（参考头像选择逻辑）
  async selectCover() {
    try {
      console.info('[PublishPage] 开始选择封面图片');
      
      // 优先使用 PhotoViewPicker（推荐用于图片选择）
      try {
        const photoViewPicker = new picker.PhotoViewPicker();
        const photoSelectOptions = new picker.PhotoSelectOptions();
        photoSelectOptions.maxSelectNumber = 1; // 只选择一张图片
        photoSelectOptions.MIMEType = picker.PhotoViewMIMETypes.IMAGE_TYPE; // 只选择图片类型

        const result = await photoViewPicker.select(photoSelectOptions);
        const photoUris = result?.photoUris ?? [];
        
        if (photoUris.length > 0) {
          const imageUri = photoUris[0] ?? '';
          if (imageUri) {
            console.info('[PublishPage] ✅ 选择的封面URI (PhotoViewPicker):', imageUri);
            this.coverPath = imageUri;
            this.errorMessage = '';
            return;
          } else {
            console.warn('[PublishPage] 图片URI为空');
          }
        } else {
          console.info('[PublishPage] 用户取消选择封面 (PhotoViewPicker)');
          return;
        }
      } catch (photoError) {
        console.warn('[PublishPage] PhotoViewPicker 失败，尝试 DocumentViewPicker:', photoError);
      }
      
      // 如果 PhotoViewPicker 失败，尝试使用 DocumentViewPicker 作为备选
      const documentViewPicker = new picker.DocumentViewPicker();
      const documentSelectOptions = new picker.DocumentSelectOptions();
      documentSelectOptions.maxSelectNumber = 1;
      documentSelectOptions.fileSuffixFilters = ['.jpg', '.jpeg', '.png', '.webp', '.gif'];
      
      const result = await documentViewPicker.select(documentSelectOptions);
      if (result && result.length > 0) {
        const fileUri = result[0];
        if (fileUri) {
          console.info('[PublishPage] ✅ 选择的封面URI (DocumentViewPicker):', fileUri);
          this.coverPath = fileUri;
          this.errorMessage = '';
        } else {
          console.warn('[PublishPage] 图片URI为空');
          this.errorMessage = '选择的文件无效，请重试';
        }
      } else {
        console.info('[PublishPage] 用户取消选择封面 (DocumentViewPicker)');
      }
    } catch (error) {
      console.error('[PublishPage] ❌ 选择封面失败:', error);
      let errorMsg = '选择封面失败，请重试';
      if (error && typeof error === 'object') {
        const errorObj = error as Record<string, Object>;
        if (errorObj['message']) {
          errorMsg = String(errorObj['message']);
        }
      } else if (typeof error === 'string') {
        errorMsg = error;
      } else if (error instanceof Error) {
        errorMsg = error.message;
      }
      this.errorMessage = errorMsg;
    }
  }

  // 获取文件访问帮助类（异步方式，避免命名空间问题）
  private async getFileAccessHelper(): Promise<Record<string, Object> | null> {
    try {
      // 动态导入fileAccess模块
      const fileAccessModule = await import('@ohos.file.fileAccess');
      if (fileAccessModule && typeof fileAccessModule === 'object') {
        const moduleObj = fileAccessModule as Record<string, Object>;
        if (moduleObj['default'] && typeof moduleObj['default'] === 'object') {
          const defaultObj = moduleObj['default'] as Record<string, Object>;
          if (typeof defaultObj['createFileAccessHelper'] === 'function') {
            return defaultObj['createFileAccessHelper']() as Record<string, Object>;
          }
        }
      }
      return null;
    } catch (error) {
      console.error('[PublishPage] 获取fileAccessHelper失败:', error);
      return null;
    }
  }

  // 处理发布
  async handlePublish() {
    if (!this.canPublish() || this.isUploading) {
      return;
    }

    this.isUploading = true;
    this.uploadProgress = 0;
    this.errorMessage = '';

    try {
      console.info('[PublishPage] 开始发布视频');
      console.info('[PublishPage] 视频路径:', this.videoPath);
      console.info('[PublishPage] 标题:', this.videoTitle);
      console.info('[PublishPage] 描述:', this.videoDesc);

      // 获取用户信息
      const userInfo = await StorageUtil.get<Record<string, Object>>('userInfo');
      if (!userInfo) {
        throw new Error('请先登录');
      }

      // 步骤1: 上传封面（可选，参考头像上传逻辑）
      let coverUrlFull = '';
      if (this.coverPath) {
        try {
          this.uploadProgress = 5;
          console.info('[PublishPage] 步骤1: 开始上传封面...');
          console.info('[PublishPage] 封面路径:', this.coverPath);
          
          const coverUploadResp = await VideoService.uploadCover(this.coverPath);
          
          console.info('[PublishPage] 封面上传响应:', {
            code: coverUploadResp.code,
            message: coverUploadResp.message,
            hasData: !!coverUploadResp.data
          });
          
          if (coverUploadResp.code === 200 && coverUploadResp.data) {
            const coverUrl = coverUploadResp.data.coverUrl;
            if (coverUrl && coverUrl.length > 0) {
              // 如果已经是完整URL，直接使用；否则拼接BASE_URL
              coverUrlFull = coverUrl.startsWith('http') ? coverUrl : `${BASE_URL}${coverUrl}`;
              console.info('[PublishPage] ✅ 封面上传成功:', coverUrlFull);
              this.uploadProgress = 15;
            } else {
              console.warn('[PublishPage] ⚠️ 封面上传返回的URL为空');
            }
          } else {
            console.warn('[PublishPage] ⚠️ 封面上传失败，继续无封面:', coverUploadResp.message);
            // 不抛出错误，允许无封面继续发布
          }
        } catch (e) {
          const err = e as Error;
          console.error('[PublishPage] ❌ 封面上传异常，继续无封面:', err);
          console.error('[PublishPage] 错误详情:', err.message, err.stack);
          // 不抛出错误，允许无封面继续发布
        }
      } else {
        console.info('[PublishPage] 未选择封面，跳过封面上传');
      }

      // 步骤2: 上传视频文件
      console.info('[PublishPage] 步骤1: 上传视频文件...');
      console.info('[PublishPage] 视频路径:', this.videoPath);
      
      // 直接使用原始 URI 进行上传（file:// / content:// / 绝对路径均原样传递）
      const uploadPath = this.videoPath;
      console.info('[PublishPage] 准备上传的路径(原始):', uploadPath);
      
      this.uploadProgress = 10;
      
      // 使用原始 URI 上传（内部会自行做路径兜底）
      const uploadResponse = await VideoService.uploadVideo(uploadPath);
      
      if (uploadResponse.code !== 200 || !uploadResponse.data) {
        throw new Error(uploadResponse.message || '视频上传失败');
      }

      console.info('[PublishPage] 视频上传成功:', uploadResponse.data.videoUrl);
      this.uploadProgress = 70;

      // 步骤2: 保存视频信息到数据库
      console.info('[PublishPage] 步骤2: 保存视频信息到数据库...');
      this.uploadProgress = 80;

      const videoUrl = uploadResponse.data.videoUrl;
      const coverUrlFromUpload = uploadResponse.data.coverUrl || '';
      console.info('[PublishPage] 上传返回的视频URL:', videoUrl);
      console.info('[PublishPage] 上传返回的封面URL (自动生成):', coverUrlFromUpload);
      console.info('[PublishPage] 用户上传的封面URL:', coverUrlFull);
      
      // 处理封面URL：只保存用户主动上传的封面，不保存自动生成的封面
      // 明确规则：如果用户没有上传封面，coverUrlToSave 应该为空字符串（不存储到数据库）
      // 前端会使用默认封面显示
      let coverUrlToSave = '';
      
      // 优先使用用户主动上传的封面
      if (coverUrlFull && coverUrlFull.length > 0) {
        // 用户主动上传的封面（需要提取相对路径）
        coverUrlToSave = coverUrlFull.startsWith('http') 
          ? coverUrlFull.replace(BASE_URL, '') // 提取相对路径
          : coverUrlFull; // 已经是相对路径，直接使用
        console.info('[PublishPage] ✅ 使用用户上传的封面:', coverUrlToSave);
      } else {
        // 用户没有上传封面，不保存coverUrl（使用默认封面）
        console.info('[PublishPage] ℹ️ 用户未上传封面，不保存coverUrl到数据库（使用默认封面）');
        coverUrlToSave = ''; // 明确设置为空字符串
      }
      
      // 注意：不保存自动生成的封面（coverUrlFromUpload），因为：
      // 1. 用户没有主动选择封面
      // 2. 自动生成的封面可能失败或文件不存在
      // 3. 前端会使用默认封面显示
      
      // 处理视频URL：数据库应该存储相对路径
      const videoUrlToSave = videoUrl.startsWith('http') 
        ? videoUrl.replace(BASE_URL, '') // 如果是完整URL，提取相对路径
        : videoUrl; // 已经是相对路径，直接使用
      
      console.info('[PublishPage] 准备保存到数据库:');
      console.info('[PublishPage]   - 标题:', this.videoTitle || '无标题');
      console.info('[PublishPage]   - 视频URL (相对路径):', videoUrlToSave);
      console.info('[PublishPage]   - 封面URL (相对路径):', coverUrlToSave);

      const createResponse = await VideoService.createVideo({
        title: this.videoTitle || '无标题',
        videoUrl: videoUrlToSave,  // 存储相对路径
        coverUrl: coverUrlToSave,  // 存储相对路径
        duration: 0, // 需要获取视频时长
        tags: [],
        description: this.videoDesc
      });
      
      console.info('[PublishPage] 数据库保存响应:', createResponse);

      this.uploadProgress = 100;

      if (createResponse.code === 200) {
        console.info('[PublishPage] ✅ 发布成功');
        
        // 通知我的作品页刷新（使用 AppStorage 触发刷新）
        try {
          const refreshTick = Date.now();
          // HarmonyOS 中 AppStorage 为全局对象，无需导入
          if (typeof AppStorage !== 'undefined' && AppStorage !== null) {
            AppStorage.set('worksRefreshTick', refreshTick);
            console.info('[PublishPage] ✅ 已设置刷新信号 worksRefreshTick:', refreshTick);
          } else {
            console.warn('[PublishPage] ⚠️ AppStorage 不可用，无法设置刷新信号');
          }
        } catch (e) {
          console.warn('[PublishPage] ⚠️ 无法设置 worksRefreshTick:', e);
        }
        
        // 发布成功后返回上一页（通常是 MinePage）
        // 延迟返回，确保刷新信号已设置
        setTimeout(() => {
          router.back();
        }, 300);
      } else {
        throw new Error(createResponse.message || '发布失败');
      }
    } catch (error) {
      console.error('[PublishPage] 发布失败:', error);
      
      // 处理错误信息
      let errorMsg = '发布失败，请重试';
      if (error && typeof error === 'object') {
        const errorObj = error as Record<string, Object>;
        if (errorObj['message']) {
          errorMsg = String(errorObj['message']);
        }
      } else if (typeof error === 'string') {
        errorMsg = error;
      } else if (error instanceof Error) {
        errorMsg = error.message;
      }
      
      this.errorMessage = errorMsg;
    } finally {
      this.isUploading = false;
    }
  }

  /**
   * 验证视频文件并检查是否需要压缩
   */
  async validateAndCheckCompression() {
    if (!this.videoPath) {
      return;
    }
    
    try {
      console.info('[PublishPage] 开始验证视频文件...');
      const validation = await validateVideoFile(this.videoPath);
      
      this.videoFileSize = validation.fileSizeMB;
      
      if (!validation.valid) {
        this.errorMessage = validation.message;
        this.compressionSuggestion = '';
        return;
      }
      
      if (validation.needsCompress) {
        // 需要压缩，显示建议
        const suggestion = await getCompressionSuggestion(this.videoPath);
        this.compressionSuggestion = suggestion;
        console.warn('[PublishPage] ⚠️ 视频文件需要压缩:', suggestion);
      } else {
        // 不需要压缩
        this.compressionSuggestion = '';
        this.errorMessage = '';
        console.info('[PublishPage] ✅ 视频文件大小合适');
      }
    } catch (error) {
      const err = error as Error;
      console.error('[PublishPage] 验证视频文件失败:', err);
      this.compressionSuggestion = '';
    }
  }
}
