/**
 * VideoOverlay.ets
 * 
 * 视频覆盖层组件
 * - 右侧操作栏（头像、点赞、评论、收藏、分享、音乐）
 * - 底部信息区（用户名、描述）
 * 
 * HarmonyOS NEXT API 12 + Stage模型
 */

import { VideoItem } from '../pages/HomePage'
import { User } from '../model/User'
import { StorageUtil } from '../common/utils/storage'
import { UserService, AuthService } from '../services/ApiService'
import { FollowBus, FollowChange } from '../common/utils/followBus'

interface FollowData {
  following?: boolean
}

interface FollowResp {
  code: number
  message?: string
  data?: FollowData | null
}

@Component
export struct VideoOverlay {
  @Prop video: VideoItem
  @State isFollowing: boolean = false
  private followChangeUnsubId: number | null = null

  aboutToAppear() {
    this.isFollowing = this.video.isFollowing ?? false
    // 订阅全局关注变化
    this.followChangeUnsubId = FollowBus.subscribe((val) => {
      this.applyFollowChange(val)
    })
  }

  aboutToDisappear() {
    if (this.followChangeUnsubId !== null) {
      FollowBus.unsubscribe(this.followChangeUnsubId)
      this.followChangeUnsubId = null
    }
  }

  private applyFollowChange(val: FollowChange) {
    if (!val || val.authorId === undefined) {
      return
    }
    const fcAuthor = String(val.authorId)
    const selfAuthor = this.video.authorId ? String(this.video.authorId) : ''
    if (!fcAuthor || !selfAuthor || fcAuthor !== selfAuthor) {
      return
    }
    if (val.following === undefined) {
      return
    }
    this.isFollowing = !!val.following
    this.video.isFollowing = this.isFollowing
    console.info(`[VideoOverlay] 🔄 followChange applied: authorId=${selfAuthor}, following=${this.isFollowing}`)
  }

  build() {
    Stack() {
      // ==================== 右侧操作栏 ====================
      Column() {
        this.RightActions()
      }
      .position({ x: 0, y: 0 })
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.End)
      .alignItems(HorizontalAlign.End)
      .padding({ right: 14, bottom: 10 })  // 底部留更大空间，避免遮挡控制条
      .zIndex(10)
      .hitTestBehavior(HitTestMode.Transparent)  // 外层设置为穿透，让空白区域可以穿透

      // ==================== 底部信息区 ====================
      Column() {
        this.BottomInfo()
      }
      .position({ x: 0, y: 0 })
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.End)
      .alignItems(HorizontalAlign.Start)
      .padding({ left: 16, bottom: 10 })  // 底部留更大空间，避免遮挡控制条
      .zIndex(10)
      .hitTestBehavior(HitTestMode.Transparent)  // 外层设置为穿透，让空白区域可以穿透
    }
    .width('100%')
    .height('100%')
    .hitTestBehavior(HitTestMode.Transparent)  // 最外层 Stack 设置为穿透
  }

  /**
   * 关注/取关作者（点击头像或 + 按钮）
   */
  private async toggleFollow() {
    const v: ESObject = this.video as ESObject
    const authorId = this.video.authorId
      ? String(this.video.authorId)
      : (v['userId'] ? String(v['userId']) : (v['author'] && v['author']['id'] ? String(v['author']['id']) : ''))
    if (!authorId) {
      console.warn('[VideoOverlay] 无法关注：缺少作者ID')
      return
    }
    console.info(`[VideoOverlay] toggleFollow start, authorId=${authorId}, wasFollowing=${this.isFollowing}`)

    const wasFollowing = this.isFollowing
    this.isFollowing = !wasFollowing
    // 同步到视频对象，便于外部组件感知
    this.video.isFollowing = this.isFollowing

    try {
      let resp: FollowResp
      if (this.isFollowing) {
        resp = await UserService.followUser(authorId)
      } else {
        resp = await UserService.unfollowUser(authorId)
      }

        if (resp && resp.code === 200) {
        // 接口成功或幂等成功
        if (resp.data && resp.data.following !== undefined) {
          this.isFollowing = resp.data.following
          this.video.isFollowing = this.isFollowing
            FollowBus.emit({
              authorId: String(authorId),
              following: this.isFollowing,
              ts: Date.now()
            })
        }

        // 同步当前用户关注数到全局，并刷新 /auth/me 保证互关/获赞等统计最新
        const currentUser = AppStorage.get('userInfo') as User | null
        if (currentUser) {
          const updatedUser: User = currentUser
          const delta = this.isFollowing ? 1 : -1
          const curr = updatedUser.followingCount || 0
          updatedUser.followingCount = Math.max(0, curr + delta)
          AppStorage.set('userInfo', updatedUser)
          await StorageUtil.set('userInfo', updatedUser)

          // 拉取后端最新用户信息，确保互关/获赞等一致
          try {
            const meResp = await AuthService.getCurrentUser()
            if (meResp && meResp.code === 200 && meResp.data) {
              AppStorage.set('userInfo', meResp.data)
              await StorageUtil.set('userInfo', meResp.data)
            }
          } catch (e) {
            console.warn('[VideoOverlay] 刷新当前用户信息失败:', e)
          }
        }
      } else {
        // 接口失败，回滚
        this.isFollowing = wasFollowing
        this.video.isFollowing = wasFollowing
        FollowBus.emit({
          authorId: String(authorId),
          following: this.isFollowing,
          ts: Date.now()
        })
      }
    } catch (error) {
      console.error('[VideoOverlay] 关注/取关异常:', error)
      this.isFollowing = wasFollowing
      this.video.isFollowing = wasFollowing
      FollowBus.emit({
        authorId,
        following: this.isFollowing,
        ts: Date.now()
      })
    }
  }

  /**
   * 右侧操作栏
   */
  @Builder RightActions() {
    Column({ space: 25 }) {
      // 头像 + 关注按钮
      Stack() {
        Column() {
          Image(this.video.avatar)
            .width(56)
            .height(56)
            .borderRadius(28)
            .objectFit(ImageFit.Cover)
            // 让点击事件命中外层 Stack，而不是被 Image 吞掉
            .hitTestBehavior(HitTestMode.Transparent)
        }
        .width(56)
        .height(56)
        .borderRadius(28)
        .border({ width: 2, color: this.isFollowing ? '#26D07C' : '#FF3B6C' })
        .backgroundColor(this.isFollowing ? 'rgba(38, 208, 124, 0.9)' : '#FF3B6C')
        .hitTestBehavior(HitTestMode.Default)
        
        if (!this.isFollowing) {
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
          .hitTestBehavior(HitTestMode.Default)  // 按钮设置为 Default，确保可以点击
          .onClick(() => {
            console.info('[VideoOverlay] Plus clicked -> toggle follow')
            this.toggleFollow()
          })
        } else {
          Column() {
            Text('✓')
              .fontSize(12)
              .fontColor('#FFFFFF')
          }
          .width(22)
          .height(22)
          .borderRadius(11)
          .backgroundColor('#26D07C')
          .border({ width: 2, color: '#FFFFFF' })
          .justifyContent(FlexAlign.Center)
          .position({ x: 17, y: 34 })
          .hitTestBehavior(HitTestMode.Default)
        }
      }
      .width(56)
      .height(56)
      .margin({ bottom: 10 })
      // 强制拦截点击，避免被上层透明层穿透
      .hitTestBehavior(HitTestMode.Block)
      .onClick(() => {
        // 点击头像也触发关注/取关
        console.info('[VideoOverlay] Avatar clicked -> toggle follow')
        this.toggleFollow()
      })

      // 点赞
      Column({ space: 6 }) {
        Column() {
          Image($r('app.media.heart'))
            .width(24)
            .height(24)
            .fillColor(this.video.isLiked ? '#FF3B6C' : '#666666')
        }
        .width(48)
        .height(48)
        .borderRadius(24)
        .backgroundColor('rgba(255, 255, 255, 0.9)')
        .justifyContent(FlexAlign.Center)
        .hitTestBehavior(HitTestMode.Default)  // 按钮设置为 Default，确保可以点击
        .onClick(() => {
          this.video.isLiked = !this.video.isLiked
          // 安全地解析点赞数，处理各种格式
          let currentLikes = 0
          try {
            const likesStr = this.video.likes.trim()
            if (likesStr.includes('k') || likesStr.includes('K')) {
              const num = parseFloat(likesStr.replace(/[kK]/g, ''))
              currentLikes = Math.floor(num * 1000)
            } else if (likesStr.includes('w') || likesStr.includes('W') || likesStr.includes('万')) {
              const num = parseFloat(likesStr.replace(/[wW万]/g, ''))
              currentLikes = Math.floor(num * 10000)
            } else {
              currentLikes = parseInt(likesStr.replace(/[^0-9]/g, '')) || 0
            }
          } catch (e) {
            currentLikes = 0
          }
          this.video.likes = this.video.isLiked ? (currentLikes + 1).toString() : Math.max(0, currentLikes - 1).toString()
        })
        
        Text(this.video.likes)
          .fontColor('#666666')
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
      }

      // 评论
      Column({ space: 6 }) {
        Column() {
          Image($r('app.media.comment'))
            .width(24)
            .height(24)
            .fillColor('#666666')
        }
        .width(48)
        .height(48)
        .borderRadius(24)
        .backgroundColor('rgba(255, 255, 255, 0.9)')
        .justifyContent(FlexAlign.Center)
        .hitTestBehavior(HitTestMode.Default)  // 按钮设置为 Default，确保可以点击
        .onClick(() => {
          console.info(`[VideoOverlay] Comment clicked`)
        })
        
        Text(this.video.comments)
          .fontColor('#666666')
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
      }

      // 收藏
      Column({ space: 6 }) {
        Column() {
          Image($r('app.media.favorites'))
            .width(24)
            .height(24)
            .fillColor('#666666')
        }
        .width(48)
        .height(48)
        .borderRadius(24)
        .backgroundColor('rgba(255, 255, 255, 0.9)')
        .justifyContent(FlexAlign.Center)
        .hitTestBehavior(HitTestMode.Default)  // 按钮设置为 Default，确保可以点击
        .onClick(() => {
          console.info(`[VideoOverlay] Favorite clicked`)
        })
        
        Text('103')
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
        .hitTestBehavior(HitTestMode.Default)  // 按钮设置为 Default，确保可以点击
        .onClick(() => {
          console.info(`[VideoOverlay] Share clicked`)
        })
        
        Text(this.video.shares)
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
        .hitTestBehavior(HitTestMode.Default)  // 按钮设置为 Default，确保可以点击
        .onClick(() => {
          console.info(`[VideoOverlay] Music clicked`)
        })
      }
      .margin({ top: 20 })
    }
    .alignItems(HorizontalAlign.End)
  }

  /**
   * 底部信息区
   */
  @Builder BottomInfo() {
    Column({ space: 10 }) {
      Row() {
        Text('@')
          .fontColor('#FFFFFF')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
        
        Text(this.video.nickname)
          .fontColor('#FFFFFF')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
      }
      .hitTestBehavior(HitTestMode.Default)  // 用户名区域设置为 Default，确保可以点击
      .onClick(() => {
        console.info(`[VideoOverlay] User clicked`)
      })

      Text(this.video.desc)
        .fontColor('#FFFFFF')
        .fontSize(16)
        .opacity(0.94)
        .maxLines(3)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .hitTestBehavior(HitTestMode.Default)  // 描述文本区域设置为 Default，确保可以点击
        .onClick(() => {
          console.info(`[VideoOverlay] Desc clicked`)
        })
    }
    .width('76%')
    .alignItems(HorizontalAlign.Start)
  }
}

