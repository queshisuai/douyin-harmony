/**
 * Index.ets
 * 
 * 启动页，应用启动后自动跳转到主页（HomePage）
 * 可以在这里进行初始化检查、权限申请等操作
 */

import router from '@ohos.router';
import { Router } from '../router/Router';

@Entry
@Component
struct Index {
  aboutToAppear() {
    // 延迟500ms后跳转到主页，提供启动页显示时间
    setTimeout(() => {
      router.replaceUrl({ url: 'pages/HomePage' });
    }, 500);
  }

  build() {
    Column() {
      // 启动页UI（显示抖音Logo）
      Image($r('app.media.douyin'))
        .width(120)
        .height(120)
        .objectFit(ImageFit.Contain)
        .margin({ bottom: 20 })
      
      Text('douyinHarmony')
        .fontSize(24)
        .fontColor('#FFFFFF')
        .fontWeight(FontWeight.Bold)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .backgroundColor('#000000')
  }
}

