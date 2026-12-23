import { ConnectionMonitor } from './monitor';

/**
 * `fetch` that also tells the monitor what each call saw. Never changes the
 * call. Use it for calls to the app's own server only: another site being
 * down says nothing about yours.
 */
export function watchFetch(inner: typeof fetch = fetch): typeof fetch {
  return async (...args: Parameters<typeof fetch>) => {
    const startedAt = Date.now();
    try {
      const response = await inner(...args);
      ConnectionMonitor.reportServerAnswered(Date.now() - startedAt);
      return response;
    } catch (error) {
      // An abort is the app's own doing.
      if ((error as Error | undefined)?.name !== 'AbortError') {
        ConnectionMonitor.reportNetworkFailure();
      }
      throw error;
    }
  };
}

/** The parts of an axios instance used here, so axios is no dependency. */
interface AxiosLike {
  interceptors: {
    request: {
      use(onRequest: (config: any) => any): number;
      eject(id: number): void;
    };
    response: {
      use(onAnswer: (response: any) => any, onError: (error: any) => any): number;
      eject(id: number): void;
    };
  };
}

const NETWORK_CODES = ['ERR_NETWORK', 'ECONNABORTED', 'ETIMEDOUT'];

/**
 * Tells the monitor what each call of an axios instance saw. Give it the
 * instance for the app's own server. Returns a function that undoes it.
 */
export function watchAxios(axios: AxiosLike): () => void {
  const startTimes = new WeakMap<object, number>();
  const answered = (config: object | undefined) => {
    const startedAt = config && startTimes.get(config);
    if (startedAt !== undefined) {
      ConnectionMonitor.reportServerAnswered(Date.now() - startedAt);
    }
  };
  const request = axios.interceptors.request.use((config) => {
    startTimes.set(config, Date.now());
    return config;
  });
  const response = axios.interceptors.response.use(
    (answer) => {
      answered(answer.config);
      return answer;
    },
    (error) => {
      // An error page is still an answer: the server is reachable.
      if (error?.response) answered(error.config);
      else if (NETWORK_CODES.includes(error?.code)) {
        ConnectionMonitor.reportNetworkFailure();
      }
      return Promise.reject(error);
    },
  );
  return () => {
    axios.interceptors.request.eject(request);
    axios.interceptors.response.eject(response);
  };
}
