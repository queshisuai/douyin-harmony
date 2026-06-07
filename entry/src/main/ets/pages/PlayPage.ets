/**
 * PlayPage.ets
 * 简单视频播放页：接收路由参数 videoUrl / title
 */
import router from '@ohos.router';
import { Color } from '../common/constants/Color';

@Entry
@Component
struct PlayPage {
  @State videoUrl: string = '';
  @State title: string = '';

  aboutToAppear() {
    const params = router.getParams() as Record<string, Object> | undefined;
    if (params) {
      if (typeof params['videoUrl'] === 'string') {
        this.videoUrl = params['videoUrl'] as string;
      }
      if (typeof params['title'] === 'string') {
        this.title = params['title'] as string;
      }
    }
  }

  build() {
    Column() {
      // 标题与返回
      Row() {
        Button('返回')
          .type(ButtonType.Normal)
          .fontSize(14)
          .onClick(() => router.back())
        Text(this.title || '视频播放')
          .fontSize(18)
          .fontColor(Color.TEXT_BLACK)
          .fontWeight(FontWeight.Bold)
          .margin({ left: 12 })
      }
      .width('100%')
      .padding({ left: 12, right: 12, top: 12, bottom: 12 })
      .justifyContent(FlexAlign.Start)
      .alignItems(VerticalAlign.Center)

      if (!this.videoUrl || this.videoUrl.length === 0) {
        Column() {
          Text('无法播放：缺少视频地址')
            .fontSize(14)
            .fontColor(Color.TEXT_DARK_GRAY)
        }
        .width('100%')
        .height('90%')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      } else {
        Video({
          src: this.videoUrl
        })
          .objectFit(ImageFit.Contain)
          .width('100%')
          .height('90%')
          .controls(true)
          .autoPlay(true)
          .loop(false)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.BACKGROUND_LIGHT)
  }
}

