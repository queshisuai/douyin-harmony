/**
 * VideoCard.ets
 * 
 * 视频卡片组件（重构版）
 * - 使用 @ComponentV2 和 @Monitor 新语法
 * - 单一视频框架，根据 playing 状态自动播放/暂停
 * - 双击显示大爱心动画（使用 HeartAnimation 组件）
 * - 视频覆盖层（使用 VideoOverlay 组件，包含右侧操作栏和底部信息区）
 * 
 * HarmonyOS NEXT API 12 + Stage模型
 */

import { HeartAnimation } from './HeartAnimation'
import { User } from '../model/User'
import { StorageUtil } from '../common/utils/storage'
import { FollowBus, FollowChange } from '../common/utils/followBus'

// API 响应类型定义
interface ApiResponse<T> {
  code: number
  message: string
  data: T
}

interface LikeVideoResponse {
  liked: boolean
  likeCount?: number
}

interface FollowUserResponse {
  following: boolean
}

// 视频数据类
@ObservedV2
export class VideoData {
  id: number
  title: string
  src: string | Resource  // 支持 Resource 或字符串路径（网络 URL）
  avatar: string | Resource  // 支持网络头像 URL 或 Resource
  likeCount: number
  isLike: boolean
  commentCount: number
  sharedCount: number
  authorId?: string  // 作者ID，用于点赞等操作
  nickname?: string  // 作者昵称
  isFollowing?: boolean  // 是否已关注该用户

  constructor(data: ESObject) {
    this.id = data.id
    this.title = data.title
    this.src = data.src
    this.avatar = data.avatar || $r('app.media.avatar_default')
    this.likeCount = data.likeCount || 0
    this.isLike = data.isLike || false
    this.commentCount = data.commentCount || 0
    this.sharedCount = data.sharedCount || 0
    this.authorId = data.authorId
    this.nickname = data.nickname
    this.isFollowing = data.isFollowing || false
  }
}

@ComponentV2
export struct VideoCard {
  @Param @Require item: VideoData
  @Param @Require playing: boolean  // 是否正在播放
  @Param openCommentSheet: boolean = false  // 评论半模态显示状态
  @Event onCommentClick: () => void  // 评论点击事件

  @Local showHeart: boolean = false  // 在 @ComponentV2 中使用 @Local 替代 @State
  @Local manualPlayState: boolean | null = null  // 手动控制的播放状态（null表示使用playing prop）
  @Local localIsLike: boolean = false  // 本地点赞状态，确保UI即时更新
  @Local localLikeCount: number = 0    // 本地点赞数，确保UI即时更新
  @Local localIsFollowing: boolean = false  // 本地关注状态，确保UI即时更新
  private followChangeUnsubId: number | null = null  // FollowBus 订阅ID
  private lastTap: number = 0
  private controller: VideoController = new VideoController()

  /**
   * 获取当前登录用户信息
   */
  private getCurrentUser(): User | null {
    const userInfo: ESObject | undefined = AppStorage.get('userInfo')
    if (userInfo && typeof userInfo === 'object') {
      return userInfo as User
    }
    return null
  }

  /**
   * 判断是否是当前用户发布的视频
   */
  private isCurrentUserVideo(): boolean {
    const currentUser = this.getCurrentUser()
    if (!currentUser || !this.item.authorId) {
      return false
    }
    // 比较作者ID和当前用户ID（支持字符串和数字类型）
    const authorId = String(this.item.authorId)
    const userId = String(currentUser.id || '')
    return authorId === userId
  }

  /**
   * 将传入的 item 点赞状态同步到本地状态，确保 UI 即时更新
   */
  private syncLikeStateFromItem() {
    this.localIsLike = this.item.isLike
    this.localLikeCount = this.item.likeCount
  }

  /**
   * 将传入的关注状态同步到本地状态，确保 UI 即时更新
   */
  private syncFollowStateFromItem() {
    this.localIsFollowing = this.item.isFollowing || false
  }

  /**
   * 订阅/处理全局 followChange，同步当前卡片的关注态
   */
  aboutToAppear() {
    // 首次渲染前同步一次点赞/关注状态
    this.syncLikeStateFromItem()
    this.syncFollowStateFromItem()

    // 订阅全局关注变化
      this.followChangeUnsubId = FollowBus.subscribe((val: FollowChange) => {
        this.applyFollowChange(val)
      })
  }

  aboutToDisappear() {
    // 取消订阅
    if (this.followChangeUnsubId !== null) {
      FollowBus.unsubscribe(this.followChangeUnsubId)
      this.followChangeUnsubId = null
    }
  }

  /**
   * 应用全局 followChange
   */
  private applyFollowChange(val: FollowChange) {
    if (!val) {
      return
    }
    const fcAuthor = val.authorId ? String(val.authorId) : ''
    const selfAuthor = this.item.authorId !== undefined ? String(this.item.authorId) : ''
    if (!fcAuthor || !selfAuthor || fcAuthor !== selfAuthor) {
      return
    }

    const following = !!val.following
    this.item.isFollowing = following
    this.localIsFollowing = following
    console.info(`[VideoCard] 🔄 followChange applied: authorId=${selfAuthor}, following=${this.localIsFollowing}`)
  }

  @Monitor('item')
  onItemChange() {
    // 传入 item 变化时同步一次
    this.syncLikeStateFromItem()
    this.syncFollowStateFromItem()
  }

  /**
   * 监听 playing 状态变化
   */
  @Monitor('playing')
  onStateChange() {
    // 如果用户手动控制了播放状态，优先使用手动状态
    const shouldPlay = this.manualPlayState !== null ? this.manualPlayState : this.playing
    console.info(`[VideoCard] 🔔 playing changed: id=${this.item.id}, playing=${this.playing}, manualPlayState=${this.manualPlayState}, shouldPlay=${shouldPlay}`)
    if (shouldPlay) {
      try {
        this.controller.start()
        console.info(`[VideoCard] ▶️ Video started: id=${this.item.id}`)
      } catch (e) {
        console.error(`[VideoCard] Error starting video:`, e)
      }
    } else {
      try {
        // 只暂停，不停止，保持进度条位置
        this.controller.pause()
        console.info(`[VideoCard] ⏸️ Video paused: id=${this.item.id}`)
      } catch (e) {
        console.error(`[VideoCard] Error pausing video:`, e)
      }
    }
  }

  /**
   * 处理视频点击（暂停/播放切换）
   */
  private handleVideoClick() {
    try {
      // 获取当前实际播放状态（优先使用手动状态）
      const currentPlayState = this.manualPlayState !== null ? this.manualPlayState : this.playing
      const newPlayState = !currentPlayState
      
      // 更新手动控制状态
      this.manualPlayState = newPlayState
      
      console.info(`[VideoCard] 👆 Video clicked: id=${this.item.id}, currentPlayState=${currentPlayState}, newPlayState=${newPlayState}`)
      
      // 立即控制播放/暂停
      if (newPlayState) {
        this.controller.start()
        console.info(`[VideoCard] ▶️ Video started by click: id=${this.item.id}`)
      } else {
        this.controller.pause()
        console.info(`[VideoCard] ⏸️ Video paused by click: id=${this.item.id}`)
      }
    } catch (e) {
      console.error(`[VideoCard] Error handling video click:`, e)
    }
  }

  /**
   * 双击检测（显示爱心动画）
   */
  private onDoubleTap() {
    const now = Date.now()
    if (now - this.lastTap < 250) {
      // 双击：显示爱心动画
      console.info(`[VideoCard] 👆👆 Double tap detected: id=${this.item.id}`)
      this.showHeartAnimation()
      this.lastTap = 0
    } else {
      // 单次点击，记录时间戳
      this.lastTap = now
    }
  }

  /**
   * 双击大爱心动画
   */
  private showHeartAnimation() {
    this.showHeart = true
    
    // 如果未点赞，则点赞
    if (!this.item.isLike) {
      console.info(`[VideoCard] 💖 Double tap like: id=${this.item.id}`)
      // 调用点赞方法，确保与后端同步
      this.handleLikeClick()
    } else {
      console.info(`[VideoCard] 💖 Double tap (already liked): id=${this.item.id}`)
    }

    // HeartAnimation 组件会自动处理动画，600ms 后隐藏
    setTimeout(() => {
      this.showHeart = false
    }, 600)
  }

  build() {
    Stack() {
      // ==================== 视频播放层 ====================
      Video({
        src: this.item.src,
        controller: this.controller
      })
        .key(`video_${this.item.id}_${this.playing ? 'playing' : 'paused'}`)
        .objectFit(ImageFit.Cover)
        .width('100%')
        .height('100%')
        .muted(false)
        .loop(false)
        .controls(false)  // 不启用控制条（包括进度条和拖动功能）
        .hitTestBehavior(HitTestMode.Default)  // 视频层可以响应点击（用于控制条）
        .zIndex(1)  // 视频层在最底层
        .onPrepared(() => {
          console.info(`[VideoCard] ✅ Video prepared: id=${this.item.id}, playing=${this.playing}, manualPlayState=${this.manualPlayState}`)
          // 视频准备好后，根据播放状态决定是否播放（优先使用手动状态）
          const shouldPlay = this.manualPlayState !== null ? this.manualPlayState : this.playing
          if (shouldPlay) {
            try {
              this.controller.start()
              console.info(`[VideoCard] ▶️ Video auto-started: id=${this.item.id}`)
            } catch (e) {
              console.error(`[VideoCard] Error auto-starting video:`, e)
            }
          } else {
            this.controller.pause()
          }
        })
        .onStart(() => {
          console.info(`[VideoCard] ▶️ Video started: id=${this.item.id}`)
        })
        .onPause(() => {
          console.info(`[VideoCard] ⏸️ Video paused: id=${this.item.id}`)
        })
        .onFinish(() => {
          console.info(`[VideoCard] 🔚 Video finished: id=${this.item.id}`)
          // 视频播放结束后，通知父组件
          if (this.playing) {
            AppStorage.set('videoFinishedId', this.item.id)
            setTimeout(() => {
              AppStorage.set('videoFinishedId', 0)
            }, 1000)
          }
        })
        .onError((error: BusinessError) => {
          console.error(`[VideoCard] ❌ Video error: id=${this.item.id}`, error)
        })
        .onVisibleAreaChange([0, 1], (isVisible: boolean) => {
          // 监听可见区域变化，控制播放/暂停
          // 如果用户手动控制了播放状态，不自动控制
          if (this.manualPlayState !== null) {
            console.info(`[VideoCard] 👁️ Visible area changed but manual control active: id=${this.item.id}, isVisible=${isVisible}, manualPlayState=${this.manualPlayState}`)
            return
          }
          
          console.info(`[VideoCard] 👁️ Visible area changed: id=${this.item.id}, isVisible=${isVisible}, playing=${this.playing}`)
          if (this.playing && isVisible) {
            try {
              this.controller.start()
              console.info(`[VideoCard] ▶️ Video started by visible: id=${this.item.id}`)
            } catch (e) {
              console.error(`[VideoCard] Error starting video by visible:`, e)
            }
          } else if (!isVisible) {
            try {
              // 视频不可见时，只暂停，保持进度条位置
              this.controller.pause()
              console.info(`[VideoCard] ⏸️ Video paused by invisible: id=${this.item.id}`)
            } catch (e) {
              console.error(`[VideoCard] Error pausing video by invisible:`, e)
            }
          }
        })

      // ==================== 双击手势覆盖层 ====================
      // 只在非右侧操作栏和非底部控制条区域响应双击和视频点击
      // 使用 Column + Row 布局，中间区域响应双击和点击，右侧和底部区域穿透
      Column() {
        Row() {
          // 左侧中间区域：响应双击和视频点击
          Column() {
            Blank()
          }
          .layoutWeight(1)
          .height('70%')
          .onTouch((event: TouchEvent) => {
            if (event.type === TouchType.Down) {
              // 双击检测：只在中间区域响应
              this.onDoubleTap()
            }
          })
          .onClick(() => {
            // 视频区域点击：暂停/播放切换
            console.info(`[VideoCard] 👆 Video area clicked: id=${this.item.id}`)
            this.handleVideoClick()
          })
          .hitTestBehavior(HitTestMode.Default)  // 中间区域可以响应触摸和点击
          
          // 右侧区域：完全穿透，让操作栏可以点击
          Blank()
            .width(80)
            .hitTestBehavior(HitTestMode.Transparent)
        }
        .layoutWeight(1)
        .width('100%')
        
        // 底部区域：完全穿透，让控制条可以点击
        Blank()
          .width('100%')
          .height(120)  // 加大透传高度，避免遮挡控制条拖动
          .hitTestBehavior(HitTestMode.Transparent)
      }
      .width('100%')
      .height('100%')
      .zIndex(2)  // 在视频层之上，但在覆盖层之下

      // ==================== 双击大爱心动画 ====================
      if (this.showHeart) {
        HeartAnimation()
          .zIndex(15)  // 最高层，显示动画
      }

      // ==================== 视频覆盖层（右侧操作栏 + 底部信息区） ====================
      // 注意：VideoOverlay 需要适配新的 VideoData 结构
      this.buildVideoOverlay()
    }
    .width('100%')
    .height('100%')
  }

  /**
   * 构建视频覆盖层（适配新的 VideoData 结构）
   */
  @Builder
  buildVideoOverlay() {
    // 使用 Stack 定位覆盖层，容器透明穿透，仅实际内容区域拦截点击，避免覆盖控制条
    Stack() {
      // 右侧操作栏：放在底部右侧，容器透明，只有按钮区域可点
      Column() {
        Blank()
          .layoutWeight(1)
          .hitTestBehavior(HitTestMode.Transparent)

        Row() {
          Column() {
            this.buildRightActions()
          }
          .padding({ right: 14, bottom: 80 })  // 给底部控制条留出空间
          .hitTestBehavior(HitTestMode.Default)
        }
        .width('100%')
        .justifyContent(FlexAlign.End)
        .hitTestBehavior(HitTestMode.Transparent)
      }
      .width('100%')
      .height('100%')
      .hitTestBehavior(HitTestMode.Transparent)

      // 底部信息区：仅文本区域可点，其余穿透
      Column() {
        Blank()
          .layoutWeight(1)
          .hitTestBehavior(HitTestMode.Transparent)

        Column() {
          this.buildBottomInfo()
        }
        .padding({ left: 16, bottom: 80 })  // 给控制条留出空间
        .alignItems(HorizontalAlign.Start)
        .hitTestBehavior(HitTestMode.Default)
      }
      .width('100%')
      .height('100%')
      .alignItems(HorizontalAlign.Start)
      .hitTestBehavior(HitTestMode.Transparent)
    }
    .width('100%')
    .height('100%')
    .zIndex(3)  // 降低层级，避免影响控制条
    .hitTestBehavior(HitTestMode.Transparent)
  }

  /**
   * 右侧操作栏
   */
  @Builder
  buildRightActions() {
    Column({ space: 25 }) {
      // 头像 + 关注按钮（如果是当前用户的视频，不显示关注按钮）
      Stack() {
        Column() {
          // 支持网络头像 URL 或 Resource
          if (typeof this.item.avatar === 'string') {
            // 网络头像 URL
            Image(this.getFullAvatarUrl(this.item.avatar))
              .width(56)
              .height(56)
              .borderRadius(28)
              .objectFit(ImageFit.Cover)
              .alt($r('app.media.avatar_default'))
          } else {
            // Resource 类型头像
            Image(this.item.avatar)
              .width(56)
              .height(56)
              .borderRadius(28)
              .objectFit(ImageFit.Cover)
          }
        }
        .width(56)
        .height(56)
        .borderRadius(28)
        .border({ width: 2, color: this.localIsFollowing ? '#26D07C' : '#FF3B6C' })
        
        
        // 只有不是当前用户的视频且尚未关注才显示关注按钮
        if (!this.isCurrentUserVideo() && !this.localIsFollowing) {
          Column() {
            Text('+')
              .fontSize(12)
              .fontColor('#FFFFFF')
          }
          .width(22)
          .height(22)
          .borderRadius(11)
          .backgroundColor('#FF3B6C')
          .border({ width: 2, color: '#FFFFFF' })
          .justifyContent(FlexAlign.Center)
          .position({ x: 17, y: 34 })
          .zIndex(100)  // 确保关注按钮在最上层
          .hitTestBehavior(HitTestMode.Default)
          .onClick(() => {
            console.info(`[VideoCard] 🔔 Follow button clicked: authorId=${this.item.authorId}`)
            this.handleFollowClick()
          })
        }
      }
      .width(56)
      .height(56)
      .margin({ bottom: 10 })
      .hitTestBehavior(HitTestMode.Default)
      .onClick(() => {
        if (this.isCurrentUserVideo()) {
          console.info('[VideoCard] 👤 Self video avatar click ignored')
          return
        }
        console.info(`[VideoCard] 👤 Avatar clicked -> toggle follow, authorId=${this.item.authorId}, wasFollowing=${this.item.isFollowing}`)
        this.handleFollowClick()
      })

      // 点赞
      Column({ space: 3 }) {
        Column() {
          if (this.localIsLike) {
            SymbolGlyph($r('sys.symbol.heart_fill'))
              .fontSize(24)
              .fontColor([Color.Red])
          } else {
            SymbolGlyph($r('sys.symbol.heart_fill'))
              .fontSize(24)
              .fontColor([Color.Gray])
          }
        }
        .width(48)
        .height(48)
        .borderRadius(24)
        .backgroundColor('rgba(255, 255, 255, 0.9)')
        .justifyContent(FlexAlign.Center)
        .hitTestBehavior(HitTestMode.Default)
        .onClick(() => {
          console.info(`[VideoCard] 🔔 Like button clicked: id=${this.item.id}, currentLike=${this.item.isLike}`)
          this.handleLikeClick()
        })
        
        Text(this.localLikeCount.toString())
          .fontColor('#666666')
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
      }
      .hitTestBehavior(HitTestMode.Default)

      // 评论
      Column({ space: 6 }) {
        Column() {
          SymbolGlyph($r('sys.symbol.message_fill'))
            .fontSize(24)
            .fontColor([Color.Gray])
        }
        .width(48)
        .height(48)
        .borderRadius(24)
        .backgroundColor('rgba(255, 255, 255, 0.9)')
        .justifyContent(FlexAlign.Center)
        .hitTestBehavior(HitTestMode.Default)
        .onClick(() => {
          console.info(`[VideoCard] Comment clicked: videoId=${this.item.id}`)
          this.onCommentClick && this.onCommentClick()
        })
        
        Text(this.item.commentCount.toString())
          .fontColor('#666666')
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
      }

      // 分享
      Column({ space: 6 }) {
        Column() {
          Image($r('app.media.share'))
            .width(24)
            .height(24)
            .fillColor('#666666')
        }
        .width(48)
        .height(48)
        .borderRadius(24)
        .backgroundColor('rgba(255, 255, 255, 0.9)')
        .justifyContent(FlexAlign.Center)
        .hitTestBehavior(HitTestMode.Default)
        .onClick(() => {
          console.info(`[VideoCard] Share clicked`)
        })
        
        Text(this.item.sharedCount.toString())
          .fontColor('#666666')
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
      }

      // 音乐标签
      Column({ space: 8 }) {
        Column() {
          Image($r('app.media.music'))
            .width(24)
            .height(24)
            .fillColor('#666666')
        }
        .width(48)
        .height(48)
        .borderRadius(24)
        .backgroundColor('rgba(255, 255, 255, 0.9)')
        .justifyContent(FlexAlign.Center)
        .hitTestBehavior(HitTestMode.Default)
        .onClick(() => {
          console.info(`[VideoCard] Music clicked`)
        })
      }
      .margin({ top: 20 })
    }
    .alignItems(HorizontalAlign.End)
  }

  /**
   * 底部信息区
   */
  @Builder
  buildBottomInfo() {
    Column({ space: 10 }) {
      Text(this.item.title)
        .fontColor('#FFFFFF')
        .fontSize(16)
        .opacity(0.94)
        .maxLines(3)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .hitTestBehavior(HitTestMode.Default)
        .onClick(() => {
          console.info(`[VideoCard] Title clicked`)
        })
    }
    .width('76%')
    .alignItems(HorizontalAlign.Start)
  }

  /**
   * 获取完整的头像 URL（如果是相对路径，需要拼接 BASE_URL）
   */
  private getFullAvatarUrl(avatarUrl: string): string {
    if (!avatarUrl || avatarUrl.length === 0) {
      return '';
    }
    
    // 如果已经是完整 URL（http:// 或 https://），直接返回
    if (avatarUrl.startsWith('http://') || avatarUrl.startsWith('https://')) {
      return avatarUrl;
    }
    
    // 如果是相对路径（以 / 开头），需要拼接服务器地址
    if (avatarUrl.startsWith('/') && !avatarUrl.startsWith('//')) {
      const BASE_URL = 'http://10.142.195.116:3000';
      return `${BASE_URL}${avatarUrl}`;
    }
    
    // 其他情况直接返回
    return avatarUrl;
  }

  /**
   * 处理点赞点击（与后端 API 联动）
   */
  private async handleLikeClick() {
    try {
      console.info(`[VideoCard] 🎯 handleLikeClick 开始: id=${this.item.id}, currentLike=${this.item.isLike}, currentCount=${this.item.likeCount}`)
      
      // 乐观更新：先更新UI
      const wasLiked = this.item.isLike
      const oldCount = this.item.likeCount
      
      // 直接修改属性值，触发UI更新
      this.item.isLike = !wasLiked
      this.localIsLike = this.item.isLike
      if (!wasLiked) {
        this.item.likeCount = oldCount + 1
        this.localLikeCount = this.item.likeCount
      } else {
        this.item.likeCount = Math.max(0, oldCount - 1)
        this.localLikeCount = this.item.likeCount
      }
      
      console.info(`[VideoCard] 📝 乐观更新完成: isLike=${this.item.isLike}, likeCount=${this.item.likeCount}`)
      
      // 调用后端API
      const apiServiceModule = await import('../services/ApiService')
      const VideoService = apiServiceModule.VideoService
      console.info(`[VideoCard] 📡 调用点赞API: videoId=${this.item.id}`)
      const response = await VideoService.likeVideo(String(this.item.id))
      
      console.info(`[VideoCard] 📡 API响应: code=${response.code}, message=${response.message}`, response.data)
      
      if (response.code === 200 && response.data) {
        // 使用后端返回的数据更新状态（确保数据一致性）
        const data = response.data as LikeVideoResponse
        this.item.isLike = data.liked
        this.localIsLike = data.liked
        // 如果后端返回了最新的点赞数，使用后端数据
        if (data.likeCount !== undefined) {
          this.item.likeCount = data.likeCount
          this.localLikeCount = data.likeCount
        } else {
          // 否则根据点赞状态调整
          if (data.liked && !wasLiked) {
            this.item.likeCount = oldCount + 1
            this.localLikeCount = this.item.likeCount
          } else if (!data.liked && wasLiked) {
            this.item.likeCount = Math.max(0, oldCount - 1)
            this.localLikeCount = this.item.likeCount
          }
        }
        console.info(`[VideoCard] ✅ 点赞状态更新成功: id=${this.item.id}, isLike=${this.item.isLike}, likeCount=${this.item.likeCount}`)

          // 如果当前用户就是作者，同步获赞：调用后端 /auth/me 取最新 like_count（避免增量误差）
          const currentUser = this.getCurrentUser()
          const currentId = currentUser ? String(currentUser.id || '') : ''
          const authorId = String(this.item.authorId || '')
          if (currentId.length > 0 && authorId.length > 0 && currentId === authorId) {
            try {
              const apiModule = await import('../services/ApiService')
              const meResp = await apiModule.AuthService.getCurrentUser()
              if (meResp && meResp.code === 200 && meResp.data) {
                AppStorage.set('userInfo', meResp.data)
                await StorageUtil.set('userInfo', meResp.data)
              }
            } catch (e) {
              console.warn('[VideoCard] 刷新当前用户获赞失败:', e)
            }
          }
        
        // 通知 MinePage 刷新喜欢列表
        AppStorage.set('likedListRefreshTick', Date.now())
      } else {
        console.error(`[VideoCard] ❌ 点赞失败: code=${response.code}, message=${response.message}`)
        // 失败时回滚乐观更新
        this.item.isLike = wasLiked
        this.localIsLike = wasLiked
        this.item.likeCount = oldCount
        this.localLikeCount = oldCount
      }
    } catch (error) {
      console.error(`[VideoCard] ❌ 点赞异常:`, error)
      // 异常时回滚乐观更新
      const wasLiked = this.item.isLike
      const oldCount = this.item.likeCount
      this.item.isLike = !wasLiked
      this.localIsLike = this.item.isLike
      this.item.likeCount = wasLiked ? Math.max(0, oldCount - 1) : oldCount + 1
      this.localLikeCount = this.item.likeCount
    }
  }

  /**
   * 处理关注点击（与后端 API 联动）
   */
  private async handleFollowClick() {
    if (!this.item.authorId) {
      console.warn(`[VideoCard] 无法关注：作者ID为空`)
      return
    }
    const authorId = String(this.item.authorId || '')
    if (!authorId) {
      console.warn(`[VideoCard] 无法关注：作者ID为空字符串`)
      return
    }

    try {
      console.info(`[VideoCard] 🎯 handleFollowClick 开始: authorId=${authorId}, currentFollowing=${this.item.isFollowing}`)
      
      // 乐观更新：先更新UI
      const wasFollowing = this.item.isFollowing || false
      const newFollowing = !wasFollowing
      this.item.isFollowing = newFollowing
      this.localIsFollowing = newFollowing
      FollowBus.emit({
        authorId,
        following: this.item.isFollowing,
        ts: Date.now()
      })
      
      console.info(`[VideoCard] 📝 乐观更新完成: isFollowing=${this.item.isFollowing}`)
      
      // 调用后端API
      const apiServiceModule = await import('../services/ApiService')
      const UserService = apiServiceModule.UserService
      
      let response: ApiResponse<FollowUserResponse>
      if (this.item.isFollowing) {
        // 关注
        console.info(`[VideoCard] 📡 调用关注API: userId=${authorId}`)
        response = await UserService.followUser(authorId)
      } else {
        // 取消关注
        console.info(`[VideoCard] 📡 调用取消关注API: userId=${authorId}`)
        response = await UserService.unfollowUser(authorId)
      }
      
      console.info(`[VideoCard] 📡 API响应: code=${response.code}, message=${response.message}`, response.data)
      
      if (response.code === 200) {
        // 使用后端返回的数据更新状态
        if (response.data) {
          const data = response.data
          if (data.following !== undefined) {
            this.item.isFollowing = data.following
            this.localIsFollowing = data.following
            FollowBus.emit({
              authorId,
              following: this.item.isFollowing,
              ts: Date.now()
            })
          }
        }
        console.info(`[VideoCard] ✅ 关注状态更新成功: authorId=${this.item.authorId}, isFollowing=${this.item.isFollowing}`)

        // 同步当前登录用户的关注数到全局存储（影响 MinePage 展示）
        const currentUser = this.getCurrentUser()
        if (currentUser) {
          const updatedUser: User = currentUser
          const delta = this.item.isFollowing ? 1 : -1
          const currentFollowing = updatedUser.followingCount || 0
          updatedUser.followingCount = Math.max(0, currentFollowing + delta)
          AppStorage.set('userInfo', updatedUser)
          await StorageUtil.set('userInfo', updatedUser)
        }
      } else {
        console.error(`[VideoCard] ❌ 关注操作失败: code=${response.code}, message=${response.message}`)
        // 失败时回滚乐观更新
        this.item.isFollowing = wasFollowing
        this.localIsFollowing = wasFollowing
        FollowBus.emit({
          authorId,
          following: this.item.isFollowing,
          ts: Date.now()
        })
      }
    } catch (error) {
      console.error(`[VideoCard] ❌ 关注异常:`, error)
      // 异常时回滚乐观更新
      const wasFollowing = this.item.isFollowing || false
      this.item.isFollowing = !wasFollowing
      this.localIsFollowing = this.item.isFollowing
      FollowBus.emit({
        authorId,
        following: this.item.isFollowing,
        ts: Date.now()
      })
    }
  }
}
