/**
 * ChatPage.ets
 * 
 * 聊天页面：显示与特定用户的聊天消息
 * 用户可以查看历史消息、发送新消息
 */

import { Color } from '../common/constants/Color';
import { MessageService } from '../services/ApiService';
import { Message, MessageType } from '../model/Message';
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
 * 后端返回的消息数据接口
 */
interface BackendMessageData {
  id: number | string;
  conversation_id?: string;
  conversationId?: string;
  sender_id?: number | string;
  sender?: BackendUserData;
  sender_nickname?: string;
  sender_avatar?: string;
  sender_douyin_id?: string;
  content: string;
  message_type?: string;
  messageType?: MessageType;
  media_url?: string;
  mediaUrl?: string;
  is_read?: boolean;
  isRead?: boolean;
  read_time?: string;
  readTime?: number;
  create_time?: string;
  createTime?: number;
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

@Entry
@Component
struct ChatPage {
  @StorageLink('userInfo') userInfo: User | null = null;
  @StorageLink('isLogin') isLogin: boolean = false;
  
  // 路由参数
  @State conversationId: string = '';
  @State otherUserId: string = '';
  @State otherUserNickname: string = '';
  @State otherUserAvatar: string = '';
  
  @State messageList: Message[] = [];
  @State loading: boolean = false;
  @State error: string | null = null;
  @State sending: boolean = false;
  @State inputText: string = '';
  
  private page: number = 1;
  private pageSize: number = 50;
  private hasMore: boolean = true;
  private listScroller: ListScroller = new ListScroller();
  private refreshTimerId: number = -1; // 定时刷新消息ID
  private isRefreshing: boolean = false; // 防止重复刷新

  aboutToAppear() {
    // 获取路由参数
    const params = router.getParams() as Record<string, Object> | undefined;
    if (params) {
      this.conversationId = String(params['conversationId'] || '');
      this.otherUserId = String(params['otherUserId'] || '');
      this.otherUserNickname = String(params['otherUserNickname'] || '未知用户');
      this.otherUserAvatar = String(params['otherUserAvatar'] || '');
      
      console.info('[ChatPage] 接收参数:', {
        conversationId: this.conversationId,
        otherUserId: this.otherUserId,
        otherUserNickname: this.otherUserNickname
      });
    }

    if (this.isLogin && this.conversationId) {
      this.loadMessages(true);
      // 标记会话为已读
      this.markAsRead();
      // 启动定时刷新（每5秒刷新一次新消息）
      this.startAutoRefresh();
    } else if (this.isLogin && this.otherUserId) {
      // 如果没有conversationId，但有otherUserId，先创建或获取会话
      this.getOrCreateConversation();
    }
  }

  aboutToDisappear() {
    // 停止定时刷新
    this.stopAutoRefresh();
  }

  /**
   * 停止自动刷新
   */
  stopAutoRefresh() {
    if (this.refreshTimerId !== -1) {
      clearTimeout(this.refreshTimerId);
      this.refreshTimerId = -1;
    }
    this.isRefreshing = false;
  }

  /**
   * 获取或创建会话
   */
  async getOrCreateConversation() {
    try {
      const response = await MessageService.getOrCreateConversation(this.otherUserId);
      if (response.code === 200 && response.data) {
        this.conversationId = String(response.data.id);
        this.loadMessages(true);
        this.markAsRead();
        this.startAutoRefresh();
      }
    } catch (err) {
      const error = err as Error;
      console.error('[ChatPage] 获取会话失败:', error);
      this.error = error.message || '获取会话失败';
    }
  }

  /**
   * 加载消息列表
   */
  async loadMessages(refresh: boolean = false) {
    if (!this.conversationId) {
      return;
    }

    if (this.loading && !refresh) {
      return;
    }

    if (refresh) {
      this.page = 1;
      this.hasMore = true;
      this.messageList = [];
    } else {
      this.loading = true;
    }

    this.error = null;

    try {
      console.info('[ChatPage] 开始加载消息:', {
        conversationId: this.conversationId,
        page: this.page,
        pageSize: this.pageSize
      });
      
      const response = await MessageService.getMessages(this.conversationId, {
        page: this.page,
        pageSize: this.pageSize
      });

      console.info('[ChatPage] 消息响应:', {
        code: response.code,
        message: response.message,
        hasData: !!response.data,
        dataLength: response.data ? (response.data as BackendMessageData[]).length : 0
      });

      if (response.code === 200 && response.data) {
        const newMessages: BackendMessageData[] = response.data as BackendMessageData[];
        
        console.info('[ChatPage] 收到消息数据条数:', newMessages.length);
        if (newMessages.length > 0) {
          console.info('[ChatPage] 第一条消息原始数据:', JSON.stringify(newMessages[0]));
          console.info('[ChatPage] 第一条消息content字段:', newMessages[0].content);
          console.info('[ChatPage] 第一条消息content类型:', typeof newMessages[0].content);
        }
        
        // 转换数据格式（后端已格式化，直接使用）
        const formattedMessages: Message[] = newMessages.map((item: BackendMessageData): Message => {
          // 处理发送者信息（后端返回的是 sender 对象）
          const sender: User = {
            id: String(item.sender?.id || ''),
            nickname: item.sender?.nickname || '未知用户',
            avatar: item.sender?.avatar || '',
            signature: item.sender?.signature || '',
            douyinId: item.sender?.douyinId || item.sender?.douyin_id || ''
          };

          // 处理时间戳（后端返回的可能是字符串或数字）
          let createTime: number = Date.now();
          if (item.createTime) {
            if (typeof item.createTime === 'string') {
              createTime = new Date(item.createTime).getTime();
            } else if (typeof item.createTime === 'number') {
              createTime = item.createTime;
            }
          }

          let readTime: number | undefined = undefined;
          if (item.readTime) {
            if (typeof item.readTime === 'string') {
              readTime = new Date(item.readTime).getTime();
            } else if (typeof item.readTime === 'number') {
              readTime = item.readTime;
            }
          }

          // 处理消息内容 - 确保正确获取
          let messageContent: string = '';
          if (item.content !== undefined && item.content !== null) {
            messageContent = String(item.content);
          }
          
          console.info(`[ChatPage] 处理消息: id=${item.id}, content="${messageContent}", content长度=${messageContent.length}, sender=${sender.nickname}`);

          return {
            id: String(item.id),
            conversationId: String(item.conversationId || this.conversationId),
            sender: sender,
            content: messageContent,
            messageType: (item.messageType || 'text') as MessageType,
            mediaUrl: item.mediaUrl || '',
            isRead: item.isRead || false,
            readTime: readTime,
            createTime: createTime
          };
        });
        
        console.info('[ChatPage] 格式化后的消息条数:', formattedMessages.length);
        if (formattedMessages.length > 0) {
          console.info('[ChatPage] 格式化后第一条消息:', {
            id: formattedMessages[0].id,
            content: formattedMessages[0].content,
            contentLength: formattedMessages[0].content.length,
            messageType: formattedMessages[0].messageType
          });
        }

        if (refresh) {
          this.messageList = formattedMessages;
          // 滚动到底部
          setTimeout(() => {
            this.scrollToBottom();
          }, 100);
        } else {
          // 加载历史消息，插入到前面
          this.messageList = formattedMessages.concat(this.messageList);
        }

        this.hasMore = formattedMessages.length >= this.pageSize;
        if (this.hasMore) {
          this.page++;
        }

        // 标记为已读
        this.markAsRead();
      } else {
        console.error('[ChatPage] 加载消息失败:', {
          code: response.code,
          message: response.message
        });
        this.error = response.message || '加载失败';
      }
    } catch (err) {
      const error = err as Error;
      console.error('[ChatPage] 加载消息异常:', error);
      console.error('[ChatPage] 错误详情:', {
        message: error.message,
        conversationId: this.conversationId
      });
      this.error = error.message || '网络错误，请检查网络连接';
    } finally {
      this.loading = false;
    }
  }

  /**
   * 发送消息
   */
  async sendMessage() {
    if (!this.conversationId || !this.inputText.trim() || this.sending) {
      return;
    }

    const content = this.inputText.trim();
    this.inputText = '';
    this.sending = true;

    try {
      console.info('[ChatPage] 发送消息:', {
        conversationId: this.conversationId,
        content: content,
        messageType: 'text'
      });
      
      const response = await MessageService.sendMessage(this.conversationId, {
        content: content,
        messageType: 'text' as MessageType
      });

      console.info('[ChatPage] 发送消息响应:', {
        code: response.code,
        message: response.message,
        hasData: !!response.data
      });

      if (response.code === 200 && response.data) {
        // 处理发送消息返回的数据（后端返回的格式）
        const responseData = response.data as BackendMessageData;
        
        // 处理时间戳
        let createTime: number = Date.now();
        if (responseData.createTime) {
          if (typeof responseData.createTime === 'string') {
            createTime = new Date(responseData.createTime).getTime();
          } else if (typeof responseData.createTime === 'number') {
            createTime = responseData.createTime;
          }
        }

        // 将新消息添加到列表
        const newMessage: Message = {
          id: String(responseData.id),
          conversationId: String(responseData.conversationId || this.conversationId),
          sender: responseData.sender ? {
            id: String(responseData.sender.id),
            nickname: responseData.sender.nickname || this.userInfo?.nickname || '我',
            avatar: responseData.sender.avatar || this.userInfo?.avatar || '',
            signature: responseData.sender.signature || '',
            douyinId: responseData.sender.douyinId || responseData.sender.douyin_id || ''
          } : this.userInfo!,
          content: responseData.content || content,
          messageType: (responseData.messageType || 'text') as MessageType,
          mediaUrl: responseData.mediaUrl || '',
          isRead: responseData.isRead || false,
          createTime: createTime
        };

        this.messageList = this.messageList.concat([newMessage]);
        
        // 滚动到底部
        setTimeout(() => {
          this.scrollToBottom();
        }, 100);
      } else {
        // 发送失败，恢复输入框内容
        console.error('[ChatPage] 发送消息失败:', {
          code: response.code,
          message: response.message
        });
        this.inputText = content;
        this.error = response.message || '发送失败';
      }
    } catch (err) {
      const error = err as Error;
      console.error('[ChatPage] 发送消息异常:', error);
      console.error('[ChatPage] 错误详情:', {
        message: error.message,
        conversationId: this.conversationId,
        content: content
      });
      // 发送失败，恢复输入框内容
      this.inputText = content;
      this.error = error.message || '网络错误，请检查网络连接';
    } finally {
      this.sending = false;
    }
  }

  /**
   * 标记会话为已读
   */
  async markAsRead() {
    if (!this.conversationId) {
      return;
    }

    try {
      await MessageService.markConversationAsRead(this.conversationId);
    } catch (err) {
      console.warn('[ChatPage] 标记已读失败:', err);
    }
  }

  /**
   * 启动自动刷新
   * 使用递归setTimeout替代setInterval，更适合HarmonyOS
   */
  startAutoRefresh() {
    this.stopAutoRefresh();
    
    const scheduleNext = () => {
      if (this.conversationId && this.isLogin && !this.isRefreshing) {
        this.refreshNewMessages().finally(() => {
          // 5秒后再次刷新
          this.refreshTimerId = setTimeout(() => {
            scheduleNext();
          }, 5000) as number;
        });
      } else if (this.conversationId && this.isLogin) {
        // 如果正在刷新，延迟更长时间
        this.refreshTimerId = setTimeout(() => {
          scheduleNext();
        }, 10000) as number;
      }
    };
    
    // 首次延迟5秒
    this.refreshTimerId = setTimeout(() => {
      scheduleNext();
    }, 5000) as number;
  }

  /**
   * 刷新新消息（不重置列表，只检查是否有新消息）
   */
  async refreshNewMessages() {
    if (!this.conversationId || this.loading || this.isRefreshing) {
      return;
    }

    this.isRefreshing = true;

    try {
      const response = await MessageService.getMessages(this.conversationId, {
        page: 1,
        pageSize: 10 // 只检查最新的10条消息
      });

      if (response.code === 200 && response.data) {
        const newMessages = response.data;
        
        // 检查是否有新消息（通过ID判断）
        const existingIds = new Set(this.messageList.map(m => m.id));
        const backendMessages: BackendMessageData[] = newMessages as BackendMessageData[];
        const formattedMessages: Message[] = backendMessages
          .filter((item: BackendMessageData): boolean => !existingIds.has(String(item.id)))
          .map((item: BackendMessageData): Message => {
            // 处理发送者信息（后端返回的是 sender 对象）
            const sender: User = {
              id: String(item.sender?.id || ''),
              nickname: item.sender?.nickname || '未知用户',
              avatar: item.sender?.avatar || '',
              signature: item.sender?.signature || '',
              douyinId: item.sender?.douyinId || item.sender?.douyin_id || ''
            };

            // 处理时间戳（后端返回的可能是字符串或数字）
            let createTime: number = Date.now();
            if (item.createTime) {
              if (typeof item.createTime === 'string') {
                createTime = new Date(item.createTime).getTime();
              } else if (typeof item.createTime === 'number') {
                createTime = item.createTime;
              }
            }

            let readTime: number | undefined = undefined;
            if (item.readTime) {
              if (typeof item.readTime === 'string') {
                readTime = new Date(item.readTime).getTime();
              } else if (typeof item.readTime === 'number') {
                readTime = item.readTime;
              }
            }

            return {
              id: String(item.id),
              conversationId: String(item.conversationId || this.conversationId),
              sender: sender,
              content: item.content || '',
              messageType: (item.messageType || 'text') as MessageType,
              mediaUrl: item.mediaUrl || '',
              isRead: item.isRead || false,
              readTime: readTime,
              createTime: createTime
            };
          });

        if (formattedMessages.length > 0) {
          // 有新消息，添加到列表末尾
          this.messageList = this.messageList.concat(formattedMessages);
          // 滚动到底部
          setTimeout(() => {
            this.scrollToBottom();
          }, 100);
          // 标记为已读
          this.markAsRead();
        }
      }
    } catch (err) {
      // 静默失败，不显示错误
      console.warn('[ChatPage] 刷新新消息失败:', err);
    } finally {
      this.isRefreshing = false;
    }
  }

  /**
   * 滚动到底部
   */
  scrollToBottom() {
    if (this.messageList.length > 0) {
      this.listScroller.scrollToIndex(this.messageList.length - 1, true, ScrollAlign.END);
    }
  }

  /**
   * 格式化时间显示
   */
  formatTime(timestamp: number): string {
    const date = new Date(timestamp);
    const hours = date.getHours().toString().padStart(2, '0');
    const minutes = date.getMinutes().toString().padStart(2, '0');
    return `${hours}:${minutes}`;
  }

  /**
   * 判断是否显示时间分隔（相邻消息超过5分钟显示时间）
   */
  shouldShowTime(index: number): boolean {
    if (index === 0) {
      return true;
    }
    const current = this.messageList[index];
    const previous = this.messageList[index - 1];
    return current.createTime - previous.createTime > 300000; // 5分钟
  }

  /**
   * 判断消息是否是自己发送的
   */
  isMyMessage(message: Message): boolean {
    if (!this.userInfo) {
      return false;
    }
    return String(message.sender.id) === String(this.userInfo.id);
  }

  /**
   * 获取完整的图片URL
   */
  getFullImageUrl(url: string | undefined): string {
    if (!url) {
      return '';
    }
    // 如果已经是完整URL，直接返回
    if (url.startsWith('http://') || url.startsWith('https://')) {
      return url;
    }
    // 如果是相对路径，拼接BASE_URL
    if (url.startsWith('/')) {
      return `http://10.142.195.116:3000${url}`;
    }
    return url;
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

  build() {
    Column() {
      // 顶部标题栏
      Row() {
        // 返回按钮
        Button('返回')
          .fontSize(16)
          .fontColor(Color.TEXT_DARK)
          .backgroundColor(Color.BACKGROUND_LIGHT)
          .border({ width: 0 })
          .onClick(() => {
            router.back();
          })

        // 对方用户信息
        Row() {
          Image(this.getFullAvatarUrl(this.otherUserAvatar))
            .width(32)
            .height(32)
            .borderRadius(16)
            .objectFit(ImageFit.Cover)
            .margin({ right: 8 })
            .alt($r('app.media.douyin'))
            .onError(() => {
              // 图片加载失败时的处理
            })

          Text(this.otherUserNickname)
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor(Color.TEXT_DARK)
        }
        .layoutWeight(1)
        .margin({ left: 12 })
        .onClick(() => {
          // 可以跳转到用户主页
        })
      }
      .width('100%')
      .height(56)
      .padding({ left: 16, right: 16 })
      .justifyContent(FlexAlign.Start)
      .alignItems(VerticalAlign.Center)
      .backgroundColor(Color.BACKGROUND_LIGHT)
      .border({ width: { bottom: 1 }, color: Color.DIVIDER })

      // 消息列表
      if (this.error && this.messageList.length === 0) {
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
              this.loadMessages(true);
            })
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .backgroundColor(Color.BACKGROUND_LIGHT)
      } else {
        List({ scroller: this.listScroller }) {
          ForEach(this.messageList, (message: Message, index: number) => {
            ListItem() {
              Column() {
                // 时间分隔
                if (this.shouldShowTime(index)) {
                  Text(this.formatTime(message.createTime))
                    .fontSize(12)
                    .fontColor(Color.TEXT_DARK_GRAY)
                    .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                    .backgroundColor(Color.BACKGROUND_LIGHT_GRAY)
                    .borderRadius(4)
                    .margin({ top: 8, bottom: 8 })
                }

                // 消息气泡
                Row() {
                  if (!this.isMyMessage(message)) {
                    // 对方消息：头像在左
                    Image(this.getFullAvatarUrl(message.sender.avatar))
                      .width(36)
                      .height(36)
                      .borderRadius(18)
                      .objectFit(ImageFit.Cover)
                      .margin({ right: 8 })
                      .alt($r('app.media.douyin'))
                      .onError(() => {
                        // 图片加载失败时的处理
                      })
                  }

                  // 消息内容
                  Column() {
                    if (!this.isMyMessage(message)) {
                      // 对方消息显示昵称
                      Text(message.sender.nickname)
                        .fontSize(12)
                        .fontColor(Color.TEXT_DARK_GRAY)
                        .margin({ bottom: 4 })
                    }

                    // 消息气泡
                    if (message.messageType === 'text') {
                      Row() {
                        Text((message.content !== undefined && message.content !== null && String(message.content).trim().length > 0) 
                          ? String(message.content) 
                          : '[空消息]')
                          .fontSize(15)
                          .fontColor(this.isMyMessage(message) ? Color.TEXT_WHITE : Color.TEXT_BLACK)
                          .fontWeight(FontWeight.Normal)
                      }
                      .padding({ left: 12, right: 12, top: 8, bottom: 8 })
                      .backgroundColor(this.isMyMessage(message) ? Color.PRIMARY : Color.BACKGROUND_LIGHT_GRAY)
                      .borderRadius(8)
                      .justifyContent(this.isMyMessage(message) ? FlexAlign.End : FlexAlign.Start)
                      .constraintSize({ minWidth: 20, minHeight: 20 })
                    } else if (message.messageType === 'image' && message.mediaUrl) {
                      Image(this.getFullImageUrl(message.mediaUrl))
                        .width(200)
                        .height(200)
                        .borderRadius(8)
                        .objectFit(ImageFit.Cover)
                        .alt($r('app.media.douyin'))
                        .onError(() => {
                          // 图片加载失败时的处理
                        })
                        .onClick(() => {
                          // 可以添加图片预览功能
                        })
                    } else {
                      Text('[不支持的消息类型]')
                        .fontSize(14)
                        .fontColor(Color.TEXT_DARK_GRAY)
                        .padding({ left: 12, right: 12, top: 8, bottom: 8 })
                        .backgroundColor(Color.BACKGROUND_LIGHT_GRAY)
                        .borderRadius(8)
                    }
                  }
                  .alignItems(this.isMyMessage(message) ? HorizontalAlign.End : HorizontalAlign.Start)

                  if (this.isMyMessage(message)) {
                    // 自己消息：头像在右
                    Image(this.getFullAvatarUrl(this.userInfo?.avatar || ''))
                      .width(36)
                      .height(36)
                      .borderRadius(18)
                      .objectFit(ImageFit.Cover)
                      .margin({ left: 8 })
                      .alt($r('app.media.douyin'))
                      .onError(() => {
                        // 图片加载失败时的处理
                      })
                  }
                }
                .width('100%')
                .justifyContent(this.isMyMessage(message) ? FlexAlign.End : FlexAlign.Start)
                .padding({ left: 16, right: 16 })
              }
            }
          }, (message: Message) => message.id)
        }
        .width('100%')
        .layoutWeight(1)
        .scrollBar(BarState.Auto)
        .backgroundColor(Color.BACKGROUND_LIGHT)
        .onReachStart(() => {
          // 滚动到顶部时加载历史消息
          if (this.hasMore && !this.loading) {
            this.loadMessages(false);
          }
        })
      }

      // 加载指示器
      if (this.loading && this.messageList.length > 0) {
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

      // 输入区域
      Row() {
        TextInput({ placeholder: '输入消息...', text: this.inputText })
          .layoutWeight(1)
          .height(40)
          .backgroundColor(Color.BACKGROUND_LIGHT_GRAY)
          .borderRadius(20)
          .padding({ left: 16, right: 16 })
          .fontSize(15)
          .fontColor(Color.TEXT_DARK)
          .placeholderColor(Color.TEXT_DARK_GRAY)
          .onChange((value: string) => {
            this.inputText = value;
          })
          .onSubmit(() => {
            this.sendMessage();
          })

        Button('发送')
          .type(ButtonType.Normal)
          .backgroundColor((this.inputText.trim().length > 0) && !this.sending ? Color.PRIMARY : '#CCCCCC')
          .fontColor((this.inputText.trim().length > 0) && !this.sending ? Color.TEXT_WHITE : Color.TEXT_DARK_GRAY)
          .width(60)
          .height(40)
          .margin({ left: 8 })
          .enabled((this.inputText.trim().length > 0) && !this.sending)
          .onClick(() => {
            this.sendMessage();
          })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 8 })
      .backgroundColor(Color.BACKGROUND_LIGHT)
      .border({ width: { top: 1 }, color: Color.DIVIDER })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.BACKGROUND_LIGHT)
  }
}

