/**
 * EntryAbility.ts
 * 
 * 应用入口Ability，负责应用启动时的初始化工作
 * 使用Stage模型，作为应用的入口点
 */

import UIAbility from '@ohos.app.ability.UIAbility';
import AbilityConstant from '@ohos.app.ability.AbilityConstant';
import Want from '@ohos.app.ability.Want';
import window from '@ohos.window';

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam) {
    console.info('[EntryAbility] onCreate');
  }

  onDestroy() {
    console.info('[EntryAbility] onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage) {
    console.info('[EntryAbility] onWindowStageCreate');
    
    // 设置状态栏样式为深色（黑色文字，适配透明顶部栏）
    windowStage.getMainWindow().then((mainWindow) => {
      mainWindow.setWindowSystemBarProperties({
        statusBarContentColor: '#FF000000', // 黑色文字（字符串格式）
        navigationBarContentColor: '#FF000000'
      }).catch((err: Error) => {
        console.error('[EntryAbility] Failed to set system bar properties:', err);
      });
    }).catch((err: Error) => {
      console.error('[EntryAbility] Failed to get main window:', err);
    });
    
    // 设置窗口属性
    windowStage.loadContent('pages/Index', (err, data) => {
      if (err.code) {
        console.error(`[EntryAbility] Failed to load the content. Code: ${err.code}, message: ${err.message}`);
        return;
      }
      console.info('[EntryAbility] Succeeded in loading the content. Data: ' + JSON.stringify(data));
    });
  }

  onWindowStageDestroy() {
    console.info('[EntryAbility] onWindowStageDestroy');
  }

  onForeground() {
    console.info('[EntryAbility] onForeground');
  }

  onBackground() {
    console.info('[EntryAbility] onBackground');
  }
}

