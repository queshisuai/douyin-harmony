/**
 * followBus.ts
 * 简单的关注状态事件总线，用于跨组件同步关注/取关状态
 */

export interface FollowChange {
  authorId: string
  following: boolean
  ts?: number
}

type Listener = (change: FollowChange) => void

class FollowBusClass {
  private listeners: Map<number, Listener> = new Map()
  private nextId = 1

  emit(change: FollowChange) {
    this.listeners.forEach(fn => {
      try {
        fn(change)
      } catch (e) {
        console.warn('[FollowBus] listener error:', e)
      }
    })
  }

  subscribe(listener: Listener): number {
    const id = this.nextId++
    this.listeners.set(id, listener)
    return id
  }

  unsubscribe(id: number) {
    this.listeners.delete(id)
  }
}

export const FollowBus = new FollowBusClass()

