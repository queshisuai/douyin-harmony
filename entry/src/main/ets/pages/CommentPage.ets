/**
 * CommentPage.ets
 * 
 * 评论页面
 * - 显示视频的所有评论
 * - 支持发布评论
 * - 支持点赞评论
 * - 支持回复评论（二级评论）
 * 
 * HarmonyOS NEXT API 12 + Stage模型
 */

import router from '@ohos.router'
import { CommentService } from '../services/ApiService'
import { Comment } from '../model/Comment'
import { getStatusBarHeight } from '../common/utils/window'
import { User } from '../model/User'

@Entry
@Component
struct CommentPage {
  @State comments: Comment[] = []
  @State loading: boolean = false
  @State inputText: string = ''
  @State showInput: boolean = false
  @State replyingTo: Comment | null = null  // 正在回复的评论
  @State currentUser: User | null = null
  
  private videoId: string = ''
  private page: number = 1
  private pageSize: number = 20
  private hasMore: boolean = true

  aboutToAppear() {
    // 获取路由参数
    const params = router.getParams() as Record<string, ESObject>
    if (params && params['videoId']) {
      this.videoId = String(params['videoId'])
    }
    
    // 获取当前用户信息
    const userInfo: ESObject | undefined = AppStorage.get('userInfo')
    if (userInfo && typeof userInfo === 'object') {
      this.currentUser = userInfo as User
    }
    
    // 加载评论列表
    this.loadComments()
  }

  /**
   * 加载评论列表
   */
  private async loadComments() {
    if (this.loading || !this.hasMore) {
      return
    }
    
    this.loading = true
    try {
      const response = await CommentService.getComments(this.videoId, {
        page: this.page,
        pageSize: this.pageSize
      })
      
      if (response.code === 200 && response.data) {
        if (this.page === 1) {
          this.comments = response.data
        } else {
          this.comments = [...this.comments, ...response.data]
        }
        
        // 判断是否还有更多
        this.hasMore = response.data.length === this.pageSize
        this.page++
      }
    } catch (error) {
      console.error('[CommentPage] 加载评论失败:', error)
    } finally {
      this.loading = false
    }
  }

  /**
   * 发布评论
   */
  private async submitComment() {
    if (!this.inputText.trim() || !this.currentUser) {
      return
    }
    
    try {
      const response = await CommentService.createComment({
        videoId: this.videoId,
        content: this.inputText.trim(),
        parentId: this.replyingTo?.id
      })
      
      if (response.code === 200) {
        // 清空输入框
        this.inputText = ''
        this.replyingTo = null
        this.showInput = false
        
        // 重新加载评论列表
        this.page = 1
        this.hasMore = true
        await this.loadComments()
      }
    } catch (error) {
      console.error('[CommentPage] 发布评论失败:', error)
    }
  }

  /**
   * 点赞/取消点赞评论
   */
  private async handleLikeComment(comment: Comment) {
    if (!this.currentUser) {
      return
    }
    
    try {
      const response = await CommentService.likeComment(comment.id)
      
      if (response.code === 200 && response.data) {
        // 更新评论的点赞状态
        const index = this.comments.findIndex(c => c.id === comment.id)
        if (index !== -1) {
          this.comments[index].isLiked = response.data.liked
          this.comments[index].likeCount += response.data.liked ? 1 : -1
        }
      }
    } catch (error) {
      console.error('[CommentPage] 点赞评论失败:', error)
    }
  }

  /**
   * 开始回复评论
   */
  private startReply(comment: Comment) {
    if (!this.currentUser) {
      return
    }
    this.replyingTo = comment
    this.showInput = true
  }

  /**
   * 取消回复
   */
  private cancelReply() {
    this.replyingTo = null
    this.inputText = ''
    this.showInput = false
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

  build() {
    Column() {
      // 顶部栏
      Row() {
        Image($r('sys.media.ohos_ic_public_arrow_left'))
          .width(24)
          .height(24)
          .fillColor('#FFFFFF')
          .onClick(() => {
            router.back()
          })
        
        Text('评论')
          .fontSize(18)
          .fontColor('#FFFFFF')
          .fontWeight(FontWeight.Medium)
          .margin({ left: 16 })
      }
      .width('100%')
      .height(56)
      .padding({ left: 16, right: 16 })
      .justifyContent(FlexAlign.Start)
      .alignItems(VerticalAlign.Center)
      .backgroundColor('rgba(0, 0, 0, 0.3)')

      // 评论列表
      if (this.comments.length === 0 && !this.loading) {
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
          ForEach(this.comments, (comment: Comment) => {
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
          if (this.hasMore && !this.loading) {
            this.loadComments()
          }
        })
      }

      // 输入框
      if (this.showInput || this.inputText.length > 0) {
        Column() {
          if (this.replyingTo) {
            Row() {
              Text(`回复 ${this.replyingTo.author.nickname}:`)
                .fontSize(12)
                .fontColor('#999999')
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
              
              Blank()
              
              Image($r('sys.media.ohos_ic_public_close'))
                .width(16)
                .height(16)
                .fillColor('#999999')
                .onClick(() => {
                  this.cancelReply()
                })
            }
            .width('100%')
            .padding({ left: 16, right: 16, top: 8, bottom: 4 })
          }
          
          Row() {
            TextInput({ placeholder: this.replyingTo ? '回复评论...' : '说点什么...', text: this.inputText })
              .layoutWeight(1)
              .height(40)
              .backgroundColor('#2A2A2A')
              .borderRadius(20)
              .padding({ left: 16, right: 16 })
              .fontColor('#FFFFFF')
              .fontSize(14)
              .onChange((value: string) => {
                this.inputText = value
              })
            
            if (this.inputText.trim().length > 0) {
              Text('发布')
                .fontSize(14)
                .fontColor('#26D07C')
                .fontWeight(FontWeight.Medium)
                .padding({ left: 16, right: 16 })
                .onClick(() => {
                  this.submitComment()
                })
            } else {
              Blank()
                .width(1)
            }
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 8, bottom: 8 })
        }
        .width('100%')
        .backgroundColor('#1A1A1A')
      } else {
        // 输入框占位（点击区域）
        Row() {
          Text('说点什么...')
            .fontSize(14)
            .fontColor('#666666')
            .padding({ left: 16, right: 16 })
        }
        .width('100%')
        .height(56)
        .backgroundColor('#1A1A1A')
        .onClick(() => {
          if (this.currentUser) {
            this.showInput = true
          }
        })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#000000')
    .padding({ top: getStatusBarHeight() })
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
      Column({ space: 4 }) {
        Row() {
          Text(comment.author.nickname)
            .fontSize(14)
            .fontColor('#FFFFFF')
            .fontWeight(FontWeight.Medium)
          
          Text(this.formatTime(comment.createTime))
            .fontSize(12)
            .fontColor('#666666')
            .margin({ left: 8 })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
        
        Text(comment.content)
          .fontSize(14)
          .fontColor('#FFFFFF')
          .lineHeight(20)
          .maxLines(10)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .margin({ top: 4 })
        
        // 操作栏
        Row({ space: 20 }) {
          // 点赞
          Row({ space: 4 }) {
            if (comment.isLiked) {
              SymbolGlyph($r('sys.symbol.heart_fill'))
                .fontSize(16)
                .fontColor([Color.Red])
            } else {
              SymbolGlyph($r('sys.symbol.heart_fill'))
                .fontSize(16)
                .fontColor([Color.Gray])
            }
            
            if (comment.likeCount > 0) {
              Text(comment.likeCount.toString())
                .fontSize(12)
                .fontColor('#666666')
            }
          }
          .onClick(() => {
            this.handleLikeComment(comment)
          })
          
          // 回复
          Row({ space: 4 }) {
            SymbolGlyph($r('sys.symbol.message'))
              .fontSize(16)
              .fontColor([Color.Gray])
            
            if (comment.replyCount && comment.replyCount > 0) {
              Text(`${comment.replyCount}条回复`)
                .fontSize(12)
                .fontColor('#666666')
            } else {
              Text('回复')
                .fontSize(12)
                .fontColor('#666666')
            }
          }
          .onClick(() => {
            this.startReply(comment)
          })
        }
        .width('100%')
        .margin({ top: 8 })
        
        // 显示部分回复（最多2条）
        if (comment.replies && comment.replies.length > 0) {
          Column({ space: 8 }) {
            ForEach(comment.replies.slice(0, 2), (reply: Comment) => {
              Row() {
                Text(reply.author.nickname)
                  .fontSize(12)
                  .fontColor('#26D07C')
                
                Text(`: ${reply.content}`)
                  .fontSize(12)
                  .fontColor('#999999')
                  .maxLines(2)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
              }
              .width('100%')
              .alignItems(VerticalAlign.Top)
            }, (reply: Comment) => reply.id)
            
            if (comment.replyCount && comment.replyCount > 2) {
              Text(`查看全部${comment.replyCount}条回复`)
                .fontSize(12)
                .fontColor('#26D07C')
                .margin({ top: 4 })
                .onClick(() => {
                  // TODO: 展开所有回复
                })
            }
          }
          .width('100%')
          .padding({ left: 8, top: 8, bottom: 8 })
          .backgroundColor('#1A1A1A')
          .borderRadius(4)
          .margin({ top: 8 })
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
      .margin({ left: 12 })
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 16, bottom: 16 })
    .alignItems(VerticalAlign.Top)
  }
}

