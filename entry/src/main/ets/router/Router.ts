/**
 * Router.ts
 * 
 * 统一路由管理
 * 使用router.replaceUrl实现页面跳转，不使用旧的Navigation
 */

import router from '@ohos.router';

/**
 * 路由工具类
 */
export class Router {
  /**
   * 跳转到首页
   */
  static async replaceToHome(): Promise<void> {
    try {
      await router.replaceUrl({
        url: 'pages/HomePage'
      });
    } catch (err) {
      console.error('[Router] Failed to navigate to HomePage', err);
    }
  }

  /**
   * 跳转到发现页
   */
  static async replaceToDiscover(): Promise<void> {
    try {
      await router.replaceUrl({
        url: 'pages/DiscoverPage'
      });
    } catch (err) {
      console.error('[Router] Failed to navigate to DiscoverPage', err);
    }
  }

  /**
   * 跳转到发布页
   */
  static async replaceToPublish(): Promise<void> {
    try {
      await router.replaceUrl({
        url: 'pages/PublishPage'
      });
    } catch (err) {
      console.error('[Router] Failed to navigate to PublishPage', err);
    }
  }

  /**
   * 跳转到消息页
   */
  static async replaceToMessage(): Promise<void> {
    try {
      await router.replaceUrl({
        url: 'pages/MessagePage'
      });
    } catch (err) {
      console.error('[Router] Failed to navigate to MessagePage', err);
    }
  }

  /**
   * 跳转到个人主页
   */
  static async replaceToMine(): Promise<void> {
    try {
      await router.replaceUrl({
        url: 'pages/MinePage'
      });
    } catch (err) {
      console.error('[Router] Failed to navigate to MinePage', err);
    }
  }

  /**
   * 跳转到指定页面（带参数）
   */
  static async pushUrl(url: string, params?: Record<string, string | number | boolean | object>): Promise<void> {
    try {
      await router.pushUrl({
        url: url,
        params: params
      });
    } catch (err) {
      console.error(`[Router] Failed to navigate to ${url}`, err);
    }
  }

  /**
   * 返回上一页
   */
  static async back(): Promise<void> {
    try {
      await router.back();
    } catch (err) {
      console.error('[Router] Failed to go back', err);
    }
  }
}

