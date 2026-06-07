/**
 * MinePage.ets
 * 
 * 个人主页：显示用户个人信息、作品、收藏等
 * 用户可以在这里查看和编辑个人资料
 */

import { AppBottomNavBar } from '../components/AppBottomNavBar';
import { Color } from '../common/constants/Color';
import { User } from '../model/User';
import { Video } from '../model/Video';
import { UserService, VideoService, AuthService } from '../services/ApiService';
import router from '@ohos.router';
import { StorageUtil } from '../common/utils/storage';
import picker from '@ohos.file.picker';
import common from '@ohos.app.ability.common';

// 内容标签类型
type ContentTab = 'works' | 'recommend' | 'favorite' | 'liked';

// 统计数据接口
interface UserStats {
  likeCount: number;      // 获赞
  mutualFollow: number;   // 互关
  following: number;      // 关注
  followers: number;      // 粉丝
}

@Entry
@Component
struct MinePage {
  @StorageLink('userInfo') userInfo: User | null = null;
  @StorageLink('isLogin') isLogin: boolean = false;
  // 是否有待刷新作品列表的信号（发布视频后）
  @State pendingWorksRefresh: boolean = false;
  
  // 当前选中的内容标签
  @State currentTab: ContentTab = 'works';
  
  // 用户统计数据
  @State userStats: UserStats = {
    likeCount: 0,
    mutualFollow: 0,
    following: 0,
    followers: 0
  };
  
  // 抖音号（可以从用户信息中获取或生成）
  @State douyinId: string = '349842212';
  
  // 用户作品列表
  @State worksList: Video[] = [];
  @State worksLoading: boolean = false;
  @State worksError: string | null = null;
  @StorageLink('worksRefreshTick') worksRefreshTick: number = 0;
  
  // 用户点赞的视频列表
  @State likedList: Video[] = [];
  @State likedLoading: boolean = false;
  @State likedError: string | null = null;
  @StorageLink('likedListRefreshTick') likedListRefreshTick: number = 0;
  private lastLikedRefreshTick: number = 0;
  @State showSignatureDialog: boolean = false;
  @State signatureInput: string = '';
  @State savingSignature: boolean = false;
  // 改为整页模式
  @State searchInput: string = '';
  @State searchKeyword: string = '';
  @State showSearchPage: boolean = false;
  @State showMenuDialog: boolean = false;
  @State showDeleteDialog: boolean = false;
  @State deleteTargetId: number = -1;
  @State deleting: boolean = false;
  // 添加朋友弹窗
  @State showAddFriendDialog: boolean = false;
  @State addFriendDouyinId: string = '';
  @State addingFriend: boolean = false;
  @State addFriendError: string = '';
  // 菜单动画（右侧抽屉）
  @State contentShiftX: number = 0;
  @State menuOffsetX: number = 400;
  @State maskOpacity: number = 0;
  // 头像上传相关
  @State uploadingAvatar: boolean = false;
  @State avatarUploadProgress: number = 0;
  private lastLoadTimestamp: number = 0;
  private lastIsLogin: boolean = false;
  private lastRefreshTick: number = 0;
  private lastUserId: number = -1; // 记录上次加载的用户ID，确保登录后立刻刷新
  private lastUserFetchTs: number = 0; // 控制 /auth/me 拉取频率

  private menuItems: string[] = [
    '我的订单',
    '我的钱包',
    '签到领积分',
    '观看历史',
    '离线缓存',
    '稍后再看',
    '抖音创作者中心',
    '我的客服',
    '我的二维码',
    '未成年人模式',
    '清理缓存',
    '切换账号',
    '退出登录'
  ];

  // 页面重新显示（从其他页面返回）时补偿刷新
  onPageShow() {
    // 检查是否有刷新信号（发布视频后触发）
    const currentRefreshTick = AppStorage.get<number>('worksRefreshTick') || 0;
    if (currentRefreshTick !== this.lastRefreshTick) {
      console.info('[MinePage] 检测到刷新信号，刷新作品列表');
      this.lastRefreshTick = currentRefreshTick;
      this.pendingWorksRefresh = true;
      if (this.isLogin && this.currentTab === 'works') {
        this.loadWorks(true);
        this.pendingWorksRefresh = false;
      }
    } else if (this.isLogin && this.currentTab === 'works') {
      // 如果还没加载到数据或最近用户切换，强制刷新
      if (this.worksList.length === 0 || this.getCurrentUserId() !== this.lastUserId) {
        this.lastUserId = this.getCurrentUserId();
        this.loadWorks(true);
      }
    }
    // 回到页面时强制拉取一次最新用户信息，确保互关/获赞最新
    this.refreshUserInfoFromServer(true);
  }

  // 安全获取当前用户ID，兼容 number/string，无法解析则返回 -1
  private getCurrentUserId(): number {
    const rawId = this.userInfo ? (this.userInfo.id as number | string | undefined) : undefined;
    if (typeof rawId === 'number') {
      return rawId;
    }
    if (typeof rawId === 'string') {
      const parsed = Number(rawId);
      return isNaN(parsed) ? -1 : parsed;
    }
    return -1;
  }

  aboutToAppear() {
    // 从用户信息中更新统计数据
    this.syncUserStatsFromUserInfo();
    // 首次出现时强制刷新用户信息，拿到互关/获赞最新
    this.refreshUserInfoFromServer(true);
    if (this.userInfo?.douyinId) {
      this.douyinId = this.userInfo.douyinId;
    }
    // 页面显示时，如果已登录且在作品标签，自动刷新
    if (this.isLogin && this.currentTab === 'works') {
      this.lastUserId = this.getCurrentUserId();
      this.loadWorks(true);
    }
  }

  aboutToUpdate() {
    // 监听登录状态变化
    if (this.isLogin !== this.lastIsLogin) {
      this.lastIsLogin = this.isLogin;
      if (this.isLogin && this.currentTab === 'works') {
        // 登录状态变为已登录，立刻刷新
        this.lastUserId = this.getCurrentUserId();
        this.loadWorks(true);
      } else if (!this.isLogin) {
        // 退出登录时清理数据
        this.lastUserId = -1;
        this.worksList = [];
        this.worksError = null;
      }
    }
    // 监听用户信息变化（尤其是首次登录后 userInfo.id 才可用）
    const currentUserId = this.getCurrentUserId();
    if (currentUserId !== this.lastUserId) {
      this.lastUserId = currentUserId;
      if (this.isLogin && currentUserId > 0 && this.currentTab === 'works') {
        this.loadWorks(true);
      }
    }
    // 同步统计数据
    this.syncUserStatsFromUserInfo();
    // 每次状态刷新时尽量获取一次最新用户信息（带频率限制）
    this.refreshUserInfoFromServer(false);
    // 监听外部刷新信号（发布视频后触发）
    if (this.worksRefreshTick !== this.lastRefreshTick) {
      console.info('[MinePage] 🔄 检测到刷新信号变化:', {
        oldTick: this.lastRefreshTick,
        newTick: this.worksRefreshTick,
        isLogin: this.isLogin,
        currentTab: this.currentTab
      });
      this.lastRefreshTick = this.worksRefreshTick;
      this.pendingWorksRefresh = true;
      if (this.isLogin && this.currentTab === 'works') {
        console.info('[MinePage] ✅ 触发作品列表刷新');
        this.loadWorks(true);
        this.pendingWorksRefresh = false;
      }
    }
    // 监听喜欢列表刷新信号（当用户点赞/取消点赞时触发）
    if (this.likedListRefreshTick !== this.lastLikedRefreshTick) {
      this.lastLikedRefreshTick = this.likedListRefreshTick;
      if (this.isLogin && this.currentTab === 'liked') {
        this.loadLikedVideos(true);
      }
    }
  }
  
  /**
   * 加载用户点赞的视频列表
   */
  async loadLikedVideos(force: boolean = false) {
    if (!this.isLogin) {
      console.warn('[MinePage] 用户未登录，无法加载点赞视频');
      this.likedError = '请先登录';
      return;
    }

    this.likedLoading = true;
    this.likedError = null;
    
    try {
      console.info('[MinePage] 开始加载用户点赞视频');
      const response = await VideoService.getLikedVideos({
        page: 1,
        pageSize: 50
      });
      
      if (response.code === 200 && response.data) {
        this.likedList = response.data;
        console.info(`[MinePage] ✅ 点赞视频加载成功: count=${this.likedList.length}`);
      } else {
        this.likedError = response.message || '加载失败';
        console.error(`[MinePage] ❌ 点赞视频加载失败: code=${response.code}, message=${this.likedError}`);
      }
    } catch (error) {
      const err = error as Error;
      this.likedError = err.message || '网络错误';
      console.error(`[MinePage] 点赞视频加载异常:`, err);
    } finally {
      this.likedLoading = false;
    }
  }

  /**
   * 加载用户作品列表
   */
  async loadWorks(force: boolean = false) {
    const userId = this.getCurrentUserId();
    if (userId <= 0) {
      console.warn('[MinePage] 用户未登录，无法加载作品');
      this.worksError = '请先登录';
      return;
    }
    // 避免过于频繁的重复加载
    const now = Date.now();
    if (!force && now - this.lastLoadTimestamp < 1000) {
      return;
    }
    this.lastLoadTimestamp = now;

    this.worksLoading = true;
    this.worksError = null;
    
    try {
      console.info(`[MinePage] 开始加载用户作品: userId=${userId}`);
      const response = await UserService.getUserVideos(String(userId), {
        page: 1,
        pageSize: 50  // 加载更多作品
      });
      
      if (response.code === 200 && response.data) {
        this.worksList = response.data;
        console.info(`[MinePage] ✅ 作品加载成功: count=${this.worksList.length}`);
        // 调试：打印所有作品的封面信息
        if (this.worksList.length > 0) {
          this.worksList.forEach((video: Video, index: number) => {
            console.info(`[MinePage] 作品 #${index + 1}: id=${video.id}, coverUrl="${video.coverUrl}", coverUrl类型=${typeof video.coverUrl}, coverUrl长度=${video.coverUrl?.length || 0}, title=${video.title}`);
            if (video.coverUrl && video.coverUrl.length > 0) {
              const fullUrl = this.getFullCoverUrl(video.coverUrl);
              console.info(`[MinePage]   完整封面URL: ${fullUrl}`);
            } else {
              console.warn(`[MinePage]   ⚠️ 封面URL为空或无效`);
            }
          });
        }
      } else {
        this.worksError = response.message || '加载失败';
        console.error(`[MinePage] ❌ 作品加载失败: code=${response.code}, message=${this.worksError}`);
        // 如果是404错误，提供更详细的提示
        if (response.code === 404) {
          console.error(`[MinePage] 接口不存在，请检查后端是否实现了以下接口之一：
            1. GET /api/videos/list?authorId=${userId}
            2. GET /api/users/${userId}/videos`);
        }
      }
    } catch (error) {
      const err = error as Error;
      this.worksError = err.message || '网络错误';
      console.error(`[MinePage] 作品加载异常:`, err);
    } finally {
      this.worksLoading = false;
    }
  }

  build() {
    Stack() {
      // 主内容或搜索页
      if (this.showSearchPage) {
        this.buildSearchPage();
      } else {
        // 主内容支持轻微左移
        Stack() {
          Column() {
            this.buildMainContent();
          }
          
          // 菜单打开时，在主内容上添加灰色透明图层
          if (this.showMenuDialog) {
            Column() {
            }
            .width('100%')
            .height('100%')
            .backgroundColor(this.getContentMaskColor())
            .hitTestBehavior(HitTestMode.Transparent)
            .zIndex(1)
          }
        }
        .translate({ x: this.contentShiftX, y: 0 })
      }

      // 覆盖层（按顺序叠加）
      if (this.showMenuDialog) {
        this.buildMenuDialog();
      }
      if (this.showDeleteDialog) {
        this.buildDeleteDialog();
      }
      if (this.showSignatureDialog) {
        this.buildSignatureDialog();
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.BACKGROUND_LIGHT)
  }

  @Builder
  buildMainContent() {
    Column() {
      if (this.isLogin && this.userInfo) {
        // 已登录状态
        Column() {
          // 顶部导航栏
          this.buildTopNavBar()
          
          // 可滚动内容区域（占据剩余空间，为底部导航栏留出空间）
          Scroll() {
            Column() {
              // 用户信息区域
              this.buildUserInfo()
              
              // 数据统计栏
              this.buildStatsBar()
              
              // 个人简介区域
              this.buildSignatureArea()
              
              // 功能入口栏
              this.buildFunctionBar()
              
              // 内容标签栏
              this.buildContentTabs()
              
              // 内容区域
              this.buildContentArea()
            }
            .width('100%')
            .padding({ bottom: 20 }) // 底部padding，确保内容不被底部导航栏遮挡
          }
          .layoutWeight(1) // 占据剩余空间
          .width('100%')
          .scrollBar(BarState.Auto)
          .scrollable(ScrollDirection.Vertical) // 明确指定垂直滚动
        }
        .layoutWeight(1) // 内容区域占据剩余空间
        .width('100%')
      } else {
        // 未登录状态
        Column() {
          Text('请先登录')
            .fontSize(18)
            .fontColor(Color.TEXT_BLACK)
            .fontWeight(FontWeight.Medium)
            .margin({ bottom: 24 })
          
          Button('立即登录')
            .type(ButtonType.Normal)
            .backgroundColor(Color.PRIMARY)
            .fontColor(Color.TEXT_WHITE)
            .fontSize(16)
            .width(200)
            .height(44)
            .borderRadius(22)
            .onClick(() => {
              console.info('[MinePage] 点击立即登录按钮');
              router.pushUrl({ 
                url: 'pages/LoginPage',
                params: {}
              }).then(() => {
                console.info('[MinePage] 成功跳转到登录页面');
              }).catch((err: Error) => {
                console.error('[MinePage] 跳转失败:', err);
                // 如果路由失败，尝试使用 replaceUrl
                router.replaceUrl({ url: 'pages/LoginPage' }).catch((err2: Error) => {
                  console.error('[MinePage] 替换路由也失败:', err2);
                });
              });
            })
        }
        .layoutWeight(1) // 占据剩余空间
        .width('100%')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      }

      // 底部导航栏（固定高度，不被内容遮挡）
      AppBottomNavBar({ currentTab: 'mine' })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.BACKGROUND_LIGHT)
  }

  // 构建顶部导航栏
  @Builder
  buildTopNavBar() {
    Row() {
      Text('我')
        .fontSize(18)
        .fontColor(Color.TEXT_BLACK)
        .fontWeight(FontWeight.Medium)
      
      Blank()
      
      Row() {
        // 搜索按钮
        Column() {
          Text('🔍')
            .fontSize(20)
        }
        .width(40)
        .height(40)
        .borderRadius(20)
        .backgroundColor(Color.BACKGROUND_LIGHT_GRAY)
        .justifyContent(FlexAlign.Center)
        .onClick(() => {
          this.openSearch();
        })
        
        // 菜单按钮
        Button('☰')
          .type(ButtonType.Normal)
          .width(40)
          .height(40)
          .borderRadius(20)
          .backgroundColor(Color.BACKGROUND_LIGHT_GRAY)
          .fontColor(Color.TEXT_DARK)
          .fontSize(20)
          .margin({ left: 16 })
          .onClick(() => {
            console.info('[MinePage] 点击菜单按钮');
            this.openMenu();
          })
      }
    }
    .width('100%')
    .height(56)
    .padding({ left: 16, right: 16 })
    .justifyContent(FlexAlign.SpaceBetween)
    .alignItems(VerticalAlign.Center)
    .backgroundColor(Color.BACKGROUND_LIGHT)
    .border({ width: { bottom: 1 }, color: '#E0E0E0' })
  }

  // 构建用户信息区域
  @Builder
  buildUserInfo() {
    Row() {
      // 头像区域（可点击更换）
      Stack() {
        if (this.userInfo?.avatar && this.userInfo.avatar.length > 0) {
          // 支持网络头像 URL（自动处理相对路径）
          Image(this.getFullAvatarUrl(this.userInfo.avatar))
            .width(80)
            .height(80)
            .borderRadius(40)
            .objectFit(ImageFit.Cover)
            .alt($r('app.media.avatar_default'))
            .onError(() => {
              // 在回调中使用可选链操作符，确保安全访问
              const avatar = this.userInfo?.avatar;
              if (avatar) {
                console.warn(`[MinePage] 头像加载失败: ${this.getFullAvatarUrl(avatar)}`);
              } else {
                console.warn(`[MinePage] 头像加载失败: userInfo 或 avatar 为空`);
              }
            })
        } else {
          // 默认头像（使用渐变色背景和首字母，参考HTML样式）
          // 使用Stack实现渐变效果（粉色到橙色）
          Stack() {
            // 渐变背景层
            Column()
              .width(80)
              .height(80)
              .borderRadius(40)
              .backgroundColor('#FF0050') // 主色：抖音红
            
            // 渐变叠加层（模拟渐变效果）
            Column()
              .width(80)
              .height(80)
              .borderRadius(40)
              .backgroundColor('#FFAA00')
              .opacity(0.5)
            
            // 文字层
            Column() {
              Text(this.userInfo?.nickname?.charAt(0)?.toUpperCase() || 'U')
                .fontSize(32)
                .fontColor(Color.TEXT_WHITE)
                .fontWeight(FontWeight.Bold)
            }
            .width(80)
            .height(80)
            .justifyContent(FlexAlign.Center)
          }
          .width(80)
          .height(80)
        }
        
        // 上传中遮罩层
        if (this.uploadingAvatar) {
          Column() {
            LoadingProgress()
              .width(30)
              .height(30)
              .color(Color.TEXT_WHITE)
            if (this.avatarUploadProgress > 0) {
              Text(`${this.avatarUploadProgress}%`)
                .fontSize(10)
                .fontColor(Color.TEXT_WHITE)
                .margin({ top: 4 })
            }
          }
          .width(80)
          .height(80)
          .borderRadius(40)
          .backgroundColor('#00000080')
          .justifyContent(FlexAlign.Center)
        }
      }
      .width(80)
      .height(80)
      .margin({ right: 16 })
      .onClick(() => {
        if (!this.uploadingAvatar) {
          this.selectAvatar();
        }
      })
      
      // 用户信息
      Column() {
        Text(this.userInfo?.nickname || '用户')
          .fontSize(20)
          .fontColor(Color.TEXT_BLACK)
          .fontWeight(FontWeight.Bold)
        
        Text(`抖音号：${this.userInfo?.douyinId || this.douyinId}`)
          .fontSize(14)
          .fontColor(Color.TEXT_DARK_GRAY)
          .margin({ top: 4 })
        
        Button('添加朋友')
          .type(ButtonType.Normal)
          .backgroundColor(Color.PRIMARY)
          .fontColor(Color.TEXT_WHITE)
          .fontSize(12)
          .height(28)
          .margin({ top: 8 })
          .onClick(() => {
            this.showAddFriendDialog = true;
            this.addFriendDouyinId = '';
            this.addFriendError = '';
          })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 20, bottom: 20 })

    // 添加朋友输入区域（内联弹出）
    if (this.showAddFriendDialog) {
      Column() {
        Text('通过抖音号添加朋友')
          .fontSize(16)
          .fontColor(Color.TEXT_BLACK)
          .fontWeight(FontWeight.Bold)
          .margin({ bottom: 12 })
        
        TextInput({ placeholder: '输入对方抖音号', text: this.addFriendDouyinId })
          .width('100%')
          .height(44)
          .backgroundColor(Color.BACKGROUND_LIGHT)
          .borderRadius(8)
          .border({ width: 1, color: '#E0E0E0' })
          .padding({ left: 12, right: 12 })
          .fontColor(Color.TEXT_BLACK)
          .placeholderColor(Color.TEXT_DARK_GRAY)
          .onChange((value: string) => {
            this.addFriendDouyinId = value;
            this.addFriendError = '';
          })
        
        if (this.addFriendError) {
          Text(this.addFriendError)
            .fontSize(12)
            .fontColor('#FF3B30')
            .margin({ top: 8 })
        }
        
        Row() {
          Button(this.addingFriend ? '添加中...' : '取消')
            .type(ButtonType.Normal)
            .backgroundColor(Color.BACKGROUND_LIGHT_GRAY)
            .fontColor(Color.TEXT_BLACK)
            .layoutWeight(1)
            .enabled(!this.addingFriend)
            .onClick(() => {
              this.showAddFriendDialog = false;
              this.addFriendError = '';
            })
          
          Button(this.addingFriend ? '添加中...' : '确定添加')
            .type(ButtonType.Normal)
            .backgroundColor(Color.PRIMARY)
            .fontColor(Color.TEXT_WHITE)
            .layoutWeight(1)
            .margin({ left: 12 })
            .enabled(!this.addingFriend)
            .onClick(() => {
              this.addFriendByDouyinId();
            })
        }
        .margin({ top: 12 })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 0, bottom: 12 })
    }
  }

  // 构建数据统计栏
  @Builder
  buildStatsBar() {
    Row() {
      this.statItem(this.userStats.likeCount.toString(), '获赞')
      this.statItem(this.userStats.mutualFollow.toString(), '互关')
      this.statItem(this.userStats.following.toString(), '关注')
      this.statItem(this.userStats.followers.toString(), '粉丝')
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 20, bottom: 20 })
    .border({ width: { bottom: 1 }, color: '#E0E0E0' })
  }

  @Builder
  statItem(value: string, label: string) {
    Column() {
      Text(value)
        .fontSize(20)
        .fontColor(Color.TEXT_BLACK)
        .fontWeight(FontWeight.Bold)
      
      Text(label)
        .fontSize(12)
        .fontColor(Color.TEXT_DARK_GRAY)
        .margin({ top: 4 })
    }
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
    .onClick(() => {
      // TODO: 跳转到对应的详情页面
    })
  }

  // 构建个人简介区域
  @Builder
  buildSignatureArea() {
    Column() {
      Row() {
        Text(this.userInfo?.signature || '点击添加介绍，让大家认识你...')
          .fontSize(14)
          .fontColor(this.userInfo?.signature ? Color.TEXT_DARK : Color.TEXT_DARK_GRAY)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
        
        Text('✏️')
          .fontSize(18)
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)
      .onClick(() => {
        this.openSignatureEditor();
      })
      
      Button('添加性别等标签')
        .type(ButtonType.Normal)
        .backgroundColor(Color.BACKGROUND_LIGHT)
        .fontColor(Color.TEXT_DARK_GRAY)
        .fontSize(12)
        .height(28)
        .margin({ top: 12 })
        .onClick(() => {
          // TODO: 添加标签
        })
    }
    .width('100%')
    .padding(16)
    .margin({ top: 20, left: 16, right: 16 })
    .backgroundColor(Color.BACKGROUND_LIGHT)
    .borderRadius(12)
    .border({ width: 1, color: '#E0E0E0' })
  }

  // 构建功能入口栏
  @Builder
  buildFunctionBar() {
    Column() {
      Text('常用功能')
        .fontSize(16)
        .fontColor(Color.TEXT_BLACK)
        .fontWeight(FontWeight.Medium)
        .margin({ bottom: 16 })
        .alignSelf(ItemAlign.Start)
      
      Row() {
        this.functionItem('我的订单', 'shopping')
        this.functionItem('观看历史', 'history')
        this.functionItem('我的钱包', 'wallet')
        this.functionItem('稍后再看', 'clock')
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceAround)
      
      Button('全部功能')
        .type(ButtonType.Normal)
        .backgroundColor(Color.BACKGROUND_LIGHT)
        .fontColor(Color.TEXT_DARK_GRAY)
        .fontSize(12)
        .height(32)
        .margin({ top: 16 })
        .onClick(() => {
          // TODO: 显示全部功能
        })
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 20, bottom: 20 })
  }

  @Builder
  functionItem(label: string, icon: string) {
    Column() {
      Column() {
        Text(this.getFunctionIcon(icon))
          .fontSize(20)
          .fontColor(Color.TEXT_DARK)
      }
      .width(48)
      .height(48)
      .borderRadius(12)
      .backgroundColor(Color.BACKGROUND_LIGHT_GRAY)
      .justifyContent(FlexAlign.Center)
      
      Text(label)
        .fontSize(12)
        .fontColor(Color.TEXT_DARK_GRAY)
        .margin({ top: 8 })
    }
    .onClick(() => {
      // TODO: 跳转到对应功能页面
    })
  }

  getFunctionIcon(icon: string): string {
    const iconMap: Record<string, string> = {
      'shopping': '🛍️',
      'history': '📜',
      'wallet': '💰',
      'clock': '⏰'
    };
    return iconMap[icon] || '📱';
  }

  // 构建内容标签栏
  @Builder
  buildContentTabs() {
    Row() {
      this.contentTab('作品', 'works')
      this.contentTab('收藏', 'favorite')
      this.contentTab('喜欢', 'liked')
    }
    .width('100%')
    .height(48)
    .backgroundColor(Color.BACKGROUND_LIGHT)
    .border({ width: { bottom: 1 }, color: '#E0E0E0' })
  }

  @Builder
  contentTab(label: string, tab: ContentTab) {
    Column() {
      Text(label)
        .fontSize(16)
        .fontColor(this.currentTab === tab ? Color.TEXT_BLACK : Color.TEXT_DARK_GRAY)
        .fontWeight(this.currentTab === tab ? FontWeight.Bold : FontWeight.Normal)
      
      if (this.currentTab === tab) {
        Blank()
          .width(20)
          .height(3)
          .backgroundColor(Color.PRIMARY)
          .borderRadius(2)
          .margin({ top: 4 })
      }
    }
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
    .onClick(() => {
      this.currentTab = tab;
      // 切换到作品标签时，加载作品列表
      if (tab === 'works') {
        if (this.pendingWorksRefresh || (this.worksList.length === 0 && !this.worksLoading)) {
          this.loadWorks(true);
          this.pendingWorksRefresh = false;
        }
      }
      // 切换到喜欢标签时，加载点赞视频列表
      if (tab === 'liked' && this.likedList.length === 0 && !this.likedLoading) {
        this.loadLikedVideos();
      }
    })
  }

  // 构建内容区域
  @Builder
  buildContentArea() {
    Column() {
      if (this.currentTab === 'works') {
        this.buildWorksContent()
      } else if (this.currentTab === 'recommend') {
        this.buildRecommendContent()
      } else if (this.currentTab === 'favorite') {
        this.buildFavoriteContent()
      } else if (this.currentTab === 'liked') {
        this.buildLikedContent()
      }
    }
    .width('100%')
    .padding({ top: 20, bottom: 20 }) // 调整padding，移除layoutWeight避免布局冲突
  }

  @Builder
  buildWorksContent() {
    if (this.worksLoading) {
      // 加载中状态
      Column() {
        LoadingProgress()
          .width(40)
          .height(40)
          .color(Color.PRIMARY)
        
        Text('加载中...')
          .fontSize(14)
          .fontColor(Color.TEXT_DARK_GRAY)
          .margin({ top: 16 })
      }
      .width('100%')
      .height(200)
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
    } else if (this.worksError) {
      // 错误状态
      Column() {
        Text('📶')
          .fontSize(64)
        
        Text('加载失败')
          .fontSize(18)
          .fontColor(Color.TEXT_BLACK)
          .fontWeight(FontWeight.Bold)
          .margin({ top: 16 })
        
        Text(this.worksError)
          .fontSize(14)
          .fontColor(Color.TEXT_DARK_GRAY)
          .margin({ top: 8, bottom: 24 })
        
        Button('重试')
          .type(ButtonType.Normal)
          .backgroundColor(Color.PRIMARY)
          .fontColor(Color.TEXT_WHITE)
          .fontSize(14)
          .height(36)
          .onClick(() => {
            this.loadWorks();
          })
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      .padding(20)
    } else if (this.getFilteredWorks().length === 0) {
      // 空状态
      Column() {
        Text(this.searchKeyword ? '🔍' : '📹')
          .fontSize(64)
        
        Text(this.searchKeyword ? '没有匹配的作品' : '还没有作品')
          .fontSize(18)
          .fontColor(Color.TEXT_BLACK)
          .fontWeight(FontWeight.Bold)
          .margin({ top: 16 })
        
        Text(this.searchKeyword ? '换个关键词试试' : '快去发布你的第一个作品吧！')
          .fontSize(14)
          .fontColor(Color.TEXT_DARK_GRAY)
          .margin({ top: 8, bottom: 24 })
        
        Button(this.searchKeyword ? '清除搜索' : '去发布')
          .type(ButtonType.Normal)
          .backgroundColor(Color.PRIMARY)
          .fontColor(Color.TEXT_WHITE)
          .fontSize(14)
          .height(36)
          .onClick(() => {
            if (this.searchKeyword) {
              this.searchKeyword = '';
            } else {
              router.pushUrl({
                url: 'pages/PublishPage',
                params: {}
              }).catch((err: Error) => {
                console.error('[MinePage] 跳转到发布页面失败:', err);
              });
            }
          })
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      .padding(20)
    } else {
      // 作品列表（网格布局）
      this.buildWorksGrid(this.getFilteredWorks())
    }
  }
  
  /**
   * 构建作品网格
   */
  @Builder
  buildWorksGrid(listForShow: Video[]) {
    // 使用 Grid 组件实现3列网格布局
    Grid() {
      ForEach(listForShow, (video: Video, index: number) => {
        GridItem() {
          this.buildVideoItem(video, index)
        }
      }, (video: Video) => video.id)
    }
    .columnsTemplate('1fr 1fr 1fr')  // 3列布局
    .rowsGap(2)  // 行间距
    .columnsGap(2)  // 列间距
    .width('100%')
    .padding({ left: 0, right: 0 })
  }
  
  /**
   * 构建单个视频项
   */
  @Builder
  buildVideoItem(video: Video, index: number) {
    Stack() {
      // 视频封面
      // 检查是否有有效的封面URL（不能在@Builder中使用const，直接判断）
      if (video.coverUrl && video.coverUrl.length > 0) {
        // 有封面URL，尝试加载网络图片
        // 使用 Stack 包装，以便在加载失败时显示默认封面
        Stack() {
          // 默认封面（作为背景层，如果网络图片加载失败会显示）
          this.buildDefaultCover()
          
          // 网络图片（覆盖在默认封面上，如果加载成功会显示）
          // 确保URL不为空
          Image((() => {
            const fullUrl = this.getFullCoverUrl(video.coverUrl);
            return fullUrl || '';
          })())
            .width('100%')
            .height('100%')
            .objectFit(ImageFit.Cover)
            .borderRadius(0)
            .alt($r('app.media.douyin'))
            .syncLoad(false)  // 异步加载，避免阻塞
            .onComplete(() => {
              const fullUrl = this.getFullCoverUrl(video.coverUrl);
              this.logCoverImageLoad(video.id, fullUrl, true);
            })
            .onError(() => {
              // 加载失败时，会显示默认封面（已经在背景层，包含 douyin.png）
              // ImageError 类型不包含 message 属性，直接记录URL
              const fullUrl = this.getFullCoverUrl(video.coverUrl);
              this.logCoverImageLoad(video.id, fullUrl, false);
            })
        }
        .width('100%')
        .height('100%')
      } else {
        // 没有封面URL，直接显示默认封面
        this.buildDefaultCover()
      }
      
      // 播放按钮和时长覆盖层
      Column() {
        Blank()
        
        Row() {
          // 播放按钮
          Column() {
            Text('▶')
              .fontSize(16)
              .fontColor(Color.TEXT_WHITE)
          }
          .width(24)
          .height(24)
          .borderRadius(12)
          .backgroundColor('#00000080')  // 半透明黑色
          .justifyContent(FlexAlign.Center)
          .margin({ right: 4 })
          
          // 视频时长
          if (video.duration) {
            Text(this.formatDuration(video.duration))
              .fontSize(10)
              .fontColor(Color.TEXT_WHITE)
              .backgroundColor('#00000080')
              .padding({ left: 4, right: 4, top: 2, bottom: 2 })
              .borderRadius(2)
          }
        }
        .width('100%')
        .justifyContent(FlexAlign.End)
        .padding({ right: 4, bottom: 4 })
      }
      .width('100%')
      .height('100%')

      // 删除按钮（右上角）
      Row() {
        Blank()
        Button('×')
          .padding(0)
          .type(ButtonType.Normal)
          .width(36)
          .height(36)
          .borderRadius(18)
          .backgroundColor('#00000000')  // 透明背景
          .fontColor('#FF0000')          // 红色图标
          .fontSize(24)
          .borderWidth(0)                // 无边框// 调整字体大小，使乘号看起来合适
          .onClick(() => {
            this.deleteTargetId = Number(video.id);
            this.showDeleteDialog = true;
          })
      }
      .width('100%')
      .height('100%')
      .padding({ top: 6, right: 6 })
      .justifyContent(FlexAlign.End)
      .alignItems(VerticalAlign.Top)
    }
    .width('100%')
    .aspectRatio(1)  // 1:1 正方形
    .onClick(() => {
      const fullVideoUrl = this.getFullVideoUrl(video.videoUrl);
      console.info(`[MinePage] 点击视频: id=${video.id}, title=${video.title}, url=${video.videoUrl}, fullUrl=${fullVideoUrl}`);
      router.pushUrl({
        url: 'pages/PlayPage',
        params: { videoUrl: fullVideoUrl, title: video.title }
      }).catch((err: Error) => {
        console.error('[MinePage] 跳转失败:', err);
      });
    })
  }
  
  /**
   * 格式化视频时长（秒转 mm:ss）
   */
  private formatDuration(seconds: number): string {
    const mins = Math.floor(seconds / 60);
    const secs = Math.floor(seconds % 60);
    return `${mins}:${secs.toString().padStart(2, '0')}`;
  }

  /**
   * 构建默认封面（使用 douyin.png 图标）
   */
  @Builder
  buildDefaultCover() {
    Stack() {
      // 深色背景
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor('#1A1A1A')  // 深灰色背景，不是白色
      
      // 抖音图标居中显示
      Column() {
        Image($r('app.media.douyin'))
          .width(80)
          .height(80)
          .objectFit(ImageFit.Contain)
          .opacity(0.8)
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Center)
    }
    .width('100%')
    .height('100%')
  }

  /**
   * 获取完整的封面 URL
   * 如果是相对路径，需要拼接 BASE_URL
   */
  private getFullCoverUrl(coverUrl: string | undefined): string {
    if (!coverUrl || coverUrl.length === 0) {
      console.warn(`[MinePage] ⚠️ getFullCoverUrl: coverUrl为空或undefined`);
      return '';
    }
    
    // 如果已经是完整 URL（http:// 或 https://），需要检查并处理
    if (coverUrl.startsWith('http://') || coverUrl.startsWith('https://')) {
      // 如果URL中包含BASE_URL，直接返回
      // 如果URL是其他域名，也直接返回（可能是CDN或其他服务器）
      console.info(`[MinePage] 📷 getFullCoverUrl: 已经是完整URL: ${coverUrl}`);
      
      // 检查是否是当前服务器的URL，如果是，确保路径正确
      const BASE_URL = 'http://10.142.195.116:3000';
      if (coverUrl.startsWith(BASE_URL)) {
        // 提取相对路径部分
        const relativePath = coverUrl.replace(BASE_URL, '');
        console.info(`[MinePage] 📷 getFullCoverUrl: 提取相对路径: ${relativePath}`);
        // 返回完整URL（保持原样，因为可能数据库存储的就是完整URL）
        return coverUrl;
      }
      
      return coverUrl;
    }
    
    // 如果是相对路径（以 / 开头），需要拼接服务器地址
    if (coverUrl.startsWith('/') && !coverUrl.startsWith('//')) {
      // 使用与 request.ts 相同的 BASE_URL
      const BASE_URL = 'http://10.142.195.116:3000';
      const fullUrl = `${BASE_URL}${coverUrl}`;
      console.info(`[MinePage] 📷 getFullCoverUrl: 拼接相对路径: ${coverUrl} -> ${fullUrl}`);
      return fullUrl;
    }
    
    // 其他情况（可能是无效格式）
    console.warn(`[MinePage] ⚠️ getFullCoverUrl: 未知格式的coverUrl: ${coverUrl}`);
    return coverUrl;
  }

  /**
   * 获取完整的视频 URL（如果是相对路径，需要拼接 BASE_URL）
   */
  private getFullVideoUrl(videoUrl: string | undefined): string {
    if (!videoUrl || videoUrl.length === 0) {
      console.warn('[MinePage] ⚠️ getFullVideoUrl: videoUrl为空或undefined');
      return '';
    }
    // 已是完整 URL
    if (videoUrl.startsWith('http://') || videoUrl.startsWith('https://')) {
      return videoUrl;
    }
    // 相对路径，拼接 BASE_URL
    if (videoUrl.startsWith('/') && !videoUrl.startsWith('//')) {
      const BASE_URL = 'http://10.142.195.116:3000';
      return `${BASE_URL}${videoUrl}`;
    }
    // 其他情况直接返回
    return videoUrl;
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
      const fullUrl = `${BASE_URL}${avatarUrl}`;
      console.info(`[MinePage] 📷 拼接头像URL: ${avatarUrl} -> ${fullUrl}`);
      return fullUrl;
    }
    
    // 其他情况直接返回
    return avatarUrl;
  }

  /**
   * 记录封面图片加载日志（避免在 @Builder 中直接使用 console）
   */
  private logCoverImageLoad(videoId: string | number, coverUrl: string, success: boolean): void {
    if (success) {
      console.info(`[MinePage] ✅ 封面加载成功: videoId=${videoId}, coverUrl=${coverUrl}`);
    } else {
      console.error(`[MinePage] ❌ 封面加载失败: videoId=${videoId}, coverUrl=${coverUrl}`);
      console.error(`[MinePage] 请检查：1. 网络连接是否正常 2. 图片URL是否可访问 3. 服务器是否允许跨域访问`);
    }
  }

  @Builder
  buildRecommendContent() {
    Column() {
      Text('📡')
        .fontSize(64)
      
      Text('推荐内容')
        .fontSize(18)
        .fontColor(Color.TEXT_BLACK)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 16 })
      
      Text('根据你的兴趣推荐的内容将显示在这里')
        .fontSize(14)
        .fontColor(Color.TEXT_DARK_GRAY)
        .margin({ top: 8 })
    }
    .width('100%')
    .justifyContent(FlexAlign.Center)
    .backgroundColor(Color.BACKGROUND_LIGHT)
  }

  @Builder
  buildFavoriteContent() {
    Column() {
      Text('🔖')
        .fontSize(64)
      
      Text('收藏内容')
        .fontSize(18)
        .fontColor(Color.TEXT_BLACK)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 16 })
      
      Text('你收藏的视频将显示在这里')
        .fontSize(14)
        .fontColor(Color.TEXT_DARK_GRAY)
        .margin({ top: 8 })
    }
    .width('100%')
    .justifyContent(FlexAlign.Center)
    .backgroundColor(Color.BACKGROUND_LIGHT)
  }

  @Builder
  buildLikedContent() {
    if (this.likedLoading) {
      // 加载中状态
      Column() {
        LoadingProgress()
          .width(40)
          .height(40)
          .color(Color.PRIMARY)
        
        Text('加载中...')
          .fontSize(14)
          .fontColor(Color.TEXT_DARK_GRAY)
          .margin({ top: 16 })
      }
      .width('100%')
      .height(200)
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
    } else if (this.likedError) {
      // 错误状态
      Column() {
        Text('📶')
          .fontSize(64)
        
        Text('加载失败')
          .fontSize(18)
          .fontColor(Color.TEXT_BLACK)
          .fontWeight(FontWeight.Bold)
          .margin({ top: 16 })
        
        Text(this.likedError)
          .fontSize(14)
          .fontColor(Color.TEXT_DARK_GRAY)
          .margin({ top: 8, bottom: 24 })
        
        Button('重试')
          .type(ButtonType.Normal)
          .backgroundColor(Color.PRIMARY)
          .fontColor(Color.TEXT_WHITE)
          .fontSize(14)
          .height(36)
          .onClick(() => {
            this.loadLikedVideos();
          })
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      .padding(20)
    } else if (this.likedList.length === 0) {
      // 空状态
      Column() {
        Text('❤️')
          .fontSize(64)
        
        Text('还没有喜欢的视频')
          .fontSize(18)
          .fontColor(Color.TEXT_BLACK)
          .fontWeight(FontWeight.Bold)
          .margin({ top: 16 })
        
        Text('去首页点赞一些视频吧！')
          .fontSize(14)
          .fontColor(Color.TEXT_DARK_GRAY)
          .margin({ top: 8 })
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      .padding(20)
    } else {
      // 点赞视频列表（网格布局）
      this.buildWorksGrid(this.likedList)
    }
  }

  @Builder
  buildSearchPage() {
    Column() {
      // 顶部返回栏
      Row() {
        Text('←')
          .fontSize(20)
          .fontColor(Color.TEXT_BLACK)
          .onClick(() => {
            this.showSearchPage = false;
          })
        Text('搜索作品')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(Color.TEXT_BLACK)
          .margin({ left: 12 })
      }
      .width('100%')
      .height(56)
      .padding({ left: 16, right: 16 })
      .alignItems(VerticalAlign.Center)

      // 输入 + 按钮
      Column() {
        TextInput({ placeholder: '输入作品标题关键词', text: this.searchInput })
          .height(52)
          .borderRadius(10)
          .backgroundColor(Color.BACKGROUND_LIGHT_GRAY)
          .padding({ left: 12, right: 12 })
          .onChange((value: string) => {
            this.searchInput = value;
          })
          .margin({ bottom: 12 })

        Row() {
          Button('清空')
            .type(ButtonType.Normal)
            .backgroundColor(Color.BACKGROUND_LIGHT_GRAY)
            .fontColor(Color.TEXT_BLACK)
            .layoutWeight(1)
            .onClick(() => this.clearSearch())

          Button('搜索')
            .type(ButtonType.Normal)
            .backgroundColor(Color.PRIMARY)
            .fontColor(Color.TEXT_WHITE)
            .layoutWeight(1)
            .margin({ left: 12 })
            .onClick(() => this.applySearch())
        }
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12 })

      // 搜索提示/结果摘要
      Column() {
        Text(this.searchKeyword ? `当前关键词：${this.searchKeyword}` : '输入关键词搜索你的作品')
          .fontSize(14)
          .fontColor(Color.TEXT_DARK_GRAY)
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: 12 })

      // 返回主页面
      Button('返回我的主页')
        .type(ButtonType.Normal)
        .backgroundColor(Color.BACKGROUND_LIGHT_GRAY)
        .fontColor(Color.TEXT_BLACK)
        .margin({ left: 16, right: 16, top: 12 })
        .onClick(() => {
          this.showSearchPage = false;
        })

      Blank()
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.BACKGROUND_LIGHT)
  }

  @Builder
  buildDeleteDialog() {
    Stack() {
      Column() {
      }
      .width('100%')
      .height('100%')
      .backgroundColor('#00000080')
      .onClick(() => {
        if (!this.deleting) {
          this.showDeleteDialog = false;
          this.deleteTargetId = -1;
        }
      })

      Column() {
        // 图标与标题
        Column() {
          // 使用内置图标占位
          Text('⚠')
            .fontSize(36)
            .fontColor('#E53935')
            .alignSelf(ItemAlign.Center)
            .margin({ bottom: 8 })
          Text('确认删除作品？')
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor(Color.TEXT_BLACK)
            .alignSelf(ItemAlign.Center)
          Text('删除后不可恢复')
            .fontSize(14)
            .fontColor(Color.TEXT_DARK_GRAY)
            .alignSelf(ItemAlign.Center)
            .margin({ top: 4 })
        }
        .width('100%')
        .padding({ bottom: 16 })

        // 按钮区（左右并排）
        Row() {
          Button('取消')
            .type(ButtonType.Capsule)
            .backgroundColor('#F2F3F5')
            .fontColor(Color.TEXT_BLACK)
            .layoutWeight(1)
            .height(42)
            .enabled(!this.deleting)
            .onClick(() => {
              if (!this.deleting) {
                this.showDeleteDialog = false;
                this.deleteTargetId = -1;
              }
            })

          Button(this.deleting ? '删除中...' : '删除')
            .type(ButtonType.Capsule)
            .backgroundColor('#E53935')
            .fontColor(Color.TEXT_WHITE)
            .layoutWeight(1)
            .height(42)
            .margin({ left: 12 })
            .enabled(!this.deleting)
            .onClick(() => this.deleteVideoNow())
        }
      }
      .width('82%')
      .backgroundColor('#FFFFFFCC') // 半透明，模拟毛玻璃
      .borderRadius(18)
      .padding({ top: 20, bottom: 20, left: 18, right: 18 })
      .border({ width: 1, color: '#FFFFFF66' })
      .alignSelf(ItemAlign.Center)
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  buildSignatureDialog() {
    Stack() {
      Column() {
      }
      .width('100%')
      .height('100%')
      .backgroundColor('#00000066')
      .onClick(() => {
        this.showSignatureDialog = false;
      })

      Column() {
        Text('编辑个人简介')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(Color.TEXT_BLACK)

        TextInput({ placeholder: '写点什么吧~', text: this.signatureInput })
          .margin({ top: 12, bottom: 12 })
          .maxLength(80)
          .onChange((value: string) => {
            this.signatureInput = value;
          })

        Row() {
          Button('取消')
            .type(ButtonType.Normal)
            .backgroundColor(Color.BACKGROUND_LIGHT_GRAY)
            .fontColor(Color.TEXT_BLACK)
            .layoutWeight(1)
            .onClick(() => {
              this.showSignatureDialog = false;
            })

          Button(this.savingSignature ? '保存中...' : '保存')
            .type(ButtonType.Normal)
            .backgroundColor(Color.PRIMARY)
            .fontColor(Color.TEXT_WHITE)
            .layoutWeight(1)
            .margin({ left: 12 })
            .enabled(!this.savingSignature)
            .onClick(() => this.saveSignature())
        }
        .margin({ top: 8 })
      }
      .width('88%')
      .backgroundColor('#FFFFFFCC') // 半透明白，模拟毛玻璃
      .borderRadius(16)
      .padding(18)
      .border({ width: 1, color: '#FFFFFF66' }) // 浅色描边
      .alignSelf(ItemAlign.Center)
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  menuItem(label: string, icon: string, action: () => void) {
    Row() {
      Text(icon)
        .fontSize(18)
        .margin({ right: 8 })
      Text(label)
        .fontSize(16)
        .fontColor(Color.TEXT_BLACK)
      Blank()
      Text('›')
        .fontSize(16)
        .fontColor(Color.TEXT_DARK_GRAY)
    }
    .width('100%')
    .padding({ top: 10, bottom: 10 })
    .onClick(() => action())
  }

  @Builder
  buildMenuDialog() {
    Stack() {
      // 遮罩，使用动画透明度
      // 遮罩层设置为透明穿透，只在非菜单区域响应点击
      Column() {
      }
      .width('100%')
      .height('100%')
      .backgroundColor(`#000000${Math.floor(this.maskOpacity * 255).toString(16).padStart(2, '0')}`)
      .onClick(() => {
        this.closeMenu();
      })
      .zIndex(10)
      .hitTestBehavior(HitTestMode.Default)

      // 右侧抽屉
      Row() {
        // 左侧空白区域，点击关闭菜单
        Blank()
          .onClick(() => {
            this.closeMenu();
          })
          .hitTestBehavior(HitTestMode.Default)
        
        // 菜单抽屉内容
        Column() {
          // 标题行
          Row() {
            Text('菜单')
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
            Blank()
            Text('✕')
              .fontSize(18)
              .fontColor(Color.TEXT_DARK)
              .onClick(() => {
                this.closeMenu();
              })
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 14, bottom: 10 })

          // 列表（直接展示所有菜单项）
          Column() {
            ForEach(this.menuItems, (item: string, index: number) => {
              // 菜单项容器，整个区域可点击
              Column() {
                Row() {
                  Text(item)
                    .fontSize(16)
                    .fontColor(Color.TEXT_BLACK)
                  Blank()
                  Text('›')
                    .fontSize(16)
                    .fontColor(Color.TEXT_DARK_GRAY)
                    .opacity(0.5)
                }
                .width('100%')
                .height(52)
                .padding({ left: 16, right: 16 })

                // 分隔线，设置为透明穿透，不拦截点击
                Blank()
                  .width('100%')
                  .height(1)
                  .backgroundColor('#F0F0F0')
                  .hitTestBehavior(HitTestMode.Transparent)
              }
              .width('100%')
              .onClick(() => {
                console.info(`[MinePage] 菜单项被点击: ${item}`);
                this.handleMenuItem(item);
              })
              .hitTestBehavior(HitTestMode.Default)
            }, (item: string) => item)
          }
          .width('100%')
          .hitTestBehavior(HitTestMode.Default)
        }
        .width('76%')
        .height('100%')
        .backgroundColor('#F5F7FA') // 柔和浅灰，避免纯白
        .borderRadius({ topLeft: 20, bottomLeft: 20 })
        .padding({ bottom: 12 })
        .hitTestBehavior(HitTestMode.Default)
      }
      .width('100%')
      .height('100%')
      .alignItems(VerticalAlign.Top)
      .zIndex(11)
      .translate({ x: this.menuOffsetX, y: 0 })
    }
    .width('100%')
    .height('100%')
  }
 
  /**
   * 过滤作品（基于标题模糊匹配）
   */
  private getFilteredWorks(): Video[] {
    const keyword = this.searchKeyword.trim().toLowerCase();
    if (!keyword) {
      return this.worksList;
    }
    return this.worksList.filter((item: Video) => {
      const title = (item.title || '').toLowerCase();
      return title.includes(keyword);
    });
  }

  /**
   * 顶部搜索按钮行为
   */
  private openSearch(): void {
    this.searchInput = this.searchKeyword;
    this.showSearchPage = true;
  }

  private applySearch(): void {
    this.searchKeyword = this.searchInput.trim();
    this.showSearchPage = false;
  }

  private clearSearch(): void {
    this.searchKeyword = '';
    this.searchInput = '';
    this.showSearchPage = false;
  }

  /**
   * 编辑签名
   */
  private openSignatureEditor(): void {
    if (!this.isLogin) {
      return;
    }
    this.signatureInput = this.userInfo?.signature || '';
    this.showSignatureDialog = true;
  }

  private async saveSignature(): Promise<void> {
    if (!this.isLogin || !this.userInfo || !this.userInfo.id) {
      return;
    }
    const newSignature = this.signatureInput.trim();
    this.savingSignature = true;
    try {
      const res = await UserService.updateUserInfo(String(this.userInfo.id), { signature: newSignature });
      if (res.code === 200 && res.data) {
        // 同步本地 userInfo（避免使用受限标准库/展开）
        const currentUser = this.userInfo as User;
        currentUser.signature = newSignature;
        this.userInfo = currentUser;
        this.showSignatureDialog = false;
      } else {
        console.error('[MinePage] 更新签名失败:', res.message);
      }
    } catch (err) {
      console.error('[MinePage] 更新签名异常:', err);
    } finally {
      this.savingSignature = false;
    }
  }

  /**
   * 获取主内容灰色遮罩颜色
   */
  private getContentMaskColor(): string {
    const opacity = this.maskOpacity * 0.5;
    const alpha = Math.floor(opacity * 255);
    const hex = alpha.toString(16).padStart(2, '0');
    return `#${hex}333333`;
  }

  /**
   * 菜单
   */
  private openMenu(): void {
    this.showMenuDialog = true;
    // 侧栏展开动画：内容微左移，菜单从右滑入，遮罩渐显
    animateTo({
      duration: 250,
      curve: Curve.EaseOut
    }, () => {
      this.menuOffsetX = 0;
      this.contentShiftX = -80;
      this.maskOpacity = 0.5;
    });
  }

  private closeMenu(): void {
    // 侧栏收起动画
    animateTo({
      duration: 250,
      curve: Curve.EaseIn
    }, () => {
      this.menuOffsetX = 400;
      this.contentShiftX = 0;
      this.maskOpacity = 0;
    });
    this.showMenuDialog = false;
  }

  private menuAction(action: string): void {
    console.info(`[MinePage] 执行动作: ${action}`);
    switch (action) {
      case 'editSignature':
        this.closeMenu();
        this.openSignatureEditor();
        break;
      case 'refreshWorks':
        this.closeMenu();
        this.loadWorks(true);
        break;
      case 'clearSearch':
        this.closeMenu();
        this.clearSearch();
        break;
      case 'switchAccount':
        this.closeMenu();
        this.doSwitchAccount();
        break;
      case 'logout':
        this.closeMenu();
        this.doLogout();
        break;
      case 'myOrder':
      case 'myWallet':
      case 'signIn':
      case 'watchHistory':
      case 'offlineCache':
      case 'watchLater':
      case 'creatorCenter':
      case 'myService':
      case 'myQrCode':
      case 'minorMode':
      case 'clearCache':
        this.closeMenu();
        console.info(`[MinePage] 功能未实现，暂不处理: ${action}`);
        break;
      default:
        this.closeMenu();
        console.warn(`[MinePage] 未知菜单动作: ${action}`);
        break;
    }
  }

  /**
   * 同步用户统计数据（获赞/互关/关注/粉丝）到本地 state
   * 后端需返回字段：likeCount, followingCount, followerCount, mutualFollow(或 mutualFollowCount)
   */
  private syncUserStatsFromUserInfo(): void {
    if (!this.userInfo) {
      return;
    }
    const u: User = this.userInfo as User;
    const mutual: number = this.getMutualFollow(u);
    const obj: ESObject = u as ESObject;
    this.userStats = {
      likeCount: (u.likeCount as number | undefined)
        ?? (obj['likeCount'] as number | undefined)
        ?? (obj['like_count'] as number | undefined)
        ?? 0,
      mutualFollow: mutual,
      following: (u.followingCount as number | undefined) ?? (obj['following_count'] as number | undefined) ?? 0,
      followers: (u.followerCount as number | undefined) ?? (obj['follower_count'] as number | undefined) ?? 0
    };
  }

  /**
   * 获取互关数量，兼容后端可能返回的字段名
   */
  private getMutualFollow(user: User): number {
    const obj: ESObject = user as ESObject;
    const v1 = user.mutualFollow;
    const v2 = user.mutualFollowCount;
    const v3 = obj['mutualFollow'] as number | undefined;
    const v4 = obj['mutual_follow'] as number | undefined;
    const v5 = obj['mutual_follow_count'] as number | undefined;
    const candidates = [v1, v2, v3, v4, v5].filter((x) => typeof x === 'number') as number[];
    return candidates.length > 0 ? candidates[0] : 0;
  }

  /**
   * 从后端拉取最新用户信息（包含互关/获赞等），默认1秒节流
   */
  private async refreshUserInfoFromServer(force: boolean): Promise<void> {
    if (!this.isLogin) {
      return;
    }
    const now = Date.now();
    if (!force && now - this.lastUserFetchTs < 1000) {
      return;
    }
    this.lastUserFetchTs = now;
    try {
      const resp = await AuthService.getCurrentUser();
      if (resp && resp.code === 200 && resp.data) {
        this.userInfo = resp.data as User;
        AppStorage.set('userInfo', resp.data);
        await StorageUtil.set('userInfo', resp.data);
        // 同步统计
        this.syncUserStatsFromUserInfo();
      }
    } catch (e) {
      console.warn('[MinePage] 刷新用户信息失败:', e);
    }
  }

  private handleMenuItem(item: string): void {
    console.info(`[MinePage] 菜单项点击: ${item}`);
    const action = this.mapMenuItemToAction(item);
    if (action) {
      this.menuAction(action);
    } else {
      this.closeMenu();
    }
  }

  private mapMenuItemToAction(item: string): string {
    switch (item) {
      case '我的订单': return 'myOrder';
      case '我的钱包': return 'myWallet';
      case '签到领积分': return 'signIn';
      case '观看历史': return 'watchHistory';
      case '离线缓存': return 'offlineCache';
      case '稍后再看': return 'watchLater';
      case '抖音创作者中心': return 'creatorCenter';
      case '我的客服': return 'myService';
      case '我的二维码': return 'myQrCode';
      case '未成年人模式': return 'minorMode';
      case '清理缓存': return 'clearCache';
      case '切换账号': return 'switchAccount';
      case '退出登录': return 'logout';
      case '编辑个人简介': return 'editSignature';
      case '刷新我的作品': return 'refreshWorks';
      case '清除搜索': return 'clearSearch';
      default: return '';
    }
  }

  private async doLogout(): Promise<void> {
    // 清除本地登录态与用户信息
    this.userInfo = null;
    this.isLogin = false;
    this.worksList = [];
    this.worksError = null;
    this.lastUserId = -1;
    try {
      await StorageUtil.set('userInfo', null);
      await StorageUtil.set('token', '');
      await StorageUtil.set('isLogin', false);
      // 同步 AppStorage，防止其他页面保留旧状态
      AppStorage.set('userInfo', null);
      AppStorage.set('token', '');
      AppStorage.set('isLogin', false);
    } catch (err) {
      console.warn('[MinePage] 清除本地存储失败:', err);
    }
    // 返回登录页
    console.info('[MinePage] 执行退出登录，跳转 LoginPage');
    router.replaceUrl({ url: 'pages/LoginPage' }).catch(() => {
      router.pushUrl({ url: 'pages/LoginPage' }).catch(() => {});
    });
  }

  private async doSwitchAccount(): Promise<void> {
    await this.doLogout();
    // 跳转到登录页面
    router.replaceUrl({ url: 'pages/LoginPage' }).catch(() => {
      router.pushUrl({ url: 'pages/LoginPage' }).catch(() => {});
    });
  }

  private async deleteVideoNow(): Promise<void> {
    if (this.deleteTargetId <= 0 || this.deleting) {
      return;
    }
    this.deleting = true;
    try {
      const resp = await VideoService.deleteVideo(String(this.deleteTargetId));
      if (resp && resp.code === 200) {
        this.worksList = this.worksList.filter((v: Video) => Number(v.id) !== this.deleteTargetId);
        // 删除后主动刷新一次，避免缓存数据不同步
        this.loadWorks(true);
        // 通知其他页面刷新作品列表
        try {
          AppStorage.set('worksRefreshTick', Date.now());
        } catch (e) {
          console.warn('[MinePage] 设置 worksRefreshTick 失败:', e);
        }
      } else {
        console.error('[MinePage] 删除失败:', resp ? resp.message : '未知错误');
      }
    } catch (err) {
      console.error('[MinePage] 删除异常:', err);
    } finally {
      this.deleting = false;
      this.showDeleteDialog = false;
      this.deleteTargetId = -1;
    }
  }

  /**
   * 通过抖音号添加朋友（关注）
   */
  private async addFriendByDouyinId(): Promise<void> {
    if (!this.isLogin) {
      this.addFriendError = '请先登录';
      return;
    }
    const douyin = this.addFriendDouyinId.trim();
    if (douyin.length === 0) {
      this.addFriendError = '请输入抖音号';
      return;
    }
    this.addingFriend = true;
    this.addFriendError = '';
    try {
      const resp = await UserService.followUserByDouyinId(douyin);
      if (resp && resp.code === 200) {
        this.showAddFriendDialog = false;
        this.addFriendDouyinId = '';
        // 刷新当前用户信息，确保关注数/互关数实时更新
        try {
          const meResp = await AuthService.getCurrentUser();
          if (meResp && meResp.code === 200 && meResp.data) {
            AppStorage.set('userInfo', meResp.data);
            await StorageUtil.set('userInfo', meResp.data);
            // 同步统计
            this.syncUserStatsFromUserInfo();
          }
        } catch (e) {
          console.warn('[MinePage] 刷新当前用户信息失败:', e);
        }
        
      } else {
        this.addFriendError = resp ? (resp.message || '关注失败') : '关注失败';
      }
    } catch (e) {
      const err = e as Error;
      this.addFriendError = err.message || '关注失败';
    } finally {
      this.addingFriend = false;
    }
  }

  /**
   * 选择头像图片
   */
  private async selectAvatar(): Promise<void> {
    if (!this.isLogin || !this.userInfo) {
      console.warn('[MinePage] 用户未登录，无法更换头像');
      return;
    }

    try {
      console.info('[MinePage] 开始选择头像图片');
      
      // 使用 PhotoViewPicker 选择图片（推荐用于图片选择）
      const photoViewPicker = new picker.PhotoViewPicker();
      const photoSelectOptions = new picker.PhotoSelectOptions();
      photoSelectOptions.maxSelectNumber = 1; // 只选择一张图片
      photoSelectOptions.MIMEType = picker.PhotoViewMIMETypes.IMAGE_TYPE; // 只选择图片类型

      const result = await photoViewPicker.select(photoSelectOptions);
      const photoUris = result?.photoUris ?? [];
      
      if (photoUris.length > 0) {
        const imageUri = photoUris[0] ?? '';
        if (imageUri) {
          console.info('[MinePage] 选择的图片URI:', imageUri);
          
          // 上传头像
          await this.uploadAvatar(imageUri);
        } else {
          console.warn('[MinePage] 图片URI为空');
        }
      } else {
        console.info('[MinePage] 用户取消选择头像');
      }
    } catch (error) {
      console.error('[MinePage] 选择头像失败:', error);
      
      // 如果 PhotoViewPicker 失败，尝试使用 DocumentViewPicker 作为备选
      try {
        console.info('[MinePage] 尝试使用 DocumentViewPicker 选择头像');
        const documentViewPicker = new picker.DocumentViewPicker();
        const documentSelectOptions = new picker.DocumentSelectOptions();
        documentSelectOptions.maxSelectNumber = 1;
        documentSelectOptions.fileSuffixFilters = ['.jpg', '.jpeg', '.png', '.webp', '.gif'];
        
        const result = await documentViewPicker.select(documentSelectOptions);
        if (result && result.length > 0) {
          const imageUri = result[0];
          if (imageUri) {
            console.info('[MinePage] 选择的图片URI:', imageUri);
            await this.uploadAvatar(imageUri);
          } else {
            console.warn('[MinePage] 图片URI为空');
          }
        }
      } catch (fallbackError) {
        console.error('[MinePage] DocumentViewPicker 也失败:', fallbackError);
        // 可以在这里显示错误提示给用户
      }
    }
  }

  /**
   * 上传头像并更新用户信息
   */
  private async uploadAvatar(imageUri: string): Promise<void> {
    if (!this.isLogin || !this.userInfo || !this.userInfo.id) {
      console.warn('[MinePage] 用户未登录，无法上传头像');
      return;
    }

    // 保存 userInfo 和 id 的引用，避免后续检查时可能为 null
    const currentUserInfo = this.userInfo;
    const userId = currentUserInfo.id;
    
    if (!userId) {
      console.warn('[MinePage] 用户ID不存在，无法上传头像');
      return;
    }

    this.uploadingAvatar = true;
    this.avatarUploadProgress = 0;

    try {
      console.info('[MinePage] 开始上传头像:', imageUri);
      
      // 上传头像文件
      const uploadResponse = await UserService.uploadAvatar(imageUri);
      
      if (uploadResponse.code === 200 && uploadResponse.data) {
        const avatarUrl = uploadResponse.data.avatarUrl;
        if (!avatarUrl) {
          console.error('[MinePage] ❌ 头像URL为空');
          return;
        }
        
        console.info('[MinePage] ✅ 头像上传成功:', avatarUrl);
        
        // 更新用户信息（将头像URL保存到用户信息中）
        const updateResponse = await UserService.updateUserInfo(String(userId), {
          avatar: avatarUrl
        });
        
        if (updateResponse.code === 200 && updateResponse.data) {
          // 更新本地用户信息
          const updatedUser = updateResponse.data;
          this.userInfo = updatedUser;
          
          // 同步到 AppStorage
          AppStorage.set('userInfo', updatedUser);
          
          // 同步到本地存储
          await StorageUtil.set('userInfo', updatedUser);
          
          console.info('[MinePage] ✅ 用户头像更新成功');
        } else {
          console.error('[MinePage] ❌ 更新用户信息失败:', updateResponse.message);
        }
      } else {
        console.error('[MinePage] ❌ 头像上传失败:', uploadResponse.message);
      }
    } catch (error) {
      console.error('[MinePage] ❌ 上传头像异常:', error);
    } finally {
      this.uploadingAvatar = false;
      this.avatarUploadProgress = 0;
    }
  }
}

