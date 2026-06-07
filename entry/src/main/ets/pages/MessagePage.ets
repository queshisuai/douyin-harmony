/**
 * MessagePage.ets
 * 
 * 消息列表页面：显示所有会话列表
 * 用户可以查看与各个用户的聊天会话，点击进入具体聊天页面
 */

import { AppBottomNavBar } from '../components/AppBottomNavBar';
import { Color } from '../common/constants/Color';
import { MessageService, UserService } from '../services/ApiService';
import { Conversation } from '../model/Message';
import { User } from '../model/User';
import router from '@ohos.router';

/**
 * 后端返回的用户信息接口
 */
interface BackendUserData {
  id: number | string;
  nickname?: string;
  avatar?: string;
  signature?: string;
  douyin_id?: string;
  douyinId?: string;
}

/**
 * 后端返回的会话数据接口
 */
interface BackendConversationData {
  id: number | string;
  other_user_id?: number | string;
  otherUser?: BackendUserData;
  other_user_nickname?: string;
  other_user_avatar?: string;
  other_user_douyin_id?: string;
  last_message_content?: string;
  lastMessage?: string;
  last_message_time?: string;
  lastMessageTime?: number;
  unread_count?: number;
  unreadCount?: number;
  create_time?: string;
  createTime?: number;
}

/**
 * 分页查询参数接口
 */
interface PaginationParams {
  page?: number;
  pageSize?: number;
}

/**
 * 路由参数接口
 */
interface RouterParams {
  url: string;
  params?: Record<string, string>;
}

/**
 * Refresh组件参数接口
 */
interface RefreshParams {
  refreshing: boolean;
  offset: number;
  friction: number;
}

/**
 * 路由参数对象接口
 */
interface RouteParamsObject extends Record<string, string> {
  conversationId: string;
  otherUserId: string;
  otherUserNickname: string;
  otherUserAvatar: string;
}

@Entry
@Component
struct MessagePage {
  @StorageLink('userInfo') userInfo: User | null = null;
  @StorageLink('isLogin') isLogin: boolean = false;
  
  // 消息相关状态
  @State conversationList: Conversation[] = [];
  @State loading: boolean = false;
  @State error: string | null = null;
  @State refreshing: boolean = false;
  
  // Stories/状态栏相关状态（使用好友列表数据）
  @State storyList: User[] = [];
  
  private page: number = 1;
  private pageSize: number = 20;
  private hasMore: boolean = true;

  aboutToAppear() {
    if (this.isLogin) {
      this.loadConversations(true);
      this.loadStories();
    }
  }

  onPageShow() {
    // 页面显示时刷新数据
    if (this.isLogin) {
      this.loadConversations(true);
      this.loadStories();
    }
  }

  /**
   * 加载Stories/状态栏数据
   */
  async loadStories() {
    try {
      const response = await UserService.getFriends({ page: 1, pageSize: 10 });
      if (response.code === 200 && response.data) {
        this.storyList = response.data;
      }
    } catch (err) {
      console.warn('[MessagePage] 加载Stories失败:', err);
    }
  }

  /**
   * 加载会话列表
   */
  async loadConversations(refresh: boolean = false) {
    if (this.loading && !refresh) {
      return;
    }

    if (refresh) {
      this.page = 1;
      this.hasMore = true;
      this.conversationList = [];
      this.refreshing = true;
    } else {
      this.loading = true;
    }

    this.error = null;

    try {
      const queryParams: PaginationParams = {
        page: this.page,
        pageSize: this.pageSize
      };
      const response = await MessageService.getConversations(queryParams);

      if (response.code === 200 && response.data) {
        // 后端返回的数据格式可能与前端模型不同，需要类型转换
        // 将 response.data 视为 BackendConversationData[] 格式进行处理
        const rawData = response.data;
        const newConversations: BackendConversationData[] = [];
        
        // 安全地将数据转换为 BackendConversationData 格式
        if (Array.isArray(rawData)) {
          for (let i = 0; i < rawData.length; i++) {
            const item = rawData[i];
            if (item && typeof item === 'object') {
              newConversations.push(item as BackendConversationData);
            }
          }
        }
        
        // 转换数据格式，确保符合前端模型
        const formattedConversations: Conversation[] = newConversations.map((item: BackendConversationData): Conversation => {
          // 后端返回的数据格式可能不同，需要适配
          const otherUser: User = {
            id: String(item.other_user_id || item.otherUser?.id || ''),
            nickname: item.other_user_nickname || item.otherUser?.nickname || '未知用户',
            avatar: item.other_user_avatar || item.otherUser?.avatar || '',
            signature: item.otherUser?.signature || '',
            douyinId: item.other_user_douyin_id || item.otherUser?.douyinId
          };

          return {
            id: String(item.id),
            otherUser: otherUser,
            lastMessage: item.last_message_content || item.lastMessage || '',
            lastMessageTime: item.last_message_time 
              ? new Date(item.last_message_time).getTime() 
              : (item.lastMessageTime || Date.now()),
            unreadCount: item.unread_count || item.unreadCount || 0,
            createTime: item.create_time 
              ? new Date(item.create_time).getTime() 
              : (item.createTime || Date.now())
          };
        });

        if (refresh) {
          this.conversationList = formattedConversations;
        } else {
          this.conversationList = this.conversationList.concat(formattedConversations);
        }

        this.hasMore = formattedConversations.length >= this.pageSize;
        if (this.hasMore) {
          this.page++;
        }
      } else {
        this.error = response.message || '加载失败';
      }
    } catch (err) {
      const error = err as Error;
      console.error('[MessagePage] 加载会话列表失败:', error);
      this.error = error.message || '网络错误，请检查网络连接';
    } finally {
      this.loading = false;
      this.refreshing = false;
    }
  }

  /**
   * 格式化时间显示
   * 优化：使用更高效的时间计算方式
   */
  formatTime(timestamp: number): string {
    const now = Date.now();
    const diff = now - timestamp;
    const date = new Date(timestamp);
    const today = new Date();
    
    // 小于1分钟：刚刚
    if (diff < 60000) {
      return '刚刚';
    }
    
    // 小于1小时：X分钟前
    if (diff < 3600000) {
      return `${Math.floor(diff / 60000)}分钟前`;
    }
    
    // 今天：HH:mm
    const isToday = date.getDate() === today.getDate() && 
                    date.getMonth() === today.getMonth() && 
                    date.getFullYear() === today.getFullYear();
    if (isToday) {
      const hours = date.getHours().toString().padStart(2, '0');
      const minutes = date.getMinutes().toString().padStart(2, '0');
      return `${hours}:${minutes}`;
    }
    
    // 昨天：昨天 HH:mm
    const yesterday = new Date(today);
    yesterday.setDate(yesterday.getDate() - 1);
    const isYesterday = date.getDate() === yesterday.getDate() && 
                        date.getMonth() === yesterday.getMonth() && 
                        date.getFullYear() === yesterday.getFullYear();
    if (isYesterday) {
      const hours = date.getHours().toString().padStart(2, '0');
      const minutes = date.getMinutes().toString().padStart(2, '0');
      return `昨天 ${hours}:${minutes}`;
    }
    
    // 更早：MM-DD HH:mm
    const month = (date.getMonth() + 1).toString().padStart(2, '0');
    const day = date.getDate().toString().padStart(2, '0');
    const hours = date.getHours().toString().padStart(2, '0');
    const minutes = date.getMinutes().toString().padStart(2, '0');
    return `${month}-${day} ${hours}:${minutes}`;
  }

  /**
   * 获取完整的头像URL
   */
  getFullAvatarUrl(avatar: string): string | Resource {
    if (!avatar) {
      return $r('app.media.douyin');
    }
    // 如果已经是完整URL，直接返回
    if (avatar.startsWith('http://') || avatar.startsWith('https://')) {
      return avatar;
    }
    // 如果是相对路径，拼接BASE_URL
    if (avatar.startsWith('/')) {
      return `http://10.142.195.116:3000${avatar}`;
    }
    return avatar;
  }

  /**
   * 从Stories跳转到聊天页面
   */
  navigateToChatFromStory(story: User) {
    const routeParams: RouteParamsObject = {
      conversationId: '',
      otherUserId: story.id,
      otherUserNickname: story.nickname,
      otherUserAvatar: story.avatar
    };
    
    const routerOptions: RouterParams = {
      url: 'pages/ChatPage',
      params: routeParams
    };
    
    router.pushUrl(routerOptions).catch((err: Error) => {
      console.error('[MessagePage] 跳转失败:', err);
    });
  }

  /**
   * 跳转到聊天页面
   */
  navigateToChat(conversation: Conversation) {
    const routeParams: RouteParamsObject = {
      conversationId: conversation.id,
      otherUserId: conversation.otherUser.id,
      otherUserNickname: conversation.otherUser.nickname,
      otherUserAvatar: conversation.otherUser.avatar
    };
    
    const routerOptions: RouterParams = {
      url: 'pages/ChatPage',
      params: routeParams
    };
    
    router.pushUrl(routerOptions).then(() => {
      // 标记会话为已读
      MessageService.markConversationAsRead(conversation.id).catch((err: Error) => {
        console.warn('[MessagePage] 标记已读失败:', err);
      });
    }).catch((err: Error) => {
      console.error('[MessagePage] 跳转失败:', err);
    });
  }

  build() {
    Column() {
      // 内容区域（占据剩余空间，为底部导航栏留出空间）
      Column() {
        // 顶部标题栏
        Row() {
          // 左侧菜单图标
          Text('☰')
            .fontSize(20)
            .fontColor(Color.TEXT_DARK)
            .width(40)
            .height(40)
            .textAlign(TextAlign.Center)
            .onClick(() => {
              // 菜单点击事件
              console.info('[MessagePage] 点击菜单');
            })

          // 中间标题
          Text('消息')
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor(Color.TEXT_DARK)
            .layoutWeight(1)
            .textAlign(TextAlign.Center)

          // 右侧图标组
          Row() {
            // 搜索图标
            Text('🔍')
              .fontSize(18)
              .fontColor(Color.TEXT_DARK)
              .width(40)
              .height(40)
              .textAlign(TextAlign.Center)
              .onClick(() => {
                // 搜索点击事件
                console.info('[MessagePage] 点击搜索');
              })

            // 加号图标
            Text('+')
              .fontSize(24)
              .fontColor(Color.TEXT_DARK)
              .fontWeight(FontWeight.Bold)
              .width(40)
              .height(40)
              .textAlign(TextAlign.Center)
              .onClick(() => {
                // 加号点击事件
                console.info('[MessagePage] 点击加号');
              })
          }
          .width(80)
          .justifyContent(FlexAlign.End)
        }
        .width('100%')
        .height(56)
        .padding({ left: 8, right: 8 })
        .justifyContent(FlexAlign.SpaceBetween)
        .alignItems(VerticalAlign.Center)
        .backgroundColor(Color.BACKGROUND_LIGHT)

        // Stories/状态栏（横向滚动）
        if (this.isLogin && this.storyList.length > 0) {
          Scroll() {
            Row() {
              ForEach(this.storyList, (story: User) => {
                Column() {
                  // 头像容器（带绿色边框）
                  Column() {
                    Image(this.getFullAvatarUrl(story.avatar))
                      .width(50)
                      .height(50)
                      .borderRadius(25)
                      .objectFit(ImageFit.Cover)
                      .alt($r('app.media.douyin'))
                      .onError(() => {})
                  }
                  .width(56)
                  .height(56)
                  .borderRadius(28)
                  .border({ width: 3, color: Color.SUCCESS })
                  .justifyContent(FlexAlign.Center)
                  .alignItems(HorizontalAlign.Center)
                  .margin({ bottom: 4 })

                  // 用户名
                  Text(story.nickname)
                    .fontSize(12)
                    .fontColor(Color.TEXT_DARK)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                    .width(56)
                    .textAlign(TextAlign.Center)
                }
                .width(56)
                .margin({ left: 12, right: 12 })
                .onClick(() => {
                  this.navigateToChatFromStory(story);
                })
              }, (story: User) => story.id)
            }
            .padding({ left: 8, right: 8, top: 12, bottom: 12 })
          }
          .scrollable(ScrollDirection.Horizontal)
          .scrollBar(BarState.Off)
          .width('100%')
          .backgroundColor(Color.BACKGROUND_LIGHT)
          .border({ width: { bottom: 1 }, color: Color.BACKGROUND_LIGHT_GRAY })
        }

        // 内容区域
        if (!this.isLogin) {
          // 未登录状态
          Column() {
            Text('请先登录')
              .fontSize(16)
              .fontColor(Color.TEXT_DARK_GRAY)
              .margin({ top: 100 })
          }
          .width('100%')
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
          .backgroundColor(Color.BACKGROUND_LIGHT)
        } else if (this.error && this.conversationList.length === 0) {
          // 错误状态
          Column() {
            Text(this.error)
              .fontSize(14)
              .fontColor(Color.TEXT_DARK_GRAY)
              .margin({ bottom: 16 })
            Button('重试')
              .type(ButtonType.Normal)
              .backgroundColor(Color.PRIMARY)
              .fontColor(Color.TEXT_WHITE)
              .onClick(() => {
                this.loadConversations(true);
              })
          }
          .width('100%')
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
          .backgroundColor(Color.BACKGROUND_LIGHT)
        } else if (this.conversationList.length === 0 && !this.loading) {
          // 空状态
          Column() {
            Text('暂无消息')
              .fontSize(16)
              .fontColor(Color.TEXT_DARK_GRAY)
          }
          .width('100%')
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
          .backgroundColor(Color.BACKGROUND_LIGHT)
        } else {
          // 会话列表
          Refresh({
            refreshing: this.refreshing,
            offset: 72,
            friction: 100
          } as RefreshParams) {
            List() {
              ForEach(this.conversationList, (conversation: Conversation) => {
                ListItem() {
                  Row() {
                    // 头像
                    Image(this.getFullAvatarUrl(conversation.otherUser.avatar))
                      .width(50)
                      .height(50)
                      .borderRadius(25)
                      .objectFit(ImageFit.Cover)
                      .margin({ right: 12 })
                      .alt($r('app.media.douyin'))
                      .onError(() => {})

                    // 内容区域
                    Column() {
                      Row() {
                        // 昵称
                        Text(conversation.otherUser.nickname)
                          .fontSize(16)
                          .fontColor(Color.TEXT_DARK)
                          .fontWeight(FontWeight.Medium)
                          .maxLines(1)
                          .textOverflow({ overflow: TextOverflow.Ellipsis })
                          .layoutWeight(1)

                        // 时间
                        Text(this.formatTime(conversation.lastMessageTime))
                          .fontSize(12)
                          .fontColor(Color.TEXT_DARK_GRAY)
                          .margin({ left: 8 })
                      }
                      .width('100%')
                      .margin({ bottom: 4 })

                      Row() {
                        // 最后一条消息
                        Text(conversation.lastMessage || '[图片]')
                          .fontSize(14)
                          .fontColor(Color.TEXT_DARK_GRAY)
                          .maxLines(1)
                          .textOverflow({ overflow: TextOverflow.Ellipsis })
                          .layoutWeight(1)

                        // 未读消息数（红色圆点或数字）
                        if (conversation.unreadCount > 0) {
                          if (conversation.unreadCount > 99) {
                            Text('99+')
                              .fontSize(11)
                              .fontColor(Color.TEXT_WHITE)
                              .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                              .backgroundColor(Color.PRIMARY)
                              .borderRadius(10)
                              .width(28)
                              .textAlign(TextAlign.Center)
                          } else {
                            Text(String(conversation.unreadCount))
                              .fontSize(11)
                              .fontColor(Color.TEXT_WHITE)
                              .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                              .backgroundColor(Color.PRIMARY)
                              .borderRadius(10)
                              .width(conversation.unreadCount > 9 ? 24 : 18)
                              .textAlign(TextAlign.Center)
                          }
                        }
                      }
                      .width('100%')
                    }
                    .layoutWeight(1)
                    .alignItems(HorizontalAlign.Start)
                  }
                  .width('100%')
                  .height(72)
                  .padding({ left: 16, right: 16, top: 8, bottom: 8 })
                  .backgroundColor(Color.BACKGROUND_LIGHT)
                  .onClick(() => {
                    this.navigateToChat(conversation);
                  })
                }
              }, (conversation: Conversation) => conversation.id)
            }
            .width('100%')
            .layoutWeight(1)
            .scrollBar(BarState.Auto)
            .onReachEnd(() => {
              // 滚动到底部时加载更多
              if (this.hasMore && !this.loading) {
                this.loadConversations(false);
              }
            })
          }
          .onRefreshing(() => {
            this.loadConversations(true);
          })
        }

        // 加载指示器
        if (this.loading && this.conversationList.length > 0) {
          Row() {
            LoadingProgress()
              .width(24)
              .height(24)
              .color(Color.PRIMARY)
          }
          .width('100%')
          .height(40)
          .justifyContent(FlexAlign.Center)
          .backgroundColor(Color.BACKGROUND_LIGHT)
        }
      }
      .layoutWeight(1) // 内容区域占据剩余空间

      // 底部导航栏（固定位置，不被内容遮挡）
      AppBottomNavBar({ currentTab: 'message' })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.BACKGROUND_LIGHT)
  }
}

