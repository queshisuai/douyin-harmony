// src/main/ets/components/StaticVideoCard.ets

import { VideoItem } from '../pages/HomePage'

@Component
export struct StaticVideoCard {
  @Prop item: VideoItem
  @Prop isCurrent: boolean = false
  @State showHeart: boolean = false

  build() {
    Stack() {
      // 黑色背景占位（模拟视频）
      Rect()
        .fill('#000000')
        .width('100%')
        .height('100%')

      // 双击整个屏幕点赞
      Column() {
        Blank()
          .width('100%')
          .height('100%')
          .gesture(
            TapGesture({ count: 2 })
              .onAction(() => {
                this.showHeart = true
                setTimeout(() => {
                  this.showHeart = false
                }, 900)
              })
          )
      }
      .width('100%')
      .height('100%')

      // 双击大红心动画
      if (this.showHeart) {
        Image($r('app.media.icon_heart_red'))
          .width(130)
          .height(130)
          .fillColor('#FF5A5F')
          .scale({ x: 1.5, y: 1.5 })
          .opacity(0.92)
          .animation({ duration: 600, curve: Curve.EaseOut })
          .align(Alignment.Center)
      }

      // 右侧操作栏
      this.RightActions()

      // 底部信息区
      this.BottomInfo()
    }
    .width('100%')
    .height('100%')
  }

  @Builder RightActions() {
    Column({ space: 46 }) {
      // 头像 + 红+
      Stack() {
        Image($r('app.media.avatar_default'))
          .width(56)
          .height(56)
          .borderRadius(28)
        Image($r('app.media.plus'))
          .width(28)
          .height(28)
          .margin({ top: 42, left: 34 })
          .backgroundColor('#FF5A5F')
          .borderRadius(14)
          .border({ width: 3, color: '#FFF' })
      }

      // 点赞
      Column({ space: 6 }) {
        Image($r('app.media.heart'))
          .width(42)
          .height(42)
          .fillColor('#FFF')
        Text(this.item.likes)
          .fontColor('#FFF')
          .fontSize(13)
      }

      // 评论
      Column({ space: 6 }) {
        Image($r('app.media.comment'))
          .width(42)
          .height(42)
          .fillColor('#FFF')
        Text(this.item.comments)
          .fontColor('#FFF')
          .fontSize(13)
      }

      // 收藏
      Column({ space: 6 }) {
        Image($r('app.media.favorites'))
          .width(42)
          .height(42)
          .fillColor('#FFF')
        Text('103')
          .fontColor('#FFF')
          .fontSize(13)
      }

      // 分享
      Column({ space: 6 }) {
        Image($r('app.media.share'))
          .width(42)
          .height(42)
          .fillColor('#FFF')
        Text(this.item.shares)
          .fontColor('#FFF')
          .fontSize(13)
      }
    }
    .margin({ right: 14, bottom: 130 })
    .alignItems(HorizontalAlign.End)
  }

  @Builder BottomInfo() {
    Column({ space: 10 }) {
      Text(`@${this.item.nickname}`)
        .fontColor('#FFFFFF')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)

      Text(this.item.desc)
        .fontColor('#FFFFFF')
        .fontSize(16)
        .opacity(0.94)
        .maxLines(3)
        .textOverflow({ overflow: TextOverflow.Ellipsis })

      Row({ space: 8 }) {
        Image($r('app.media.music'))
          .width(18)
          .height(18)
          .fillColor('#FFF')
        Text(this.item.music)
          .fontColor('#FFF')
          .fontSize(15)
          .opacity(0.9)
      }
      .alignItems(VerticalAlign.Center)
    }
    .width('76%')
    .padding({ left: 16, bottom: 100 })
    .alignItems(HorizontalAlign.Start)
    .align(Alignment.BottomStart)
  }
}

