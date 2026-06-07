/**
 * DiscoverPage.ets
 * 
 * 发现页：包含搜索功能和关注推荐
 * 用户可以在这里搜索内容、发现热门视频和关注感兴趣的用户
 */

import { AppBottomNavBar } from '../components/AppBottomNavBar';
import { Color } from '../common/constants/Color';

@Entry
@Component
struct DiscoverPage {
  @State searchText: string = '';

  build() {
    Column() {
      // 搜索栏
      Row() {
        TextInput({ placeholder: '搜索用户、视频' })
          .layoutWeight(1)
          .height(40)
          .backgroundColor(Color.SEARCH_BG)
          .borderRadius(20)
          .padding({ left: 15, right: 15 })
          .onChange((value: string) => {
            this.searchText = value;
          })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 10, bottom: 10 })
      .backgroundColor(Color.BACKGROUND_BLACK)

      // 内容区域（预留）
      Column() {
        Text('发现页内容')
          .fontSize(16)
          .fontColor(Color.TEXT_WHITE)
      }
      .layoutWeight(1)
      .width('100%')
      .justifyContent(FlexAlign.Center)

      // 底部导航栏（发现页不在主导航中，使用首页作为默认）
      AppBottomNavBar({ currentTab: 'home' })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.BACKGROUND_BLACK)
  }
}

