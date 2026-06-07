/**
 * Loading.ets
 * 
 * 加载组件：提供统一的加载动画效果
 * 用于数据加载、网络请求等场景
 */

import { Color } from '../common/constants/Color';

@Component
export struct Loading {
  @Prop message: string = '加载中...';

  build() {
    Column() {
      LoadingProgress()
        .width(40)
        .height(40)
        .color(Color.PRIMARY)
      
      if (this.message) {
        Text(this.message)
          .fontSize(14)
          .fontColor(Color.TEXT_GRAY)
          .margin({ top: 12 })
      }
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .backgroundColor(Color.BACKGROUND_BLACK)
  }
}

