/**
 * 类型声明：为缺失的 @ljharb/tsconfig 包提供声明
 * 用于修复 call-bind-apply-helpers 的 tsconfig.json 引用错误
 */

declare module '@ljharb/tsconfig' {
  const config: {
    compilerOptions: Record<string, any>;
    [key: string]: any;
  };
  export = config;
}

