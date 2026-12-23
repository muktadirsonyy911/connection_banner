import { useEffect, useRef, useSyncExternalStore } from 'react';
import { ConnectionMonitor, isOnline, type ConnectionState } from './monitor';

/** The connection, kept up to date. */
export function useConnection(): ConnectionState & {
  isOnline: boolean;
  checkNow: () => void;
} {
  const state = useSyncExternalStore(
    ConnectionMonitor.subscribe,
    ConnectionMonitor.getState,
    ConnectionMonitor.getState,
  );
  return {
    ...state,
    isOnline: isOnline(state.status),
    checkNow: ConnectionMonitor.checkNow,
  };
}

/** Runs `action` each time the app gets back online, to load again what failed. */
export function useOnReconnect(action: () => void): void {
  const latest = useRef(action);
  useEffect(() => {
    latest.current = action;
  });
  useEffect(() => {
    let seen = ConnectionMonitor.getState().reconnectCount;
    return ConnectionMonitor.subscribe(() => {
      const { reconnectCount } = ConnectionMonitor.getState();
      if (reconnectCount !== seen) {
        seen = reconnectCount;
        latest.current();
      }
    });
  }, []);
}
