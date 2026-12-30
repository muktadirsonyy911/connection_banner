import { readFileSync } from 'fs';
import { join } from 'path';
import { Text } from 'react-native';
import { act, create, type ReactTestRenderer } from 'react-test-renderer';

const mockNative = {
  emit: (_: object) => {},
  onState: jest.fn((listener: (state: object) => void) => {
    mockNative.emit = listener;
    return { remove() {} };
  }),
  start: jest.fn(),
  checkNow: jest.fn(),
  dismissBanner: jest.fn(),
  reportNetworkFailure: jest.fn(),
  reportServerAnswered: jest.fn(),
  getTopInset: jest.fn(() => Promise.resolve(24)),
};
jest.mock('../NativeConnectionBanner', () => ({
  __esModule: true,
  // Imports run before mockNative is set.
  get default() {
    return mockNative;
  },
}));

import {
  ConnectionBannerProvider,
  useConnection,
  useOnReconnect,
  watchAxios,
  watchFetch,
} from '..';
import { COLORS, own, wordsFor } from '../style';

const spec = JSON.parse(
  readFileSync(join(__dirname, '../../../spec/banner.json'), 'utf8'),
);

beforeEach(() => jest.clearAllMocks());

test('words and colours match spec/banner.json', () => {
  expect(COLORS).toEqual(spec.colors);
  for (const language of ['en', 'bn']) {
    const { retry, dismiss, ...texts } = spec.texts[language];
    const words = wordsFor(language);
    expect(words.retry).toBe(retry);
    expect(words.dismiss).toBe(dismiss);
    const ours = Object.fromEntries(
      Object.entries(words.texts).map(([k, v]) => [k, [v.title, v.message]]),
    );
    expect(ours).toEqual(texts);
  }
  expect(wordsFor('bn-BD')).toBe(wordsFor('bn'));
  expect(wordsFor('fr')).toBe(wordsFor('en'));
});

test("the app's own offline look serves Wi-Fi and mobile data too", () => {
  const colors = { offline: 'black', wifi_no_internet: 'grey' };
  expect(own(colors, 'mobile_no_internet')).toBe('black');
  expect(own(colors, 'wifi_no_internet')).toBe('grey');
  expect(own(colors, 'slow')).toBeUndefined();
});

test('provider shows the state and its banner', async () => {
  jest.useFakeTimers();
  const onReconnect = jest.fn();
  const Screen = () => {
    const { status, isOnline } = useConnection();
    useOnReconnect(onReconnect);
    return <Text>{`${status} ${isOnline}`}</Text>;
  };
  let tree!: ReactTestRenderer;
  await act(async () => {
    tree = create(
      <ConnectionBannerProvider
        serverUrl="https://a.com"
        config={{ slowAfterMs: 1000, recoverWithinMs: undefined }}
        bannerStyle={{ language: 'en', titleStyle: { fontFamily: 'Own' } }}
      >
        <Screen />
      </ConnectionBannerProvider>,
    );
  });
  expect(mockNative.start).toHaveBeenCalledWith({
    serverUrl: 'https://a.com',
    slowAfterMs: 1000,
  });
  const json = () => JSON.stringify(tree.toJSON());
  expect(json()).toContain('connected true');

  await act(async () =>
    mockNative.emit({ status: 'disconnected', banner: 'offline', reconnectCount: 0 }),
  );
  expect(json()).toContain('disconnected false');
  const [title, message] = spec.texts.en.offline;
  const text = (words: string) =>
    tree.root.findAllByType(Text).find((node) => node.props.children === words)!;
  expect(text(title).props.numberOfLines).toBe(1);
  expect(text(title).props.style).toContainEqual({ fontFamily: 'Own' });
  expect(text(message).props.numberOfLines).toBe(2);
  const button = (label: string) =>
    tree.root.findAll(
      (node) =>
        typeof node.props.onPress === 'function' &&
        (node.props.accessibilityLabel === label ||
          node.findAll((n) => n.props.children === label).length > 0),
    )[0]!;
  button('Retry').props.onPress();
  button('Dismiss').props.onPress();
  expect(mockNative.checkNow).toHaveBeenCalledTimes(1);
  expect(mockNative.dismissBanner).toHaveBeenCalledTimes(1);
  expect(onReconnect).not.toHaveBeenCalled();

  // No "banner" key means no banner.
  await act(async () => mockNative.emit({ status: 'connected', reconnectCount: 1 }));
  expect(json()).toContain('connected true');
  expect(onReconnect).toHaveBeenCalledTimes(1);
  await act(async () => tree.unmount());
  jest.useRealTimers();
});

test('watchFetch reports answers and failures, not aborts', async () => {
  await watchFetch(async () => ({ status: 500 }) as Response)('https://a.com');
  expect(mockNative.reportServerAnswered).toHaveBeenCalledTimes(1);

  await watchFetch(async () => ({ status: 503 }) as Response)('https://a.com');
  expect(mockNative.reportNetworkFailure).toHaveBeenCalledTimes(1);
  mockNative.reportNetworkFailure.mockClear();

  const failing = (error: Error) => watchFetch(() => Promise.reject(error));
  await expect(failing(new TypeError('Network request failed'))('x')).rejects.toThrow();
  expect(mockNative.reportNetworkFailure).toHaveBeenCalledTimes(1);

  const abort = Object.assign(new Error('Aborted'), { name: 'AbortError' });
  await expect(failing(abort)('x')).rejects.toThrow();
  expect(mockNative.reportNetworkFailure).toHaveBeenCalledTimes(1);
});

test('watchAxios reports answers and failures, not cancels', async () => {
  let onRequest: any, onAnswer: any, onError: any;
  const eject = jest.fn();
  const undo = watchAxios({
    interceptors: {
      request: { use: (f) => ((onRequest = f), 1), eject },
      response: { use: (f, g) => ((onAnswer = f), (onError = g), 2), eject },
    },
  });
  const config = {};
  onRequest(config);
  onAnswer({ config });
  await expect(onError({ config, response: { status: 500 } })).rejects.toBeDefined();
  expect(mockNative.reportServerAnswered).toHaveBeenCalledTimes(2);
  await expect(onError({ config, code: 'ERR_CANCELED' })).rejects.toBeDefined();
  expect(mockNative.reportNetworkFailure).not.toHaveBeenCalled();
  await expect(onError({ config, code: 'ERR_NETWORK' })).rejects.toBeDefined();
  expect(mockNative.reportNetworkFailure).toHaveBeenCalledTimes(1);
  undo();
  expect(eject).toHaveBeenCalledTimes(2);
});
