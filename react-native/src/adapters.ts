import { ConnectionMonitor } from './monitor';

/** An error page is still an answer, unless it comes from a gateway whose server is down. */
function report(status: number | undefined, tookMs: number): void {
  if (status === 502 || status === 503 || status === 504) {
    ConnectionMonitor.reportNetworkFailure();
  } else {
    ConnectionMonitor.reportServerAnswered(tookMs);
  }
}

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
      report(response.status, Date.now() - startedAt);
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
  const answered = (config: object | undefined, status?: number) => {
    const startedAt = config && startTimes.get(config);
    if (startedAt !== undefined) report(status, Date.now() - startedAt);
  };
  const request = axios.interceptors.request.use((config) => {
    startTimes.set(config, Date.now());
    return config;
  });
  const response = axios.interceptors.response.use(
    (answer) => {
      answered(answer.config, answer.status);
      return answer;
    },
    (error) => {
      if (error?.response) answered(error.config, error.response.status);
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
