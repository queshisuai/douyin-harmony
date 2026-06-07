/**
 * request.ts
 * 
 * 网络请求封装工具
 * 使用@ohos.net.http实现HTTP请求，包含baseURL配置、token管理、错误处理等
 */

import http from '@ohos.net.http';
import fs from '@ohos.file.fs';
import { StorageUtil } from './storage';

/**
 * 请求配置接口
 */
interface RequestConfig {
  url: string;
  method?: http.RequestMethod;
  data?: any;
  headers?: Record<string, string>;
  timeout?: number;
}

/**
 * 响应数据接口
 */
interface ResponseData<T = any> {
  code: number;
  message: string;
  data: T;
}

/**
 * API基础URL（本地开发配置）
 * 
 * ⚠️ 重要提示：
 * - 真机调试：必须使用电脑的局域网IP地址（不能使用localhost）
 * - 模拟器：可以使用 localhost 或 10.0.2.2
 * - 生产环境：替换为实际服务器地址
 * 
 * 获取IP地址：
 * - Windows: ipconfig → 查找 WLAN 或 以太网的 IPv4 地址
 * - macOS/Linux: ifconfig → 查找局域网IP
 * 
 * 常见IP地址段：
 * - 192.168.x.x（家庭路由器）
 * - 10.x.x.x（企业网络）
 * - 172.16-31.x.x（企业网络）
 */
// 本地开发：使用电脑的局域网IP（真机调试必须）
// 如果使用模拟器，可以改为 'http://localhost:3000'
const BASE_URL = 'http://10.142.195.116:3000';  // 请根据你的实际IP修改（模拟器使用 localhost:3000）

/**
 * 构建查询字符串
 */
function buildQueryString(params: Record<string, any>): string {
  const parts: string[] = [];
  for (const key in params) {
    if (params.hasOwnProperty(key) && params[key] !== undefined && params[key] !== null) {
      parts.push(`${encodeURIComponent(key)}=${encodeURIComponent(String(params[key]))}`);
    }
  }
  return parts.join('&');
}

/**
 * 创建HTTP请求
 */
function createRequest(): http.HttpRequest {
  return http.createHttp();
}

/**
 * 获取请求头（包含token）
 */
async function getHeaders(customHeaders?: Record<string, string>): Promise<Record<string, string>> {
  const headers: Record<string, string> = {
    'Content-Type': 'application/json',
    ...customHeaders
  };

  // 从存储中获取token，优先 StorageUtil，兜底从 AppStorage 读取
  let token = await StorageUtil.get<string>('token');
  if (!token) {
    try {
      const appToken = AppStorage.get<string>('token');
      if (appToken) {
        token = appToken;
        // 回写到 StorageUtil，后续请求复用
        await StorageUtil.set('token', appToken);
      }
    } catch (e) {
      console.warn('[Request] 读取 AppStorage token 失败:', e);
    }
  }
  if (token) {
    headers['Authorization'] = `Bearer ${token}`;
  }

  return headers;
}

/**
 * 发送HTTP请求
 */
export async function request<T = any>(config: RequestConfig): Promise<ResponseData<T>> {
  const httpRequest = createRequest();
  
  // 构建完整URL（在try外面定义，以便在catch中使用）
  let url = config.url.startsWith('http') ? config.url : `${BASE_URL}${config.url}`;
  
  try {
    
    // 获取请求头
    const headers = await getHeaders(config.headers);
    
    // 如果是GET请求且有参数，将参数拼接到URL
    if ((!config.method || config.method === http.RequestMethod.GET) && config.data) {
      const params = buildQueryString(config.data);
      if (params) {
        const separator = url.includes('?') ? '&' : '?';
        url = url + separator + params;
      }
    }
    
    // 构建请求选项
    // 增加超时时间：连接超时30秒，读取超时60秒
    const httpRequestOptions: http.HttpRequestOptions = {
      method: config.method || http.RequestMethod.GET,
      header: headers,
      readTimeout: config.timeout || 60000,  // 读取超时：60秒
      connectTimeout: config.timeout ? Math.min(config.timeout, 30000) : 30000,  // 连接超时：30秒（独立设置）
    };

    // 如果是POST/PUT请求，添加请求体
    if (config.method === http.RequestMethod.POST || config.method === http.RequestMethod.PUT) {
      httpRequestOptions.extraData = JSON.stringify(config.data || {});
    }

    console.info(`[Request] ========== 发送请求 ==========`);
    console.info(`[Request] Method: ${config.method || 'GET'}`);
    console.info(`[Request] Original URL: ${config.url}`);
    console.info(`[Request] Full URL: ${url}`);
    console.info(`[Request] BASE_URL: ${BASE_URL}`);
    console.info(`[Request] Headers:`, JSON.stringify(headers));
    if (config.data && (config.method === http.RequestMethod.POST || config.method === http.RequestMethod.PUT)) {
      console.info(`[Request] Body:`, JSON.stringify(config.data));
    }
    console.info(`[Request] ====================================`);
    
    // 发送请求
    const response = await httpRequest.request(url, httpRequestOptions);
    
    console.info(`[Request] Response status: ${response.responseCode}`);
    console.info(`[Request] Response headers:`, JSON.stringify(response.header));
    console.info(`[Request] Response body:`, response.result.toString());
    
    // 检查HTTP状态码（兼容常见的 200/201/204）
    const httpStatus = response.responseCode;
    const successStatuses = [200, 201, 204];
    if (!successStatuses.includes(httpStatus)) {
      const errorMsg = `HTTP ${httpStatus}: ${response.result?.toString() ?? ''}`;
      console.error(`[Request] HTTP Error:`, errorMsg);
      throw new Error(`服务器错误 (${httpStatus})`);
    }
    
    // 解析响应（兼容 204/空响应体的场景）
    let result: ResponseData<T>;
    const rawResult = response.result ? response.result.toString() : '';
    if (httpStatus === 204 || rawResult === '' || rawResult === 'null') {
      // 部分后端在 DELETE 等接口返回 204，无响应体，视为成功
      result = {
        code: 200,
        message: '',
        data: null as unknown as T
      };
    } else {
      try {
        result = JSON.parse(rawResult);
      } catch (parseError) {
        console.error(`[Request] Parse Error:`, parseError);
        console.error(`[Request] Raw response:`, rawResult);
        throw new Error('服务器返回格式错误');
      }
    }
    
    // 检查业务状态码
    if (result.code === 200 || result.code === 0) {
      return result;
    } else {
      console.error(`[Request] Business Error:`, result);
      throw new Error(result.message || '请求失败');
    }
  } catch (error) {
    console.error('[Request] ========== Request Error ==========');
    console.error('[Request] URL:', url);
    console.error('[Request] Method:', config.method || 'GET');
    console.error('[Request] Error type:', typeof error);
    
    // 处理错误信息（ArkTS不支持in操作符和对象字面量类型）
    let errorMessage = '';
    if (error && typeof error === 'object') {
      // 使用类型断言和属性访问
      const errorObj = error as Record<string, Object>;
      if (errorObj['message']) {
        errorMessage = String(errorObj['message']);
        console.error('[Request] Error message:', errorMessage);
      } else {
        console.error('[Request] Full error:', error);
      }
    } else if (typeof error === 'string') {
      errorMessage = error;
      console.error('[Request] Error message:', errorMessage);
    } else {
      console.error('[Request] Full error:', error);
    }
    
    // 根据错误类型返回更友好的错误信息
    if (errorMessage) {
      // 检查是否是超时错误
      if (errorMessage.includes('Timeout') || errorMessage.includes('timeout') || errorMessage.includes('超时')) {
        const serverUrl = BASE_URL.replace('http://', '').replace('https://', '');
        throw new Error(`连接超时，请检查：\n1. 后端服务器是否运行（http://${serverUrl}）\n2. IP地址是否正确\n3. 设备与电脑是否在同一网络`);
      }
      throw new Error(errorMessage);
    } else {
      const serverUrl = BASE_URL.replace('http://', '').replace('https://', '');
      throw new Error(`网络错误，请检查：\n1. 后端服务器是否运行（http://${serverUrl}）\n2. IP地址是否正确\n3. 设备与电脑是否在同一网络`);
    }
  } finally {
    httpRequest.destroy();
  }
}

/**
 * GET请求
 */
export function get<T = any>(url: string, params?: any, headers?: Record<string, string>): Promise<ResponseData<T>> {
  return request<T>({
    url,
    method: http.RequestMethod.GET,
    data: params,
    headers
  });
}

/**
 * POST请求
 */
export function post<T = any>(url: string, data?: any, headers?: Record<string, string>): Promise<ResponseData<T>> {
  return request<T>({
    url,
    method: http.RequestMethod.POST,
    data,
    headers
  });
}

/**
 * PUT请求
 */
export function put<T = any>(url: string, data?: any, headers?: Record<string, string>): Promise<ResponseData<T>> {
  return request<T>({
    url,
    method: http.RequestMethod.PUT,
    data,
    headers
  });
}

/**
 * DELETE请求
 */
export function del<T = any>(url: string, headers?: Record<string, string>): Promise<ResponseData<T>> {
  return request<T>({
    url,
    method: http.RequestMethod.DELETE,
    headers
  });
}

/**
 * 上传文件（FormData）
 */
export async function uploadFile<T = any>(
  url: string, 
  filePath: string, 
  fieldName: string = 'file',
  additionalData?: Record<string, string>,
  headers?: Record<string, string>
): Promise<ResponseData<T>> {
  const httpRequest = createRequest();
  let fullUrl = url.startsWith('http') ? url : `${BASE_URL}${url}`;
  
  try {
    // 获取请求头（包含token，但不设置Content-Type，让系统自动设置）
    const requestHeaders = await getHeaders(headers);
    // 移除Content-Type，让系统根据FormData自动设置
    delete requestHeaders['Content-Type'];
    
    // 处理文件路径：尽量原样尝试，再做兜底转换
    const candidates: string[] = [];
    candidates.push(filePath); // 先尝试原始 URI（含 file:// 或 content://）
    
    // 去掉 file:// 前缀的版本
    let strippedPath = filePath;
    if (strippedPath.startsWith('file://')) {
      strippedPath = strippedPath.replace('file://', '');
      if (strippedPath.startsWith('///')) {
        strippedPath = strippedPath.substring(2); // 保留一个斜杠
      }
      candidates.push(strippedPath);
    }
    
    // 针对常见 Download 前缀补充候选
    const addDownloadCandidates = (p: string) => {
      if (!p) return;
      if (!p.startsWith('/')) {
        candidates.push(`/${p}`);
      }
      if (p.startsWith('/Download')) {
        candidates.push(`/sdcard${p}`);
        candidates.push(`/storage/emulated/0${p}`);
      }
      if (p.startsWith('Download')) {
        candidates.push(`/sdcard/${p}`);
        candidates.push(`/storage/emulated/0/${p}`);
      }
      if (p.startsWith('/docs/storage/Users/currentUser/Download')) {
        const tail = p.replace('/docs/storage/Users/currentUser', '');
        candidates.push(`/sdcard${tail}`);
        candidates.push(`/storage/emulated/0${tail}`);
        candidates.push(`/storage/media/local${tail}`);
      }
      if (p.startsWith('docs/storage/Users/currentUser/Download')) {
        const tail = p.replace('docs/storage/Users/currentUser', '');
        candidates.push(`/sdcard${tail}`);
        candidates.push(`/storage/emulated/0${tail}`);
        candidates.push(`/storage/media/local${tail}`);
        candidates.push(`/${p}`);
      }
    };
    
    addDownloadCandidates(filePath);
    addDownloadCandidates(strippedPath);
    
    console.info(`[Upload] 原始路径: ${filePath}`);
    console.info(`[Upload] 候选路径列表: ${JSON.stringify(candidates)}`);
    
    // 检查文件是否存在，依次尝试候选（支持 file:// / content:// 直接打开）
    let fileSize: number = 0;
    let file: fs.File;
    let foundPath: string | null = null;
    let lastErrMsg = '';
    for (const candidate of candidates) {
      try {
        // 先尝试直接打开（支持 file:// / content:// / 绝对路径）
        file = fs.openSync(candidate, fs.OpenMode.READ_ONLY);
        const stat = fs.statSync(file.fd);
        if (!stat.isFile()) {
          fs.closeSync(file);
          lastErrMsg = `路径不是文件: ${candidate}`;
          continue;
        }
        fileSize = stat.size;
        foundPath = candidate;
        console.info(`[Upload] 文件存在，使用路径: ${candidate}，大小: ${fileSize} bytes`);
        break;
      } catch (error) {
        const err = error as Error;
        lastErrMsg = err.message;
        console.warn(`[Upload] 文件检查失败: ${candidate} => ${err.message}`);
        // 若已打开但后续失败，确保关闭
        try { if (file) fs.closeSync(file); } catch (_) {}
      }
    }
    
    if (!foundPath) {
      throw new Error(`文件不存在或无法访问，请确认文件已保存到本地（如 /sdcard/Download）。详情: ${lastErrMsg}`);
    }
    
    // 读取文件
    // 注意：如果在上面循环中已打开 file，需要避免重复打开
    if (!file) {
      try {
        file = fs.openSync(foundPath, fs.OpenMode.READ_ONLY);
        console.info(`[Upload] 文件打开成功，路径: ${foundPath}`);
      } catch (error) {
        const err = error as Error;
        console.error(`[Upload] 无法打开文件: ${foundPath}`, err);
        throw new Error(`无法打开文件: ${err.message}`);
      }
    }
    
    // 构建FormData（使用multipart/form-data）
    // 注意：HarmonyOS的http模块需要手动构建multipart数据
    const boundary = '----WebKitFormBoundary' + Date.now();
    requestHeaders['Content-Type'] = `multipart/form-data; boundary=${boundary}`;
    
    // 构建multipart body
    let body = '';
    
    // 添加额外数据
    if (additionalData) {
      for (const key in additionalData) {
        body += `--${boundary}\r\n`;
        body += `Content-Disposition: form-data; name="${key}"\r\n\r\n`;
        body += `${additionalData[key]}\r\n`;
      }
    }
    
    // 添加文件数据
    // 从实际文件路径提取文件名
    const fileName = foundPath.split('/').pop() || foundPath.split('\\').pop() || 'file.bin';
    // 根据扩展名设置content-type，避免封面上传被拒绝
    const extLower = fileName.toLowerCase();
    let contentType = 'application/octet-stream';
    if (extLower.endsWith('.mp4') || extLower.endsWith('.mov') || extLower.endsWith('.mkv')) {
      contentType = 'video/mp4';
    } else if (extLower.endsWith('.jpg') || extLower.endsWith('.jpeg')) {
      contentType = 'image/jpeg';
    } else if (extLower.endsWith('.png')) {
      contentType = 'image/png';
    } else if (extLower.endsWith('.webp')) {
      contentType = 'image/webp';
    } else if (extLower.endsWith('.gif')) {
      contentType = 'image/gif';
    }
    console.info(`[Upload] 文件名: ${fileName}, contentType: ${contentType}`);
    
    body += `--${boundary}\r\n`;
    body += `Content-Disposition: form-data; name="${fieldName}"; filename="${fileName}"\r\n`;
    body += `Content-Type: ${contentType}\r\n\r\n`;
    
    // 读取文件内容
    const buffer = new ArrayBuffer(fileSize);
    fs.readSync(file.fd, buffer, { offset: 0, length: fileSize });
    fs.closeSync(file);
    
    // 将文本转换为Uint8Array
    function stringToUint8Array(str: string): Uint8Array {
      const arr = new Uint8Array(str.length);
      for (let i = 0; i < str.length; i++) {
        arr[i] = str.charCodeAt(i);
      }
      return arr;
    }
    
    const bodyText = stringToUint8Array(body);
    const bodyEnd = stringToUint8Array(`\r\n--${boundary}--\r\n`);
    
    // 合并数据
    const totalLength = bodyText.byteLength + buffer.byteLength + bodyEnd.byteLength;
    const combinedBuffer = new ArrayBuffer(totalLength);
    const combinedView = new Uint8Array(combinedBuffer);
    
    combinedView.set(bodyText, 0);
    combinedView.set(new Uint8Array(buffer), bodyText.byteLength);
    combinedView.set(bodyEnd, bodyText.byteLength + buffer.byteLength);
    
    console.info(`[Upload] 上传文件: ${fileName}, 大小: ${fileSize} bytes`);
    
    // 发送请求
    const httpRequestOptions: http.HttpRequestOptions = {
      method: http.RequestMethod.POST,
      header: requestHeaders,
      extraData: combinedBuffer,
      readTimeout: 300000, // 5分钟超时
      connectTimeout: 60000
    };
    
    const response = await httpRequest.request(fullUrl, httpRequestOptions);
    
    console.info(`[Upload] 响应状态: ${response.responseCode}`);
    
    if (response.responseCode !== 200) {
      throw new Error(`上传失败 (${response.responseCode})`);
    }
    
    const result: ResponseData<T> = JSON.parse(response.result.toString());
    
    if (result.code === 200 || result.code === 0) {
      return result;
    } else {
      throw new Error(result.message || '上传失败');
    }
  } catch (error) {
    console.error('[Upload] 上传错误:', error);
    throw error;
  } finally {
    httpRequest.destroy();
  }
}

