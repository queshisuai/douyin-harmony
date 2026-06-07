/**
 * App.ets
 * 
 * 应用入口文件，负责初始化全局状态管理
 * 使用AppStorage进行全局状态管理，LocalStorage进行持久化存储
 */

import { User } from './model/User';
import { StorageUtil } from './common/utils/storage';

/**
 * 初始化全局状态
 * 在应用启动时设置默认值
 */
AppStorage.setOrCreate<boolean>('isLogin', false);
AppStorage.setOrCreate<number>('currentVideoIndex', 0);
AppStorage.setOrCreate<User | null>('userInfo', null);
AppStorage.setOrCreate<number>('videoFinishedId', 0);  // 视频结束事件ID

// 应用启动时恢复登录状态
StorageUtil.get<User>('userInfo').then((user) => {
  if (user) {
    AppStorage.set('userInfo', user);
    AppStorage.set('isLogin', true);
  }
});

