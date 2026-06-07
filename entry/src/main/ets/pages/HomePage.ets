/**
 * HomePage.ets
 * 
 * 抖音风格短视频首页（2025最新版）
 * - 透明沉浸式顶部栏
 * - 全屏视频流（Swiper + LazyForEach + 预加载）
 * - 全局底部导航栏（AppBottomNavBar）
 * 
 * HarmonyOS NEXT API 12 + Stage模型
 */

import { VideoCard, VideoData } from '../components/VideoCard'
import { AppBottomNavBar } from '../components/AppBottomNavBar'
import { getStatusBarHeight } from '../common/utils/window'
import { VideoService } from '../services/ApiService'
import { Video } from '../model/Video'
import { CommentService } from '../services/ApiService'
import { Comment } from '../model/Comment'
import { User } from '../model/User'
import router from '@ohos.router'
import { breakpointData } from '../common/utils/breakpoint'

// 视频列表响应类型（避免使用 any）
interface VideoListResponse {
  code: number
  message: string
  data: Video[]
}

// 视频项接口（兼容原有VideoCard组件，保留用于向后兼容）
export interface VideoItem {
  id: number
  url: string | Resource          // 支持 $r('app.media.xxx') Resource 或网络地址字符串
  avatar: Resource
  nickname: string
  desc: string
  music: string
  likes: string
  comments: string
  shares: string
  isLiked: boolean
  // 可选：作者ID和关注状态（用于视频覆盖层的关注/取关）
  authorId?: string | number
  isFollowing?: boolean
}

@Entry
@Component
struct HomePage {
  @State activeIndex: number = 0  // 当前激活的视频索引（使用 @State 因为 HomePage 是 @Component）
  @State videoList: VideoData[] = []  // 使用新的 VideoData 类
  @State loading: boolean = false
  @State selectedTab: string = '推荐'  // 默认选中"推荐"
  @StorageLink('videoFinishedId') videoFinishedId: number = 0  // 监听视频结束事件
  @State @Watch('onVideoFinishedChange') private localVideoFinishedId: number = 0  // 本地状态，用于 @Watch 监听
  @State openCommentSheet: boolean = false  // 评论半模态显示状态
  @State commentList: Comment[] = []  // 评论列表
  @State commentLoading: boolean = false  // 评论加载状态
  @State commentInputText: string = ''  // 评论输入文本
  @State commentShowInput: boolean = false  // 是否显示输入框
  @State commentReplyingTo: Comment | null = null  // 正在回复的评论
  @State currentUser: User | null = null  // 当前用户
  private tabs: string[] = ['直播', '精选', '佛山', '团购', '关注', '推荐', '热点', '娱乐']
  private swiperController: SwiperController = new SwiperController()
  private lastVideoFinishedId: number = 0  // 记录上一次的视频结束ID，避免重复触发
  private currentVideoId: string = ''  // 当前视频ID
  private commentPage: number = 1  // 评论分页
  private commentPageSize: number = 20  // 评论每页数量
  private commentHasMore: boolean = true  // 是否还有更多评论

  // 监听 videoFinishedId 变化
  onVideoFinishedChange() {
    console.info(`[HomePage] 🔔 localVideoFinishedId changed: ${this.localVideoFinishedId}, last=${this.lastVideoFinishedId}, activeIndex=${this.activeIndex}`)
    // 检查是否有新的视频结束事件
    if (this.localVideoFinishedId > 0 && this.localVideoFinishedId !== this.lastVideoFinishedId) {
      this.lastVideoFinishedId = this.localVideoFinishedId
      // 找到对应的视频索引
      const videoIndex = this.videoList.findIndex(item => item.id === this.localVideoFinishedId)
      console.info(`[HomePage] 🔍 Found video index: ${videoIndex} for videoId=${this.localVideoFinishedId}, activeIndex=${this.activeIndex}`)
      
      // 验证：确保找到的索引和当前索引一致
      if (videoIndex !== this.activeIndex) {
        console.warn(`[HomePage] ⚠️ Index mismatch: found=${videoIndex}, current=${this.activeIndex}, using activeIndex`)
        // 使用当前索引而不是查找的索引
        this.playNextVideo(this.activeIndex)
      } else if (videoIndex >= 0) {
        console.info(`[HomePage] 🎯 收到视频结束事件: videoId=${this.localVideoFinishedId}, index=${videoIndex}`)
        this.playNextVideo(videoIndex)
      } else {
        console.warn(`[HomePage] ⚠️ 未找到视频: videoId=${this.localVideoFinishedId}, using activeIndex=${this.activeIndex}`)
        // 如果找不到，使用当前索引
        this.playNextVideo(this.activeIndex)
      }
    }
  }

  aboutToAppear() {
    console.info('[HomePage] aboutToAppear: 页面初始化')
    // 检查是否有传入的tab参数（从其他页面返回时）
    const params = router.getParams() as Record<string, Object> | undefined
    if (params && params['tab']) {
      const tabParam = String(params['tab'])
      // 根据参数设置选中的标签
      if (this.tabs.includes(tabParam)) {
        this.selectedTab = tabParam
      }
    }
    
    // 获取当前用户信息
    const userInfo: ESObject | undefined = AppStorage.get('userInfo')
    if (userInfo && typeof userInfo === 'object') {
      this.currentUser = userInfo as User
    }
    
    // 如果是推荐标签，从后端加载视频数据
    if (this.selectedTab === '推荐') {
      console.info('[HomePage] 推荐标签，从后端加载视频数据')
      this.loadVideos()
    }
  }

  // 同步 AppStorage 的值到本地状态（用于触发 @Watch）
  aboutToUpdate() {
    // 当 AppStorage 的 videoFinishedId 变化时，同步到本地状态
    // 注意：必须检查是否真的变化了，避免重复触发
    if (this.videoFinishedId !== this.localVideoFinishedId) {
      if (this.videoFinishedId > 0) {
        console.info(`[HomePage] 🔄 Syncing videoFinishedId: AppStorage=${this.videoFinishedId}, local=${this.localVideoFinishedId}`)
        this.localVideoFinishedId = this.videoFinishedId
      } else if (this.localVideoFinishedId > 0) {
        // 如果 AppStorage 被重置为 0，也同步本地状态
        console.info(`[HomePage] 🔄 Resetting localVideoFinishedId: ${this.localVideoFinishedId} -> 0`)
        this.localVideoFinishedId = 0
      }
    }
  }

  build() {
    Column() {
      // ==================== 视频流区域（使用 layoutWeight 占满剩余空间） ====================
      Stack() {
        if (this.loading && this.videoList.length === 0) {
          // 加载中
          Column() {
            LoadingProgress()
              .width(50)
              .height(50)
              .color('#FF0050')
            Text('加载中...')
              .fontSize(14)
              .fontColor('#999999')
              .margin({ top: 16 })
          }
          .width('100%')
          .height('100%')
          .justifyContent(FlexAlign.Center)
        } else if (this.videoList.length === 0) {
          // 空状态：如果 videoList 为空，自动加载本地资源
          Column() {
            if (this.selectedTab === '推荐') {
              // 推荐标签：如果为空，自动加载本地资源
              Text('加载中...')
                .fontSize(16)
                .fontColor('#999999')
                .onAppear(() => {
                  // 当空状态显示时，如果还是空的，从后端加载视频数据
                  if (this.videoList.length === 0) {
                    console.info('[HomePage] 空状态检测到，从后端加载视频数据')
                    this.loadVideos()
                  }
                })
            }
            // 其他标签显示空的黑页面（不显示任何内容）
          }
          .width('100%')
          .height('100%')
          .justifyContent(FlexAlign.Center)
          .backgroundColor('#000000')  // 黑色背景
        } else if (this.videoList.length > 0) {
          // 只有在 videoList 有数据时才渲染 Swiper
          Swiper(this.swiperController) {
            ForEach(this.videoList, (item: VideoData, index: number) => {
              VideoCard({
                item: item,
                playing: this.activeIndex === index && !this.openCommentSheet,  // 打开评论时暂停视频
                openCommentSheet: this.openCommentSheet,
                onCommentClick: () => {
                  if (breakpointData.deviceType === 'sm') {
                    this.currentVideoId = String(item.id)
                    // 重置评论状态
                    this.commentList = []
                    this.commentPage = 1
                    this.commentHasMore = true
                    this.commentInputText = ''
                    this.commentShowInput = false
                    this.commentReplyingTo = null
                    // 打开Sheet
                    this.openCommentSheet = true
                    // 加载评论列表
                    this.loadComments()
                  } else {
                    // TODO 其他设备
                  }
                }
              })
            }, (item: VideoData) => `${item.id}`)
          }
          .index($$this.activeIndex)  // 双向绑定 activeIndex，确保 Swiper 同步
          .vertical(true)
          .cachedCount(1)  // 预加载上下各1个
          .itemSpace(0)
          .indicator(false)
          .loop(false)
          .width('100%')
          .height('100%')  // 关键：占满 Stack
          .backgroundColor('#000000')  // 黑色背景
          .onChange((idx: number) => {
            this.handleSwiperChange(idx)
          })
        }

        // ==================== 透明沉浸式顶部栏 ====================
        this.buildTopBar()
      }
      .width('100%')
      .layoutWeight(1)  // 使用 layoutWeight 占满剩余空间，为底部导航栏留出空间

      // ==================== 全局底部导航栏（固定在最下面） ====================
      AppBottomNavBar({ currentTab: 'home' })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#000000')  // 黑色背景
    .bindSheet($$this.openCommentSheet, this.CommentPanel(), {
      title: {
        title: `评论(${this.videoList[this.activeIndex]?.commentCount || 0})`
      },
      height: '65%',
      dragBar: true,
      showClose: true
    })
  }

  /**
   * 播放下一个视频（当视频播放结束时自动调用）
   */
  private playNextVideo(currentIndex: number) {
    console.info(`[HomePage] 🎯 Playing next video, current=${currentIndex}, total=${this.videoList.length}`)
    
    // 验证当前索引是否有效
    if (currentIndex < 0 || currentIndex >= this.videoList.length) {
      console.warn(`[HomePage] ⚠️ Invalid currentIndex: ${currentIndex}, videoList.length=${this.videoList.length}`)
      return
    }
    
    const nextIndex = currentIndex + 1
    if (nextIndex >= this.videoList.length) {
      console.info(`[HomePage] 🏁 Reached end of list, staying at current video`)
      // 如果已经是最后一个视频，不切换
      return
    }
    
    // 验证下一个索引对应的视频
    const nextVideo = this.videoList[nextIndex]
    console.info(`[HomePage] 🔍 Next video: id=${nextVideo?.id}, index=${nextIndex}`)
    
    // 切换到下一个视频
    console.info(`[HomePage] ▶️ Switching to next video: index=${nextIndex}, videoId=${nextVideo?.id}`)
    
    // 更新 activeIndex，触发 playing prop 变化
    // 上一个视频的 playing 会变为 false，自动暂停
    // 新视频的 playing 会变为 true，自动播放
    // Swiper 的 index 属性是双向绑定的，直接更新 activeIndex 即可同步
    this.activeIndex = nextIndex
    console.info(`[HomePage] 📝 Updated activeIndex to ${this.activeIndex}, expected videoId=${nextVideo?.id}`)
  }

  /**
   * 处理 Swiper 切换事件
   */
  private handleSwiperChange(idx: number) {
    console.info(`[HomePage] 🔄 Swiper changed to index: ${idx}, activeIndex=${this.activeIndex}`)
    
    // 当 Swiper 切换时，立即更新 activeIndex
    // 这样 playing prop 会正确更新，触发视频播放控制
    if (idx !== this.activeIndex) {
      const oldIndex = this.activeIndex
      const oldVideo = oldIndex >= 0 && oldIndex < this.videoList.length ? this.videoList[oldIndex] : null
      const newVideo = idx >= 0 && idx < this.videoList.length ? this.videoList[idx] : null
      
      console.info(`[HomePage] 📝 Updating activeIndex: ${oldIndex} -> ${idx}`)
      console.info(`[HomePage] 🛑 Stopping video: id=${oldVideo?.id}, index=${oldIndex}`)
      console.info(`[HomePage] 🎬 Starting video: id=${newVideo?.id}, index=${idx}`)
      
      // 更新 activeIndex，触发 playing prop 变化
      this.activeIndex = idx
      console.info(`[HomePage] ✅ activeIndex synchronized to ${this.activeIndex}`)
      
      // 验证切换后的视频
      if (newVideo) {
        console.info(`[HomePage] 🎬 Switched to video: id=${newVideo.id}, index=${idx}`)
      }
    }
  }

  /**
   * 处理标签点击
   */
  handleTabClick(tab: string) {
    console.info(`[HomePage] Tab clicked: ${tab}`)
    
    // 团购标签跳转到商城页面
    if (tab === '团购') {
      router.pushUrl({ url: 'pages/ShopPage' }).catch((err: Error) => {
        console.error('[HomePage] Failed to navigate to ShopPage:', err)
      })
      return
    }
    
    // 其他标签在当前页面切换，不进行路由跳转
    if (this.selectedTab !== tab) {
      this.selectedTab = tab
      // 切换标签时重置视频索引
      this.activeIndex = 0
      // 加载对应标签的内容
      this.loadVideos()
    }
  }

  /**
   * 构建透明顶部栏
   */
  @Builder buildTopBar() {
    Column() {
      // 状态栏占位
      Blank()
        .height(getStatusBarHeight())
        .width('100%')

      Row() {
        // 左侧菜单图标
        Image($r('app.media.ic_menu'))
          .width(28)
          .height(28)
          .margin({ left: 12 })
          .onClick(() => {
            console.info('[HomePage] Menu clicked')
          })

        // Tabs（横向可滚动，只显示部分标签）
        Scroll() {
          Row() {
            ForEach(this.tabs, (tab: string, index: number) => {
              if (tab === this.selectedTab) {
                // 选中的标签（包括佛山）：白底高亮+加粗
                Text(tab)
                  .fontSize(16)
                  .fontColor('#000000')
                  .fontWeight(FontWeight.Bold)
                  .padding({ left: 12, right: 12, top: 4, bottom: 4 })
                  .backgroundColor('#FFFFFF')
                  .borderRadius(14)
                  .margin({ left: 12 })
                  .onClick(() => {
                    this.handleTabClick(tab)
                  })
              } else {
                
                Text(tab)
                  .fontSize(16)
                  .fontColor('#FFFFFF')
                  .fontWeight(FontWeight.Normal)
                  .margin({ left: 12 })
                  .onClick(() => {
                    this.handleTabClick(tab)
                  })
              }
            })
          }
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .layoutWeight(1)

        // 右侧搜索
        Image($r('app.media.ic_search'))
          .width(26)
          .height(26)
          .margin({ right: 12 })
          .onClick(() => {
            router.pushUrl({ url: 'pages/DiscoverPage' }).catch((err: Error) => {
              console.error('[HomePage] Failed to navigate to DiscoverPage:', err)
            })
          })
      }
      .height(48)
      .width('100%')
      .backgroundColor('#00000000')  // 透明背景
      .justifyContent(FlexAlign.SpaceBetween)
      .alignItems(VerticalAlign.Center)
    }
    .position({ x: 0, y: 0 })
    .zIndex(10)
    .backgroundColor('#00000000')  // 透明背景
  }

  /**
   * 加载视频列表
   * 测试模式：使用本地 @media 资源
   * 生产模式：从 videos 表加载（注释掉测试代码，取消注释生产代码）
   */
  async loadVideos() {
    if (this.loading) {
      console.info('[HomePage] 正在加载中，跳过重复请求');
      return;
    }
    
    console.info('[HomePage] 开始加载视频列表...');
    this.loading = true;
    try {
      // 根据标签加载不同来源的视频
      let response: VideoListResponse | null = null;
      if (this.selectedTab === '推荐') {
        console.info('[HomePage] 📡 从 videos 表加载推荐视频列表...');
        response = await VideoService.getVideoList({ page: 1, pageSize: 20 });
      } else if (this.selectedTab === '关注') {
        console.info('[HomePage] 📡 加载关注用户的视频列表...');
        response = await VideoService.getFollowingVideos({ page: 1, pageSize: 20 });
      } else {
        console.info(`[HomePage] 切换到标签: ${this.selectedTab}，暂时无数据`);
        this.videoList = [];
        this.loading = false;
        return;
      }

      if (response && response.code === 200 && response.data && response.data.length > 0) {
        console.info(`[HomePage] ✅ 成功加载 ${response.data.length} 个视频 (tab=${this.selectedTab})`);
        this.videoList = response.data.map((video: Video, index: number): VideoData => {
          // 处理视频 URL（如果是相对路径，需要加上 BASE_URL）
          let videoUrl: string | Resource = video.videoUrl || '';
          if (typeof videoUrl === 'string' && videoUrl && videoUrl.startsWith('/') && !videoUrl.startsWith('//')) {
            const BASE_URL = 'http://10.142.195.116:3000';
            videoUrl = `${BASE_URL}${videoUrl}`;
          }
          
          // 处理头像 URL（支持网络头像）
          let avatar: string | Resource = $r('app.media.avatar_default');
          if (video.author?.avatar) {
            const avatarUrl = video.author.avatar;
            if (avatarUrl.startsWith('http://') || avatarUrl.startsWith('https://')) {
              avatar = avatarUrl;
            } else if (avatarUrl.startsWith('/')) {
              const BASE_URL = 'http://10.142.195.116:3000';
              avatar = `${BASE_URL}${avatarUrl}`;
            } else {
              avatar = $r('app.media.avatar_default');
            }
          }
          
          return new VideoData({
            id: parseInt(video.id) || index + 1,
            title: video.title || '',
            src: videoUrl || '',
            avatar: avatar,
            likeCount: video.likeCount || 0,
            isLike: video.isLiked || false,
            commentCount: video.commentCount || 0,
            sharedCount: video.shareCount || 0,
            authorId: video.author?.id,
            nickname: video.author?.nickname || '用户',
            isFollowing: video.author?.isFollowing || false
          });
        });
      } else {
        const msg = response ? `${response.code}:${response.message}` : 'no response';
        console.info(`[HomePage] ⚠️ ${this.selectedTab} 暂无数据，原因: ${msg}`);
        this.videoList = [];
      }
    } catch (error) {
      const err = error as Error
      console.error('[HomePage] Load videos error:', err);
      console.error('[HomePage] Error details:', err.message);
      // 测试模式：即使出错也使用本地数据
      if (this.selectedTab === '推荐') {
        console.info('[HomePage] 出错，尝试使用本地测试数据作为 fallback');
        try {
          this.videoList = this.getMockData();
          console.info('[HomePage] ✅ Fallback 成功，加载了本地测试数据');
        } catch (fallbackError) {
          const fallbackErr = fallbackError as Error
          console.error('[HomePage] ❌ Fallback 也失败:', fallbackErr);
          this.videoList = [];
        }
      } else {
        this.videoList = [];
      }
    } finally {
      this.loading = false;
      console.info('[HomePage] 视频加载完成，当前视频数量:', this.videoList.length);
    }
  }

  /**
   * 获取本地测试数据（作为fallback）
   */
  getMockData(): VideoData[] {
    return [
      new VideoData({
        id: 1,
        title: 'deom1',
        src: $r('app.media.video1'),
        avatar: $r('app.media.avatar_default'),
        likeCount: 1743,
        isLike: false,
        commentCount: 59,
        sharedCount: 109
      }),
      new VideoData({
        id: 2,
        title: 'deom2',
        src: $r('app.media.video2'),
        avatar: $r('app.media.avatar_default'),
        likeCount: 8923,
        isLike: false,
        commentCount: 238,
        sharedCount: 567
      }),
      new VideoData({
        id: 3,
        title: 'deom3',
        src: $r('app.media.video3'),
        avatar: $r('app.media.avatar_default'),
        likeCount: 567,
        isLike: false,
        commentCount: 89,
        sharedCount: 12
      }),
      new VideoData({
        id: 4,
        title: 'deom4',
        src: $r('app.media.video4'),
        avatar: $r('app.media.avatar_default'),
        likeCount: 12843,
        isLike: true,
        commentCount: 892,
        sharedCount: 3456
      }),
      new VideoData({
        id: 5,
        title: 'deom5',
        src: $r('app.media.video5'),
        avatar: $r('app.media.avatar_default'),
        likeCount: 9876,
        isLike: false,
        commentCount: 456,
        sharedCount: 1234
      })
    ];
  }

  /**
   * 加载评论列表
   */
  private async loadComments(reset: boolean = false) {
    if (!this.currentVideoId) {
      return
    }
    // 如果是重置刷新，重置分页状态
    if (reset) {
      this.commentPage = 1
      this.commentHasMore = true
      this.commentList = []
    }
    // 正在加载或没有更多时跳过（重置刷新除外）
    if (this.commentLoading || (!this.commentHasMore && !reset)) {
      return
    }
    
    this.commentLoading = true
    try {
      const response = await CommentService.getComments(this.currentVideoId, {
        page: this.commentPage,
        pageSize: this.commentPageSize
      })
      
      if (response.code === 200 && response.data) {
        if (this.commentPage === 1) {
          this.commentList = response.data
        } else {
          this.commentList = [...this.commentList, ...response.data]
        }
        
        // 判断是否还有更多
        this.commentHasMore = response.data.length === this.commentPageSize
        this.commentPage++
      }
    } catch (error) {
      console.error('[HomePage] 加载评论失败:', error)
    } finally {
      this.commentLoading = false
    }
  }

  /**
   * 发布评论
   */
  private async submitComment() {
    if (!this.commentInputText.trim() || !this.currentUser || !this.currentVideoId) {
      return
    }
    
    try {
      const response = await CommentService.createComment({
        videoId: this.currentVideoId,
        content: this.commentInputText.trim(),
        parentId: this.commentReplyingTo?.id
      })
      
      if (response.code === 200) {
        // 清空输入框
        this.commentInputText = ''
        this.commentReplyingTo = null
        this.commentShowInput = false
        
        // 重新加载评论列表
        this.commentPage = 1
        this.commentHasMore = true
        await this.loadComments(true)
        
        // 更新视频评论数
        const currentVideo = this.videoList[this.activeIndex]
        if (currentVideo) {
          currentVideo.commentCount++
        }
      }
    } catch (error) {
      console.error('[HomePage] 发布评论失败:', error)
    }
  }

  /**
   * 点赞/取消点赞评论
   */
  private async handleLikeComment(comment: Comment) {
    if (!this.currentUser) {
      return
    }
    
    // 乐观更新：立即更新UI
    const index = this.commentList.findIndex(c => c.id === comment.id)
    if (index === -1) {
      return
    }
    
    const wasLiked = this.commentList[index].isLiked
    const oldCount = this.commentList[index].likeCount
    
    // 立即更新UI
    this.commentList[index].isLiked = !wasLiked
    this.commentList[index].likeCount = wasLiked ? Math.max(0, oldCount - 1) : oldCount + 1
    
    // 创建新数组触发UI更新
    this.commentList = [...this.commentList]
    
    try {
      const response = await CommentService.likeComment(comment.id)
      
      if (response.code === 200 && response.data) {
        // 使用后端返回的数据更新状态（确保数据一致性）
        const newIndex = this.commentList.findIndex(c => c.id === comment.id)
        if (newIndex !== -1) {
          this.commentList[newIndex].isLiked = response.data.liked
          // 如果后端返回了最新的点赞数，使用后端数据
          if (response.data.likeCount !== undefined) {
            this.commentList[newIndex].likeCount = response.data.likeCount
          }
          // 创建新数组触发UI更新
          this.commentList = [...this.commentList]
        }
        // 成功后刷新评论列表，确保点赞数和回复数实时同步
        await this.loadComments(true)
      } else {
        // 失败时回滚乐观更新
        this.commentList[index].isLiked = wasLiked
        this.commentList[index].likeCount = oldCount
        this.commentList = [...this.commentList]
      }
    } catch (error) {
      console.error('[HomePage] 点赞评论失败:', error)
      // 异常时回滚乐观更新
      this.commentList[index].isLiked = wasLiked
      this.commentList[index].likeCount = oldCount
      this.commentList = [...this.commentList]
    }
  }

  /**
   * 开始回复评论
   */
  private startReply(comment: Comment) {
    if (!this.currentUser) {
      return
    }
    this.commentReplyingTo = comment
    this.commentShowInput = true
  }

  /**
   * 取消回复
   */
  private cancelReply() {
    this.commentReplyingTo = null
    this.commentInputText = ''
    this.commentShowInput = false
  }

  /**
   * 格式化时间
   */
  private formatTime(timestamp: number): string {
    const now = Date.now()
    const diff = now - timestamp
    
    if (diff < 60000) {
      return '刚刚'
    } else if (diff < 3600000) {
      return `${Math.floor(diff / 60000)}分钟前`
    } else if (diff < 86400000) {
      return `${Math.floor(diff / 3600000)}小时前`
    } else if (diff < 604800000) {
      return `${Math.floor(diff / 86400000)}天前`
    } else {
      const date = new Date(timestamp)
      return `${date.getMonth() + 1}-${date.getDate()}`
    }
  }

  /**
   * 获取完整头像URL
   */
  private getFullAvatarUrl(avatarUrl: string): string {
    if (!avatarUrl || avatarUrl.length === 0) {
      return ''
    }
    
    if (avatarUrl.startsWith('http://') || avatarUrl.startsWith('https://')) {
      return avatarUrl
    }
    
    if (avatarUrl.startsWith('/') && !avatarUrl.startsWith('//')) {
      const BASE_URL = 'http://10.142.195.116:3000'
      return `${BASE_URL}${avatarUrl}`
    }
    
    return avatarUrl
  }

  /**
   * 评论面板 Builder
   */
  @Builder
  CommentPanel() {
    Column() {
      // 评论列表
      if (this.commentList.length === 0 && !this.commentLoading) {
        Column() {
          Text('暂无评论')
            .fontSize(16)
            .fontColor('#999999')
            .margin({ top: 100 })
        }
        .width('100%')
        .layoutWeight(1)
      } else {
        List() {
          ForEach(this.commentList, (comment: Comment) => {
            ListItem() {
              this.buildCommentItem(comment)
            }
          }, (comment: Comment) => comment.id)
        }
        .width('100%')
        .layoutWeight(1)
        .divider({ strokeWidth: 0.5, color: '#333333', startMargin: 60, endMargin: 0 })
        .onReachEnd(() => {
          // 加载更多
          if (this.commentHasMore && !this.commentLoading) {
            this.loadComments()
          }
        })
      }

      // 输入框
      if (this.commentReplyingTo) {
        Row() {
          Text(`回复 ${this.commentReplyingTo.author.nickname}:`)
            .fontSize(13)
            .fontColor('#26D07C')
            .fontWeight(FontWeight.Medium)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          
          Blank()
          
          Image($r('sys.media.ohos_ic_public_close'))
            .width(18)
            .height(18)
            .fillColor('#999999')
            .onClick(() => {
              this.cancelReply()
            })
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 10, bottom: 6 })
        .backgroundColor('#F5F5F5')
        .borderRadius(8)
        .margin({ left: 0, right: 0, top: 0, bottom: 8 })
      }
      
      // 输入框
      Row() {
        TextInput({ placeholder: this.commentReplyingTo ? '回复评论...' : '说点什么...', text: this.commentInputText })
          .layoutWeight(1)
          .height(44)
          .backgroundColor('#F5F5F5')
          .borderRadius(22)
          .padding({ left: 16, right: 16 })
          .fontColor('#000000')
          .fontSize(14)
          .placeholderColor('#999999')
          .type(InputType.Normal)
          .enterKeyType(EnterKeyType.Send)
          .showPasswordIcon(false)
          .onChange((value: string) => {
            this.commentInputText = value
          })
          .onSubmit((enterKey: EnterKeyType) => {
            if (enterKey === EnterKeyType.Send && this.commentInputText.trim().length > 0) {
              this.submitComment()
            }
          })
        
        if (this.commentInputText.trim().length > 0) {
          Text('发布')
            .fontSize(14)
            .fontColor('#26D07C')
            .fontWeight(FontWeight.Medium)
            .padding({ left: 12, right: 12 })
            .onClick(() => {
              this.submitComment()
            })
        } else {
          // 右侧图标按钮
          Row({ space: 12 }) {
            Image($r('app.media.ic_menu'))
              .width(20)
              .height(20)
              .fillColor('#999999')
              .opacity(0.6)
            
            SymbolGlyph($r('sys.symbol.at'))
              .fontSize(18)
              .fontColor([Color.Gray])
              .opacity(0.6)
            
            SymbolGlyph($r('sys.symbol.face_smiling'))
              .fontSize(18)
              .fontColor([Color.Gray])
              .opacity(0.6)
          }
          .padding({ left: 8, right: 8 })
        }
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 8 })
      .backgroundColor('#FFFFFF')
    }
    .width('100%')
    .height('100%')
    .padding({ left: 0, right: 0, top: 0, bottom: 0 })
    .backgroundColor('#FFFFFF')
  }

  /**
   * 构建评论项
   */
  @Builder
  buildCommentItem(comment: Comment) {
    Row() {
      // 头像
      if (typeof comment.author.avatar === 'string') {
        Image(this.getFullAvatarUrl(comment.author.avatar))
          .width(40)
          .height(40)
          .borderRadius(20)
          .objectFit(ImageFit.Cover)
          .alt($r('app.media.avatar_default'))
      } else {
        Image(comment.author.avatar)
          .width(40)
          .height(40)
          .borderRadius(20)
          .objectFit(ImageFit.Cover)
      }
      
      // 评论内容
      Column({ space: 6 }) {
        Row() {
          Text(comment.author.nickname)
            .fontSize(15)
            .fontColor('#000000')
            .fontWeight(FontWeight.Medium)
          
          Text(this.formatTime(comment.createTime))
            .fontSize(12)
            .fontColor('#999999')
            .margin({ left: 8 })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
        
        Text(comment.content)
          .fontSize(15)
          .fontColor('#000000')
          .lineHeight(22)
          .maxLines(10)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .margin({ top: 6 })
        
        // 操作栏
        Row({ space: 24 }) {
          // 点赞
          Row({ space: 6 }) {
            if (comment.isLiked) {
              SymbolGlyph($r('sys.symbol.heart_fill'))
                .fontSize(18)
                .fontColor([Color.Red])
            } else {
              SymbolGlyph($r('sys.symbol.heart'))
                .fontSize(18)
                .fontColor([Color.Gray])
            }
            
            Text(comment.likeCount.toString())
              .fontSize(13)
              .fontColor(comment.isLiked ? '#FF3B6C' : '#999999')
              .fontWeight(FontWeight.Medium)
          }
          .padding({ left: 8, right: 8, top: 4, bottom: 4 })
          .borderRadius(16)
          .backgroundColor(comment.isLiked ? 'rgba(255, 59, 108, 0.1)' : 'transparent')
          .onClick(() => {
            this.handleLikeComment(comment)
          })
          
          // 回复
          Row({ space: 6 }) {
            SymbolGlyph($r('sys.symbol.message'))
              .fontSize(18)
              .fontColor([Color.Gray])
            
            if (comment.replyCount && comment.replyCount > 0) {
              Text(`${comment.replyCount}条回复`)
                .fontSize(13)
                .fontColor('#999999')
                .fontWeight(FontWeight.Medium)
            } else {
              Text('回复')
                .fontSize(13)
                .fontColor('#999999')
                .fontWeight(FontWeight.Medium)
            }
          }
          .padding({ left: 8, right: 8, top: 4, bottom: 4 })
          .borderRadius(16)
          .onClick(() => {
            this.startReply(comment)
          })
        }
        .width('100%')
        .margin({ top: 12 })
        
        // 显示部分回复（最多2条）
        if (comment.replies && comment.replies.length > 0) {
          Column({ space: 10 }) {
            ForEach(comment.replies.slice(0, 2), (reply: Comment) => {
              Row() {
                Text(reply.author.nickname)
                  .fontSize(13)
                  .fontColor('#26D07C')
                  .fontWeight(FontWeight.Medium)
                
                Text(`: ${reply.content}`)
                  .fontSize(13)
                  .fontColor('#000000')
                  .maxLines(2)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                  .layoutWeight(1)
              }
              .width('100%')
              .alignItems(VerticalAlign.Top)
              .padding({ top: 6, bottom: 6 })
            }, (reply: Comment) => reply.id)
            
            if (comment.replyCount && comment.replyCount > 2) {
              Text(`查看全部${comment.replyCount}条回复`)
                .fontSize(13)
                .fontColor('#26D07C')
                .fontWeight(FontWeight.Medium)
                .margin({ top: 4 })
                .padding({ top: 4, bottom: 4 })
                .onClick(() => {
                  // TODO: 展开所有回复
                })
            }
          }
          .width('100%')
          .padding({ left: 12, right: 12, top: 10, bottom: 10 })
          .backgroundColor('#F5F5F5')
          .borderRadius(8)
          .margin({ top: 10 })
          .border({ width: 1, color: '#E5E5E5' })
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
      .margin({ left: 12 })
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 16, bottom: 16 })
    .alignItems(VerticalAlign.Top)
    .backgroundColor('#FFFFFF')
  }
}

