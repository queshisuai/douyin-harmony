/**
 * window.ts
 * 
 * 窗口工具函数
 * 提供状态栏高度、底部导航栏高度、窗口尺寸等工具函数
 */

import window from '@ohos.window';

/**
 * 获取状态栏高度
 */
export function getStatusBarHeight(): number {
  // HarmonyOS 默认状态栏高度，实际应该从 window 获取
  // 这里返回一个固定值，实际项目中应该通过 window.getWindowProperties() 获取
  return 24; // 默认值，可根据实际设备调整
}

/**
 * 获取底部导航栏高度
 */
export function getTabBarHeight(): number {
  // 底部导航栏高度（包含安全区域）
  return 56;
}

/**
 * 获取窗口宽度
 */
export function getWindowWidth(): number {
  // 实际应该从 window 获取，这里返回一个默认值
  // 在组件中可以通过 this.width 或 window.getWindowProperties() 获取
  return 360; // 默认值
}

