/**
 * 类型声明文件：修复 call-bind-apply-helpers 的类型定义
 * 用于覆盖 node_modules 中有问题的类型定义
 */

declare module 'call-bind-apply-helpers' {
  type RemoveFromTuple<
    Tuple extends readonly unknown[],
    RemoveCount extends number,
    Index extends 1[] = []
  > = Index["length"] extends RemoveCount
    ? Tuple
    : Tuple extends [infer First, ...infer Rest]
    ? RemoveFromTuple<Rest, RemoveCount, [...Index, 1]>
    : Tuple;

  type ConcatTuples<
    Prefix extends readonly unknown[],
    Suffix extends readonly unknown[]
  > = [...Prefix, ...Suffix];

  type ExtractFunctionParams<T> = T extends (this: infer TThis, ...args: infer P extends readonly unknown[]) => infer R
    ? { thisArg: TThis; params: P; returnType: R }
    : never;

  type BindFunction<
    T extends (this: any, ...args: any[]) => any,
    TThis,
    TBoundArgs extends readonly unknown[],
    ReceiverBound extends boolean
  > = ExtractFunctionParams<T> extends {
    thisArg: infer OrigThis;
    params: infer P extends readonly unknown[];
    returnType: infer R;
  }
    ? ReceiverBound extends true
      ? (...args: RemoveFromTuple<P, Extract<TBoundArgs["length"], number>>) => R extends [OrigThis, ...infer Rest]
        ? [TThis, ...Rest]
        : R
      : <U, RemainingArgs extends RemoveFromTuple<P, Extract<TBoundArgs["length"], number>>>(
          thisArg: U,
          ...args: RemainingArgs
        ) => R extends [OrigThis, ...infer Rest]
        ? [U, ...ConcatTuples<TBoundArgs, Rest>]
        : R
    : never;

  // 简化版本的类型声明（兼容旧版 TypeScript）
  function callBind<T extends (this: any, ...args: any[]) => any>(
    args: [fn: T, thisArg: any, ...boundArgs: any[]]
  ): any;
  
  function callBind<T extends (this: any, ...args: any[]) => any>(
    args: [fn: T, ...boundArgs: any[]]
  ): any;
  
  function callBind<TArgs extends readonly unknown[]>(
    args: [fn: Exclude<TArgs[0], Function>, ...rest: TArgs]
  ): never;

  export = callBind;
}

