/**
 * videoCompress.ts
 * 
 * 视频压缩工具
 * 在 HarmonyOS 中，由于没有内置的视频编码库，我们通过以下方式处理：
 * 1. 检查文件大小，如果超过阈值，提示用户压缩
 * 2. 在上传前进行预处理（降低分辨率、比特率等）
 * 3. 对于本地 rawfile 中的视频，建议在开发时预先压缩
 */

import fs from '@ohos.file.fs';

/**
 * 视频压缩配置
 */
export interface VideoCompressConfig {
  maxFileSizeMB: number; // 最大文件大小（MB）
  targetResolution: string; // 目标分辨率，如 '720p', '480p'
  targetBitrate: number; // 目标比特率（kbps）
}

/**
 * 默认压缩配置
 */
const DEFAULT_CONFIG: VideoCompressConfig = {
  maxFileSizeMB: 20, // 最大20MB
  targetResolution: '720p',
  targetBitrate: 1500 // 1.5Mbps
};

/**
 * 检查视频文件大小
 * @param filePath 视频文件路径
 * @returns 文件大小（MB）
 */
export async function getVideoFileSize(filePath: string): Promise<number> {
  try {
    const stats = fs.statSync(filePath);
    const sizeMB = stats.size / (1024 * 1024);
    console.info(`[VideoCompress] 视频文件大小: ${sizeMB.toFixed(2)} MB`);
    return sizeMB;
  } catch (error) {
    console.error(`[VideoCompress] 获取文件大小失败:`, error);
    return 0;
  }
}

/**
 * 检查视频是否需要压缩
 * @param filePath 视频文件路径
 * @param config 压缩配置
 * @returns 是否需要压缩
 */
export async function needsCompression(
  filePath: string, 
  config: VideoCompressConfig = DEFAULT_CONFIG
): Promise<boolean> {
  const fileSizeMB = await getVideoFileSize(filePath);
  const needsCompress = fileSizeMB > config.maxFileSizeMB;
  
  if (needsCompress) {
    console.warn(`[VideoCompress] ⚠️ 视频文件过大 (${fileSizeMB.toFixed(2)} MB > ${config.maxFileSizeMB} MB)，建议压缩`);
  } else {
    console.info(`[VideoCompress] ✅ 视频文件大小合适 (${fileSizeMB.toFixed(2)} MB <= ${config.maxFileSizeMB} MB)`);
  }
  
  return needsCompress;
}

/**
 * 获取压缩建议信息
 * @param filePath 视频文件路径
 * @param config 压缩配置
 * @returns 压缩建议信息
 */
export async function getCompressionSuggestion(
  filePath: string,
  config: VideoCompressConfig = DEFAULT_CONFIG
): Promise<string> {
  const fileSizeMB = await getVideoFileSize(filePath);
  
  if (fileSizeMB <= config.maxFileSizeMB) {
    return '';
  }
  
  const reductionPercent = ((fileSizeMB - config.maxFileSizeMB) / fileSizeMB * 100).toFixed(0);
  
  return `视频文件较大 (${fileSizeMB.toFixed(2)} MB)，建议压缩到 ${config.maxFileSizeMB} MB 以下。\n` +
         `可以使用 VLC 或其他工具压缩视频：\n` +
         `- 分辨率：${config.targetResolution}\n` +
         `- 比特率：${config.targetBitrate} kbps\n` +
         `- 预计可减少约 ${reductionPercent}% 的文件大小`;
}

/**
 * 验证视频文件
 * @param filePath 视频文件路径
 * @returns 验证结果
 */
export async function validateVideoFile(filePath: string): Promise<{
  valid: boolean;
  message: string;
  fileSizeMB: number;
  needsCompress: boolean;
}> {
  try {
    // 如果是URI格式（content://, file://等），跳过文件系统验证
    // Video组件可能支持这些URI格式，但fs.statSync不支持
    if (filePath.startsWith('content://') || filePath.startsWith('file://') || 
        filePath.startsWith('http://') || filePath.startsWith('https://')) {
      console.info(`[VideoCompress] URI格式文件，跳过文件系统验证: ${filePath}`);
      // 对于URI格式，返回有效但不检查大小
      return {
        valid: true,
        message: '视频文件已选择（URI格式，无法检查文件大小）',
        fileSizeMB: 0,
        needsCompress: false
      };
    }
    
    // 检查文件是否存在（通过尝试获取文件信息）
    try {
      fs.statSync(filePath);
    } catch (statError) {
      console.error(`[VideoCompress] 文件不存在: ${filePath}`, statError);
      return {
        valid: false,
        message: '视频文件不存在，请重新选择',
        fileSizeMB: 0,
        needsCompress: false
      };
    }
    
    // 获取文件大小
    const fileSizeMB = await getVideoFileSize(filePath);
    
    // 检查是否需要压缩
    const needsCompress = await needsCompression(filePath);
    
    // 检查文件大小是否合理（不能为0）
    if (fileSizeMB === 0) {
      return {
        valid: false,
        message: '视频文件大小为0，可能已损坏',
        fileSizeMB: 0,
        needsCompress: false
      };
    }
    
    // 检查文件是否过大（超过100MB认为不合理）
    if (fileSizeMB > 100) {
      return {
        valid: false,
        message: `视频文件过大 (${fileSizeMB.toFixed(2)} MB)，请先压缩`,
        fileSizeMB: fileSizeMB,
        needsCompress: true
      };
    }
    
    return {
      valid: true,
      message: needsCompress 
        ? `视频文件较大 (${fileSizeMB.toFixed(2)} MB)，建议压缩到 20MB 以下以获得更好的播放体验`
        : `视频文件大小合适 (${fileSizeMB.toFixed(2)} MB)`,
      fileSizeMB: fileSizeMB,
      needsCompress: needsCompress
    };
  } catch (error) {
    console.error(`[VideoCompress] 验证视频文件失败:`, error);
    return {
      valid: false,
      message: '无法验证视频文件',
      fileSizeMB: 0,
      needsCompress: false
    };
  }
}

