/**
 * breakpoint.ts
 * 
 * 断点工具
 * 用于响应式布局，根据设备类型判断显示方式
 */

/**
 * 设备类型
 */
export type DeviceType = 'sm' | 'md' | 'lg' | 'xl'

/**
 * 断点数据
 */
export interface BreakpointData {
  deviceType: DeviceType
  width: number
  height: number
}

/**
 * 全局断点数据
 * 默认小屏设备（手机）
 */
export const breakpointData: BreakpointData = {
  deviceType: 'sm',  // 默认小屏设备
  width: 360,
  height: 640
}

