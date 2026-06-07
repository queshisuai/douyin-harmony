/**
 * storage.ts
 * 
 * LocalStorage封装工具
 * 提供统一的数据持久化存储接口
 * 使用内存存储作为临时方案，实际项目中应使用 @ohos.data.preferences
 */

/**
 * Storage工具类
 */
export class StorageUtil {
  private static storage: Map<string, string> = new Map();

  /**
   * 存储数据
   * @param key 键
   * @param value 值（会自动序列化为JSON）
   */
  static async set<T>(key: string, value: T): Promise<void> {
    try {
      const jsonValue = JSON.stringify(value);
      this.storage.set(key, jsonValue);
      console.info(`[Storage] Set key: ${key}`);
    } catch (error) {
      console.error(`[Storage] Failed to set key: ${key}`, error);
      throw error;
    }
  }

  /**
   * 获取数据
   * @param key 键
   * @returns 值（会自动反序列化）
   */
  static async get<T>(key: string): Promise<T | null> {
    try {
      const jsonValue = this.storage.get(key);
      if (!jsonValue) {
        return null;
      }
      return JSON.parse(jsonValue) as T;
    } catch (error) {
      console.error(`[Storage] Failed to get key: ${key}`, error);
      return null;
    }
  }

  /**
   * 删除数据
   * @param key 键
   */
  static async remove(key: string): Promise<void> {
    try {
      this.storage.delete(key);
      console.info(`[Storage] Remove key: ${key}`);
    } catch (error) {
      console.error(`[Storage] Failed to remove key: ${key}`, error);
      throw error;
    }
  }

  /**
   * 清空所有数据
   */
  static async clear(): Promise<void> {
    try {
      this.storage.clear();
      console.info('[Storage] Clear all data');
    } catch (error) {
      console.error('[Storage] Failed to clear data', error);
      throw error;
    }
  }
}
