/**
 * Color.ets
 * 
 * 颜色常量定义
 * 统一管理应用中的所有颜色值，便于主题切换和维护
 */

/**
 * 应用颜色常量
 */
export class Color {
  // 背景色
  static readonly BACKGROUND_BLACK: string = '#000000';
  static readonly BACKGROUND_GRAY: string = '#1A1A1A';
  static readonly BACKGROUND_NAV: string = '#161823';
  
  // 浅色背景
  static readonly BACKGROUND_LIGHT: string = '#FFFFFF';
  static readonly BACKGROUND_LIGHT_GRAY: string = '#F5F5F5';
  static readonly BACKGROUND_LIGHT_NAV: string = '#FAFAFA';

  // 文字颜色
  static readonly TEXT_WHITE: string = '#FFFFFF';
  static readonly TEXT_GRAY: string = '#999999';
  static readonly TEXT_DARK_GRAY: string = '#666666';
  
  // 深色文字（用于浅色背景）
  static readonly TEXT_BLACK: string = '#000000';
  static readonly TEXT_DARK: string = '#333333';

  // 主题色
  static readonly PRIMARY: string = '#FF0050'; // 抖音红
  static readonly PRIMARY_DARK: string = '#CC003D';

  // 功能色
  static readonly SUCCESS: string = '#00C853';
  static readonly WARNING: string = '#FF9800';
  static readonly ERROR: string = '#F44336';

  // 其他
  static readonly SEARCH_BG: string = '#2C2D31';
  static readonly DIVIDER: string = '#333333';
}

