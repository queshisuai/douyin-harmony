/**
 * AppBottomNavBar.ets
 * 
 * 应用底部导航栏组件（统一使用）
 * 首页、商城、+、消息、我
 */

import router from '@ohos.router';

type NavTab = 'home' | 'shop' | 'publish' | 'message' | 'mine';

@Component
export struct AppBottomNavBar {
  @Prop currentTab: NavTab = 'home';

  build() {
    Column() {
      Row() {
        this.navItem('首页', 'home')
        this.navItem('商城', 'shop')
        // 中间的发布按钮（特殊样式）
        Column() {
          Text('+')
            .fontSize(35)
            .fontColor('#FFFFFF')
            .fontWeight(FontWeight.Bold)
        }
        .width(35)
        .height(40)
        .borderRadius(20)
        .backgroundColor('#FF0000') // 红色背景，突出显示
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .margin({ top: -8 }) // 向上偏移，突出显示
        .onClick(() => {
          console.info('[AppBottomNavBar] 点击发布按钮');
          router.pushUrl({ url: 'pages/PublishPage' }).then(() => {
            console.info('[AppBottomNavBar] 成功跳转到发布页面');
          }).catch((err: Error) => {
            console.error('[AppBottomNavBar] 跳转失败:', err);
            // 如果pushUrl失败，尝试使用replaceUrl
            router.replaceUrl({ url: 'pages/PublishPage' }).catch((err2: Error) => {
              console.error('[AppBottomNavBar] 替换路由也失败:', err2);
            });
          });
        })
        this.navItem('消息', 'message')
        this.navItem('我', 'mine')
      }
      .justifyContent(FlexAlign.SpaceAround)
      .alignItems(VerticalAlign.Center)
      .width('100%')
      .height(56)
      .padding({ top: 10, bottom: 10 })
    }
    .width('100%')
    .backgroundColor('#E0000000')
    .padding({ bottom: 0 }) // 移除底部 padding，紧贴屏幕底部
  }

  @Builder navItem(text: string, tab: NavTab) {
    Column() {
      Text(text)
        .fontColor(this.currentTab === tab ? '#FF0000' : '#99FFFFFF')
        .fontSize(12)
        .fontWeight(this.currentTab === tab ? FontWeight.Bold : FontWeight.Normal)
      // 激活状态下显示下划线（更明显的样式）
      if (this.currentTab === tab) {
        Blank()
          .width(24)
          .height(3)
          .backgroundColor('#FF0000')
          .borderRadius(1.5)
          .margin({ top: 6 })
      } else {
        // 非激活状态也占位，保持布局一致
        Blank()
          .width(24)
          .height(3)
          .margin({ top: 6 })
      }
    }
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .onClick(() => {
      this.navigateToTab(tab);
    })
  }

  navigateToTab(tab: NavTab) {
    switch (tab) {
      case 'home':
        router.replaceUrl({ url: 'pages/HomePage' }).catch((err: Error) => {
          console.error('[AppBottomNavBar] Failed to navigate:', err);
        });
        break;
      case 'shop':
        router.replaceUrl({ url: 'pages/ShopPage' }).catch((err: Error) => {
          console.error('[AppBottomNavBar] Failed to navigate:', err);
        });
        break;
      case 'message':
        router.replaceUrl({ url: 'pages/MessagePage' }).catch((err: Error) => {
          console.error('[AppBottomNavBar] Failed to navigate:', err);
        });
        break;
      case 'mine':
        router.replaceUrl({ url: 'pages/MinePage' }).catch((err: Error) => {
          console.error('[AppBottomNavBar] Failed to navigate:', err);
        });
        break;
    }
  }
}

