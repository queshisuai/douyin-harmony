/**
 * ShopPage.ets
 * 
 * 商城页：显示商品列表
 */

import { AppBottomNavBar } from '../components/AppBottomNavBar';
import { Color } from '../common/constants/Color';

// 分类项
interface CategoryItem {
  id: string;
  name: string;
  icon: string;
}

// 商品项
interface ProductItem {
  id: string;
  title: string;
  price: string;
  originalPrice?: string;
  image: string;
  sales?: string;
  tag?: string;
}

@Entry
@Component
struct ShopPage {
  @State searchText: string = '';
  @State cartCount: number = 3;
  @State selectedCategory: string = '推荐';
  
  // 分类列表
  @State categoryList: CategoryItem[] = [
    { id: '1', name: '推荐', icon: '🏠' },
    { id: '2', name: '服饰', icon: '👕' },
    { id: '3', name: '美食', icon: '🍔' },
    { id: '4', name: '数码', icon: '📱' },
    { id: '5', name: '美妆', icon: '💄' },
    { id: '6', name: '家居', icon: '🎁' },
    { id: '7', name: '图书', icon: '📚' },
    { id: '8', name: '运动', icon: '🏋️' }
  ];
  
  // 限时秒杀商品
  @State flashSaleProducts: ProductItem[] = [
    { id: '1', title: '夏季短袖T恤男女同款纯棉', price: '¥89.9', originalPrice: '¥129.9', image: '👕' },
    { id: '2', title: '无线蓝牙耳机降噪运动耳机', price: '¥199', originalPrice: '¥299', image: '🎧' },
    { id: '3', title: '速溶咖啡三合一拿铁咖啡', price: '¥39.9', originalPrice: '¥59.9', image: '☕' },
    { id: '4', title: '畅销小说文学经典书籍', price: '¥29.9', originalPrice: '¥49.9', image: '📖' }
  ];
  
  // 推荐商品
  @State recommendProducts: ProductItem[] = [
    { id: '1', title: '运动跑步鞋男女款透气轻便', price: '¥259', sales: '已售 2.3万+', image: '👟', tag: '新品' },
    { id: '2', title: '笔记本电脑轻薄便携办公学习', price: '¥4299', sales: '已售 1.2万+', image: '💻', tag: '爆款' },
    { id: '3', title: '网红冰淇淋多种口味组合装', price: '¥39.9', sales: '已售 5.6万+', image: '🍦' },
    { id: '4', title: '游戏手柄兼容多平台无线', price: '¥189', sales: '已售 8.7千+', image: '🎮' },
    { id: '5', title: '进口红酒干红葡萄酒礼盒装', price: '¥129', sales: '已售 3.4万+', image: '🍷' },
    { id: '6', title: '懒人沙发榻榻米小户型客厅', price: '¥199', sales: '已售 4.5万+', image: '🛋️' }
  ];
  
  // 倒计时
  @State countdownHours: string = '02';
  @State countdownMinutes: string = '15';
  @State countdownSeconds: string = '38';

  aboutToAppear() {
    // 启动倒计时
    this.startCountdown();
  }

  startCountdown() {
    // 倒计时逻辑（简化版，实际应该使用定时器）
    setInterval(() => {
      let seconds = parseInt(this.countdownSeconds);
      let minutes = parseInt(this.countdownMinutes);
      let hours = parseInt(this.countdownHours);
      
      seconds--;
      if (seconds < 0) {
        seconds = 59;
        minutes--;
        if (minutes < 0) {
          minutes = 59;
          hours--;
          if (hours < 0) {
            hours = 0;
            minutes = 0;
            seconds = 0;
          }
        }
      }
      
      this.countdownHours = hours.toString().padStart(2, '0');
      this.countdownMinutes = minutes.toString().padStart(2, '0');
      this.countdownSeconds = seconds.toString().padStart(2, '0');
    }, 1000);
  }

  // 将商品列表分成2列的行
  getProductRows(): ProductItem[][] {
    const rows: ProductItem[][] = [];
    for (let i = 0; i < this.recommendProducts.length; i += 2) {
      rows.push(this.recommendProducts.slice(i, i + 2));
    }
    return rows;
  }

  build() {
    Column() {
      // 顶部导航栏
      this.buildTopNavBar()
      
      // 主内容区域
      Scroll() {
        Column() {
          // 搜索栏
          this.buildSearchBar()
          
          // 分类导航
          this.buildCategories()
          
          // 轮播图
          this.buildBanner()
          
          // 限时秒杀
          this.buildFlashSale()
          
          // 商品推荐
          this.buildRecommendSection()
        }
        .width('100%')
        .padding({ bottom: 20 })
      }
      .layoutWeight(1)
      .width('100%')
      .scrollBar(BarState.Auto)

      // 底部导航栏
      AppBottomNavBar({ currentTab: 'shop' })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.BACKGROUND_LIGHT)
  }

  // 构建顶部导航栏
  @Builder
  buildTopNavBar() {
    Row() {
      Row() {
        Text('🛍️')
          .fontSize(20)
          .margin({ right: 8 })
        
        Text('抖音商城')
          .fontSize(20)
          .fontColor(Color.TEXT_BLACK)
          .fontWeight(FontWeight.Bold)
      }
      
      Blank()
      
      Row() {
        // 搜索按钮
        Text('🔍')
          .fontSize(18)
          .fontColor(Color.TEXT_DARK_GRAY)
          .onClick(() => {
            // TODO: 搜索商品
          })
        
        // 通知按钮
        Text('🔔')
          .fontSize(18)
          .fontColor(Color.TEXT_DARK_GRAY)
          .margin({ left: 20 })
          .onClick(() => {
            // TODO: 查看通知
          })
        
        // 购物车按钮
        Stack() {
          Text('🛒')
            .fontSize(18)
            .fontColor(Color.TEXT_DARK_GRAY)
          
          if (this.cartCount > 0) {
            Text(this.cartCount.toString())
              .fontSize(11)
              .fontColor(Color.TEXT_WHITE)
              .padding({ left: 6, right: 6, top: 2, bottom: 2 })
              .backgroundColor(Color.PRIMARY)
              .borderRadius(8)
              .width(20)
              .textAlign(TextAlign.Center)
              .position({ x: 10, y: -5 })
          }
        }
        .margin({ left: 20 })
        .onClick(() => {
          // TODO: 打开购物车
        })
      }
    }
    .width('100%')
    .height(60)
    .padding({ left: 16, right: 16 })
    .justifyContent(FlexAlign.SpaceBetween)
    .alignItems(VerticalAlign.Center)
    .backgroundColor(Color.BACKGROUND_LIGHT)
  }

  // 构建搜索栏
  @Builder
  buildSearchBar() {
    Row() {
      Text('🔍')
        .fontSize(16)
        .fontColor(Color.TEXT_DARK_GRAY)
        .position({ x: 16, y: 0 })
      
      TextInput({ placeholder: '搜索商品', text: this.searchText })
        .layoutWeight(1)
        .height(44)
        .fontColor(Color.TEXT_BLACK)
        .backgroundColor(Color.BACKGROUND_LIGHT_GRAY)
        .borderRadius(22)
        .padding({ left: 44, right: 16 })
        .onChange((value: string) => {
          this.searchText = value;
        })
    }
    .width('100%')
    .padding(16)
    .backgroundColor(Color.BACKGROUND_LIGHT)
  }

  // 构建分类导航
  @Builder
  buildCategories() {
    Scroll() {
      Row({ space: 20 }) {
        ForEach(this.categoryList, (category: CategoryItem) => {
          Column() {
            Column() {
              Text(category.icon)
                .fontSize(20)
            }
            .width(48)
            .height(48)
            .borderRadius(24)
            .backgroundColor(this.selectedCategory === category.name ? Color.PRIMARY : Color.BACKGROUND_LIGHT_GRAY)
            .justifyContent(FlexAlign.Center)
            .margin({ bottom: 8 })
            
            Text(category.name)
              .fontSize(12)
              .fontColor(this.selectedCategory === category.name ? Color.PRIMARY : Color.TEXT_DARK_GRAY)
              .fontWeight(this.selectedCategory === category.name ? FontWeight.Bold : FontWeight.Normal)
          }
          .width(60)
          .alignItems(HorizontalAlign.Center)
          .onClick(() => {
            this.selectedCategory = category.name;
          })
        }, (category: CategoryItem) => category.id)
      }
      .padding({ left: 16, right: 16 })
    }
    .scrollable(ScrollDirection.Horizontal)
    .scrollBar(BarState.Off)
    .width('100%')
    .height(100)
    .backgroundColor(Color.BACKGROUND_LIGHT)
    .padding({ top: 16, bottom: 16 })
  }

  // 构建轮播图
  @Builder
  buildBanner() {
    Column() {
      Column() {
        Text('618大促狂欢')
          .fontSize(20)
          .fontColor(Color.TEXT_WHITE)
          .fontWeight(FontWeight.Bold)
          .margin({ bottom: 8 })
        
        Text('爆款直降，满299减50')
          .fontSize(14)
          .fontColor(Color.TEXT_WHITE)
          .opacity(0.9)
          .margin({ bottom: 16 })
        
        Button('立即抢购')
          .type(ButtonType.Normal)
          .backgroundColor(Color.BACKGROUND_LIGHT)
          .fontColor(Color.PRIMARY)
          .fontSize(14)
          .fontWeight(FontWeight.Bold)
          .height(32)
          .borderRadius(16)
          .padding({ left: 16, right: 16 })
          .onClick(() => {
            // TODO: 跳转到活动页面
          })
      }
      .width('100%')
      .height(160)
      .padding(24)
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Start)
      .backgroundColor(Color.PRIMARY)
      .borderRadius(12)
    }
    .width('100%')
    .padding({ left: 16, right: 16, bottom: 16 })
    .backgroundColor(Color.BACKGROUND_LIGHT)
  }

  // 构建限时秒杀
  @Builder
  buildFlashSale() {
    Column() {
      // 标题和倒计时
      Row() {
        Text('限时秒杀')
          .fontSize(18)
          .fontColor(Color.PRIMARY)
          .fontWeight(FontWeight.Bold)
        
        Blank()
        
        Row() {
          Text('距结束')
            .fontSize(14)
            .fontColor(Color.TEXT_WHITE)
            .fontWeight(FontWeight.Bold)
            .margin({ right: 4 })
          
          Text(this.countdownHours)
            .fontSize(14)
            .fontColor(Color.TEXT_WHITE)
            .fontWeight(FontWeight.Bold)
            .padding({ left: 4, right: 4, top: 2, bottom: 2 })
            .backgroundColor('#000000')
            .borderRadius(2)
          
          Text(':')
            .fontSize(14)
            .fontColor(Color.TEXT_WHITE)
            .fontWeight(FontWeight.Bold)
            .margin({ left: 2, right: 2 })
          
          Text(this.countdownMinutes)
            .fontSize(14)
            .fontColor(Color.TEXT_WHITE)
            .fontWeight(FontWeight.Bold)
            .padding({ left: 4, right: 4, top: 2, bottom: 2 })
            .backgroundColor('#000000')
            .borderRadius(2)
          
          Text(':')
            .fontSize(14)
            .fontColor(Color.TEXT_WHITE)
            .fontWeight(FontWeight.Bold)
            .margin({ left: 2, right: 2 })
          
          Text(this.countdownSeconds)
            .fontSize(14)
            .fontColor(Color.TEXT_WHITE)
            .fontWeight(FontWeight.Bold)
            .padding({ left: 4, right: 4, top: 2, bottom: 2 })
            .backgroundColor('#000000')
            .borderRadius(2)
        }
        .padding({ left: 8, right: 8, top: 4, bottom: 4 })
        .backgroundColor(Color.PRIMARY)
        .borderRadius(4)
      }
      .width('100%')
      .margin({ bottom: 16 })
      
      // 商品列表（横向滚动）
      Scroll() {
        Row({ space: 12 }) {
          ForEach(this.flashSaleProducts, (product: ProductItem) => {
            Column() {
              // 商品图片
              Column() {
                Text(product.image)
                  .fontSize(36)
                  .fontColor('#CCCCCC')
              }
              .width('100%')
              .height(120)
              .backgroundColor(Color.BACKGROUND_LIGHT_GRAY)
              .justifyContent(FlexAlign.Center)
              
              // 商品信息
              Column() {
                // 价格
                Row() {
                  Text(product.price)
                    .fontSize(16)
                    .fontColor(Color.PRIMARY)
                    .fontWeight(FontWeight.Bold)
                  
                  if (product.originalPrice) {
                    Text(product.originalPrice)
                      .fontSize(12)
                      .fontColor(Color.TEXT_DARK_GRAY)
                      .decoration({ type: TextDecorationType.LineThrough })
                      .margin({ left: 4 })
                  }
                }
                .width('100%')
                .margin({ bottom: 4 })
                
                // 标题
                Text(product.title)
                  .fontSize(13)
                  .fontColor(Color.TEXT_BLACK)
                  .maxLines(2)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                  .width('100%')
                  .margin({ bottom: 8 })
                
                // 购买按钮
                Button('立即抢购')
                  .type(ButtonType.Normal)
                  .backgroundColor(Color.PRIMARY)
                  .fontColor(Color.TEXT_WHITE)
                  .fontSize(12)
                  .width('100%')
                  .height(28)
                  .borderRadius(4)
                  .onClick(() => {
                    this.cartCount++;
                  })
              }
              .width('100%')
              .padding(12)
            }
            .width(120)
            .borderRadius(8)
            .backgroundColor(Color.BACKGROUND_LIGHT)
            .border({ width: 1, color: '#F0F0F0' })
          }, (product: ProductItem) => product.id)
        }
        .padding({ left: 16, right: 16 })
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .width('100%')
    }
    .width('100%')
    .padding(16)
    .margin({ top: 12, left: 16, right: 16 })
    .backgroundColor(Color.BACKGROUND_LIGHT)
    .borderRadius(12)
    .border({ width: 1, color: '#F0F0F0' })
  }

  // 构建商品推荐
  @Builder
  buildRecommendSection() {
    Column() {
      // 标题
      Row() {
        Text('猜你喜欢')
          .fontSize(18)
          .fontColor(Color.TEXT_BLACK)
          .fontWeight(FontWeight.Bold)
        
        Blank()
        
        Text('换一批')
          .fontSize(14)
          .fontColor(Color.TEXT_DARK_GRAY)
          .onClick(() => {
            // TODO: 刷新推荐商品
          })
      }
      .width('100%')
      .margin({ bottom: 16 })
      
      // 商品网格（使用Row和Column实现2列布局）
      Column() {
        ForEach(this.getProductRows(), (row: ProductItem[], rowIndex: number) => {
          Row({ space: 12 }) {
            ForEach(row, (product: ProductItem) => {
              Column() {
            Column() {
              // 商品图片
              Stack() {
                Column() {
                  Text(product.image)
                    .fontSize(48)
                    .fontColor('#CCCCCC')
                }
                .width('100%')
                .height(160)
                .backgroundColor(Color.BACKGROUND_LIGHT_GRAY)
                .justifyContent(FlexAlign.Center)
                
                // 标签
                if (product.tag) {
                  Text(product.tag)
                    .fontSize(10)
                    .fontColor(Color.TEXT_WHITE)
                    .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                    .backgroundColor(Color.PRIMARY)
                    .borderRadius(2)
                    .position({ x: 8, y: 8 })
                }
              }
              
              // 商品信息
              Column() {
                // 标题
                Text(product.title)
                  .fontSize(14)
                  .fontColor(Color.TEXT_BLACK)
                  .maxLines(2)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                  .width('100%')
                  .margin({ bottom: 8 })
                
                // 价格
                Text(product.price)
                  .fontSize(16)
                  .fontColor(Color.PRIMARY)
                  .fontWeight(FontWeight.Bold)
                  .margin({ bottom: 8 })
                
                // 销量
                if (product.sales) {
                  Text(product.sales)
                    .fontSize(12)
                    .fontColor(Color.TEXT_DARK_GRAY)
                    .margin({ bottom: 12 })
                }
                
                // 加入购物车按钮
                Button('加入购物车')
                  .type(ButtonType.Normal)
                  .backgroundColor(Color.BACKGROUND_LIGHT)
                  .fontColor(Color.PRIMARY)
                  .fontSize(12)
                  .width('100%')
                  .height(28)
                  .border({ width: 1, color: Color.PRIMARY })
                  .borderRadius(4)
                  .onClick(() => {
                    this.cartCount++;
                  })
              }
              .width('100%')
              .padding(12)
            }
            .width('100%')
            .borderRadius(8)
            .backgroundColor(Color.BACKGROUND_LIGHT)
            .border({ width: 1, color: '#F0F0F0' })
          }
          .layoutWeight(1)
          }, (product: ProductItem) => product.id)
          }
          .width('100%')
          .margin({ bottom: 12 })
        }, (row: ProductItem[], rowIndex: number) => rowIndex.toString())
      }
      .width('100%')
      
      // 加载更多
      Row() {
        Text('🔄 加载更多')
          .fontSize(14)
          .fontColor(Color.TEXT_DARK_GRAY)
      }
      .width('100%')
      .height(50)
      .justifyContent(FlexAlign.Center)
      .margin({ top: 20 })
      .onClick(() => {
        // TODO: 加载更多商品
      })
    }
    .width('100%')
    .padding(16)
    .margin({ top: 12, left: 16, right: 16 })
    .backgroundColor(Color.BACKGROUND_LIGHT)
    .borderRadius(12)
    .border({ width: 1, color: '#F0F0F0' })
  }
}

