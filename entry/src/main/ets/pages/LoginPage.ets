/**
 * LoginPage.ets
 * 
 * 登录/注册页面
 */

import { AuthService } from '../services/ApiService';
import { StorageUtil } from '../common/utils/storage';
import { Color } from '../common/constants/Color';
import router from '@ohos.router';

@Entry
@Component
struct LoginPage {
  @State isLoginMode: boolean = true; // true: 登录, false: 注册
  @State loginType: 'phone' | 'password' = 'phone'; // 登录方式：手机号登录/密码登录
  @State nickname: string = '';
  @State phone: string = '';
  @State password: string = '';
  @State confirmPassword: string = '';
  @State signature: string = '';
  @State verificationCode: string = '';
  @State loading: boolean = false;
  @State errorMessage: string = '';

  build() {
    Column() {
      // 顶部返回按钮
      Row() {
        Text('←')
          .fontSize(24)
          .fontColor(Color.TEXT_DARK_GRAY)
          .onClick(() => {
            router.back();
          })
      }
      .width('100%')
      .height(56)
      .padding({ left: 16, right: 16 })
      .justifyContent(FlexAlign.Start)
      .alignItems(VerticalAlign.Center)

      // 登录容器
      Scroll() {
        Column() {
          // 标题区域
          Column() {
            Text(this.isLoginMode ? '登录' : '注册')
              .fontSize(32)
              .fontColor(Color.TEXT_BLACK)
              .fontWeight(FontWeight.Bold)
            
            if (this.isLoginMode) {
              Text('欢迎回来，继续你的精彩')
                .fontSize(14)
                .fontColor(Color.TEXT_DARK_GRAY)
                .margin({ top: 8 })
            }
          }
          .width('100%')
          .margin({ top: 20, bottom: 40 })
          .alignItems(HorizontalAlign.Center)

          // 登录方式切换（仅登录模式）
          if (this.isLoginMode) {
            Row() {
              // 手机号登录
              Column() {
                Text('手机号登录')
                  .fontSize(16)
                  .fontColor(this.loginType === 'phone' ? Color.PRIMARY : Color.TEXT_DARK_GRAY)
                  .fontWeight(this.loginType === 'phone' ? FontWeight.Medium : FontWeight.Normal)
                
                if (this.loginType === 'phone') {
                  Blank()
                    .width(20)
                    .height(2)
                    .backgroundColor(Color.PRIMARY)
                    .margin({ top: 4 })
                }
              }
              .layoutWeight(1)
              .onClick(() => {
                this.loginType = 'phone';
                this.errorMessage = '';
              })

              // 密码登录
              Column() {
                Text('密码登录')
                  .fontSize(16)
                  .fontColor(this.loginType === 'password' ? Color.PRIMARY : Color.TEXT_DARK_GRAY)
                  .fontWeight(this.loginType === 'password' ? FontWeight.Medium : FontWeight.Normal)
                
                if (this.loginType === 'password') {
                  Blank()
                    .width(20)
                    .height(2)
                    .backgroundColor(Color.PRIMARY)
                    .margin({ top: 4 })
                }
              }
              .layoutWeight(1)
              .onClick(() => {
                this.loginType = 'password';
                this.errorMessage = '';
              })
            }
            .width('100%')
            .height(48)
            .padding({ left: 16, right: 16 })
            .border({ width: { bottom: 1 }, color: '#EEEEEE' })
            .margin({ bottom: 32 })
          }

          // 表单区域
          Column() {
            // 手机号登录表单
            if (this.isLoginMode && this.loginType === 'phone') {
              this.buildPhoneLoginForm()
            }
            
            // 密码登录表单
            if (this.isLoginMode && this.loginType === 'password') {
              this.buildPasswordLoginForm()
            }
            
            // 注册表单
            if (!this.isLoginMode) {
              this.buildRegisterForm()
            }

            // 错误提示
            if (this.errorMessage) {
              Text(this.errorMessage)
                .fontSize(14)
                .fontColor(Color.ERROR)
                .margin({ top: 16, bottom: 16 })
                .width('100%')
                .textAlign(TextAlign.Center)
            }

            // 提交按钮
            Button(this.isLoginMode ? '登录' : '注册')
              .width('100%')
              .height(48)
              .backgroundColor(Color.PRIMARY)
              .fontColor(Color.TEXT_WHITE)
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .borderRadius(8)
              .enabled(!this.loading && this.canSubmit())
              .onClick(() => {
                this.handleSubmit();
              })
              .margin({ top: 32, bottom: 20 })
          }
          .width('100%')
          .padding({ left: 24, right: 24 })

          // 其他登录方式（仅登录模式）
          if (this.isLoginMode) {
            this.buildOtherLoginMethods()
          }

          // 注册/登录切换
          Row() {
            Text(this.isLoginMode ? '还没有账号？' : '已有账号？')
              .fontSize(14)
              .fontColor(Color.TEXT_DARK_GRAY)
            
            Text(this.isLoginMode ? '立即注册' : '立即登录')
              .fontSize(14)
              .fontColor(Color.PRIMARY)
              .fontWeight(FontWeight.Medium)
              .onClick(() => {
                this.isLoginMode = !this.isLoginMode;
                this.errorMessage = '';
                this.password = '';
                this.confirmPassword = '';
                this.phone = '';
                this.verificationCode = '';
              })
          }
          .margin({ top: 40, bottom: 20 })

          // 协议（仅登录模式）
          if (this.isLoginMode) {
            Text('登录即表示同意《用户协议》和《隐私政策》')
              .fontSize(12)
              .fontColor('#C9C9C9')
              .textAlign(TextAlign.Center)
              .margin({ bottom: 20 })
          }
        }
        .width('100%')
        .alignItems(HorizontalAlign.Center)
      }
      .layoutWeight(1)
      .width('100%')
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.BACKGROUND_LIGHT)
  }

  // 构建手机号登录表单
  @Builder
  buildPhoneLoginForm() {
    // 手机号输入（带+86前缀）
    Row() {
      Text('+86')
        .fontSize(16)
        .fontColor(Color.TEXT_DARK_GRAY)
        .padding({ left: 12, right: 12 })
        .border({ width: { right: 1 }, color: '#EEEEEE' })
      
      TextInput({ placeholder: '请输入手机号', text: this.phone })
        .layoutWeight(1)
        .height(48)
        .fontColor(Color.TEXT_BLACK)
        .backgroundColor(Color.BACKGROUND_LIGHT)
        .onChange((value: string) => {
          this.phone = value;
          this.errorMessage = '';
        })
    }
    .width('100%')
    .border({ width: 1, color: '#EEEEEE' })
    .borderRadius(8)
    .margin({ bottom: 12 })

    // 验证码输入
    Row() {
      TextInput({ placeholder: '请输入验证码', text: this.verificationCode })
        .layoutWeight(1)
        .height(48)
        .fontColor(Color.TEXT_BLACK)
        .backgroundColor(Color.BACKGROUND_LIGHT)
        .onChange((value: string) => {
          this.verificationCode = value;
          this.errorMessage = '';
        })
      
      Button('获取验证码')
        .height(48)
        .backgroundColor(Color.BACKGROUND_LIGHT_GRAY)
        .fontColor(Color.TEXT_DARK_GRAY)
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .padding({ left: 16, right: 16 })
        .margin({ left: 12 })
        .onClick(() => {
          // TODO: 获取验证码
        })
    }
    .width('100%')
    .border({ width: 1, color: '#EEEEEE' })
    .borderRadius(8)
    .margin({ bottom: 32 })
  }

  // 构建密码登录表单
  @Builder
  buildPasswordLoginForm() {
    // 手机号/邮箱输入
    TextInput({ placeholder: '手机号/邮箱', text: this.nickname })
      .width('100%')
      .height(48)
      .fontColor(Color.TEXT_BLACK)
      .border({ width: 1, color: '#EEEEEE' })
      .borderRadius(8)
      .padding({ left: 12, right: 12 })
      .backgroundColor(Color.BACKGROUND_LIGHT)
      .onChange((value: string) => {
        this.nickname = value;
        this.errorMessage = '';
      })
      .margin({ bottom: 12 })

    // 密码输入
    TextInput({ placeholder: '请输入密码', text: this.password })
      .type(InputType.Password)
      .width('100%')
      .height(48)
      .fontColor(Color.TEXT_BLACK)
      .border({ width: 1, color: '#EEEEEE' })
      .borderRadius(8)
      .padding({ left: 12, right: 12 })
      .backgroundColor(Color.BACKGROUND_LIGHT)
      .onChange((value: string) => {
        this.password = value;
        this.errorMessage = '';
      })
      .margin({ bottom: 24 })

    // 忘记密码
    Row() {
      Blank()
      Text('忘记密码?')
        .fontSize(14)
        .fontColor(Color.PRIMARY)
        .onClick(() => {
          // TODO: 忘记密码
        })
    }
    .width('100%')
    .margin({ bottom: 32 })
  }

  // 构建注册表单
  @Builder
  buildRegisterForm() {
    // 昵称输入
    TextInput({ placeholder: '请输入昵称', text: this.nickname })
      .width('100%')
      .height(48)
      .fontColor(Color.TEXT_BLACK)
      .border({ width: 1, color: '#EEEEEE' })
      .borderRadius(8)
      .padding({ left: 12, right: 12 })
      .backgroundColor(Color.BACKGROUND_LIGHT)
      .onChange((value: string) => {
        this.nickname = value;
        this.errorMessage = '';
      })
      .margin({ bottom: 12 })

    // 密码输入
    TextInput({ placeholder: '请输入密码', text: this.password })
      .type(InputType.Password)
      .width('100%')
      .height(48)
      .fontColor(Color.TEXT_BLACK)
      .border({ width: 1, color: '#EEEEEE' })
      .borderRadius(8)
      .padding({ left: 12, right: 12 })
      .backgroundColor(Color.BACKGROUND_LIGHT)
      .onChange((value: string) => {
        this.password = value;
        this.errorMessage = '';
      })
      .margin({ bottom: 12 })

    // 确认密码
    TextInput({ placeholder: '请确认密码', text: this.confirmPassword })
      .type(InputType.Password)
      .width('100%')
      .height(48)
      .fontColor(Color.TEXT_BLACK)
      .border({ width: 1, color: '#EEEEEE' })
      .borderRadius(8)
      .padding({ left: 12, right: 12 })
      .backgroundColor(Color.BACKGROUND_LIGHT)
      .onChange((value: string) => {
        this.confirmPassword = value;
        this.errorMessage = '';
      })
      .margin({ bottom: 12 })

    // 个性签名（可选）
    TextInput({ placeholder: '个性签名（可选）', text: this.signature })
      .width('100%')
      .height(48)
      .fontColor(Color.TEXT_BLACK)
      .border({ width: 1, color: '#EEEEEE' })
      .borderRadius(8)
      .padding({ left: 12, right: 12 })
      .backgroundColor(Color.BACKGROUND_LIGHT)
      .onChange((value: string) => {
        this.signature = value;
      })
      .margin({ bottom: 32 })
  }

  // 构建其他登录方式
  @Builder
  buildOtherLoginMethods() {
    Column() {
      // 分隔线
      Row() {
        Blank()
          .layoutWeight(1)
          .height(1)
          .backgroundColor('#EEEEEE')
        
        Text('其他登录方式')
          .fontSize(14)
          .fontColor(Color.TEXT_DARK_GRAY)
          .backgroundColor(Color.BACKGROUND_LIGHT)
          .padding({ left: 12, right: 12 })
        
        Blank()
          .layoutWeight(1)
          .height(1)
          .backgroundColor('#EEEEEE')
      }
      .width('100%')
      .margin({ top: 40, bottom: 24 })

      // 第三方登录图标
      Row() {
        // 微信
        Column() {
          Text('💬')
            .fontSize(24)
        }
        .width(48)
        .height(48)
        .borderRadius(24)
        .backgroundColor('#07C160')
        .justifyContent(FlexAlign.Center)
        .onClick(() => {
          // TODO: 微信登录
        })

        // Twitter
        Column() {
          Text('🐦')
            .fontSize(24)
        }
        .width(48)
        .height(48)
        .borderRadius(24)
        .backgroundColor('#1DA1F2')
        .justifyContent(FlexAlign.Center)
        .margin({ left: 32, right: 32 })
        .onClick(() => {
          // TODO: Twitter登录
        })

        // Instagram
        Column() {
          Text('📷')
            .fontSize(24)
        }
        .width(48)
        .height(48)
        .borderRadius(24)
        .backgroundColor('#E4405F')
        .justifyContent(FlexAlign.Center)
        .onClick(() => {
          // TODO: Instagram登录
        })
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
    }
    .width('100%')
    .margin({ top: 20 })
  }

  // 检查是否可以提交
  canSubmit(): boolean {
    if (this.isLoginMode) {
      if (this.loginType === 'phone') {
        return this.phone.length > 0 && this.verificationCode.length > 0;
      } else {
        return this.nickname.length > 0 && this.password.length > 0;
      }
    } else {
      return this.nickname.length > 0 && this.password.length > 0 && this.confirmPassword.length > 0;
    }
  }

  async handleSubmit() {
    if (this.loading) return;

    // 验证输入
    if (this.isLoginMode) {
      if (this.loginType === 'phone') {
        if (!this.phone || !this.verificationCode) {
          this.errorMessage = '请填写完整信息';
          return;
        }
        // 手机号登录时，使用phone作为nickname
        this.nickname = this.phone;
      } else {
        if (!this.nickname || !this.password) {
          this.errorMessage = '请填写完整信息';
          return;
        }
      }
    } else {
      if (!this.nickname || !this.password) {
        this.errorMessage = '请填写完整信息';
        return;
      }
      if (this.password !== this.confirmPassword) {
        this.errorMessage = '两次密码输入不一致';
        return;
      }
      if (this.password.length < 6) {
        this.errorMessage = '密码长度至少6位';
        return;
      }
    }

    this.loading = true;
    this.errorMessage = '';

    try {
      if (this.isLoginMode) {
        // 登录
        console.info('[LoginPage] 开始登录:', { nickname: this.nickname, loginType: this.loginType });
        
        // 手机号登录暂时不支持，提示用户使用密码登录
        if (this.loginType === 'phone') {
          this.errorMessage = '手机号登录功能暂未实现，请切换到密码登录';
          this.loading = false;
          return;
        }
        
        const response = await AuthService.login(this.nickname, this.password);
        console.info('[LoginPage] 登录响应:', response);
        
        if (response.code === 200 && response.data) {
          // 保存token和用户信息
          await StorageUtil.set('token', response.data.token);
          await StorageUtil.set('userInfo', response.data.user);
          AppStorage.set('token', response.data.token);
          
          // 更新全局状态
          AppStorage.set('userInfo', response.data.user);
          AppStorage.set('isLogin', true);
          
          console.info('[LoginPage] 登录成功，跳转页面');
          
          // 登录成功后直接跳转首页，避免没有返回栈导致闪退
          router.replaceUrl({ url: 'pages/HomePage' }).catch(() => {
            router.pushUrl({ url: 'pages/HomePage' }).catch(() => {});
          });
        } else {
          this.errorMessage = response.message || '登录失败，请检查用户名和密码';
          console.error('[LoginPage] 登录失败:', response.message);
        }
      } else {
        // 注册
        const response = await AuthService.register({
          nickname: this.nickname,
          password: this.password,
          signature: this.signature
        });
        if (response.code === 200 && response.data) {
          // 保存token和用户信息
          await StorageUtil.set('token', response.data.token);
          await StorageUtil.set('userInfo', response.data.user);
          AppStorage.set('token', response.data.token);
          
          // 更新全局状态
          AppStorage.set('userInfo', response.data.user);
          AppStorage.set('isLogin', true);
          
          // 注册成功后直接跳转首页，避免没有返回栈导致闪退
          router.replaceUrl({ url: 'pages/HomePage' }).catch(() => {
            router.pushUrl({ url: 'pages/HomePage' }).catch(() => {});
          });
        } else {
          this.errorMessage = response.message || '注册失败';
        }
      }
    } catch (error) {
      console.error('[LoginPage] ========== Login Error ==========');
      console.error('[LoginPage] Error type:', typeof error);
      
      // 处理错误信息（ArkTS不支持in操作符和对象字面量类型）
      let errorMessage = '';
      if (error && typeof error === 'object') {
        // 使用类型断言和属性访问
        const errorObj = error as Record<string, Object>;
        if (errorObj['message']) {
          errorMessage = String(errorObj['message']);
          console.error('[LoginPage] Error message:', errorMessage);
        } else {
          console.error('[LoginPage] Full error:', error);
        }
      } else if (typeof error === 'string') {
        errorMessage = error;
        console.error('[LoginPage] Error message:', errorMessage);
      } else {
        console.error('[LoginPage] Full error:', error);
      }
      
      // 显示更具体的错误信息
      if (errorMessage) {
        this.errorMessage = errorMessage;
      } else {
        this.errorMessage = '网络错误，请检查：\n1. 后端服务是否启动\n2. API地址是否正确\n3. 网络连接是否正常';
      }
    } finally {
      this.loading = false;
    }
  }
}

