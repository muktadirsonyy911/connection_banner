import { readFileSync } from 'fs';
import { join } from 'path';
import {
  AccessibilityInfo,
  Dimensions,
  Keyboard,
  Platform,
  StyleSheet,
  Text,
} from 'react-native';
import { act, create, type ReactTestRenderer } from 'react-test-renderer';

const mockNative = {
  emit: (_: object) => {},
  onState: jest.fn((listener: (state: object) => void) => {
    mockNative.emit = listener;
    return { remove() {} };
  }),
  start: jest.fn(),
  checkNow: jest.fn(),
  openSettings: jest.fn(),
  dismissBanner: jest.fn(),
  reportNetworkFailure: jest.fn(),
  reportServerAnswered: jest.fn(),
  getTopInset: jest.fn(() => Promise.resolve(24)),
  getBottomInset: jest.fn(() => Promise.resolve(34)),
  getKeyboardInset: jest.fn(() => Promise.resolve(0)),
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
  hasSettings,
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
  for (const language of ['en', 'bn', 'hi', 'ar', 'es']) {
    const { retry, settings, checking, dismiss, ...texts } = spec.texts[language];
    const words = wordsFor(language);
    expect(words.retry).toBe(retry);
    expect(words.settings).toBe(settings);
    expect(words.checking).toBe(checking);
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

  expect(json()).not.toContain('Checking…');
  await act(async () =>
    mockNative.emit({
      status: 'disconnected',
      banner: 'offline',
      reconnectCount: 0,
      checking: true,
    }),
  );
  expect(text('Checking…')).toBeDefined();
  // The message stays, unseen, to keep the banner's height.
  expect(StyleSheet.flatten(text(message).props.style).opacity).toBe(0);

  // No "banner" key means no banner.
  await act(async () => mockNative.emit({ status: 'connected', reconnectCount: 1 }));
  expect(json()).toContain('connected true');
  expect(onReconnect).toHaveBeenCalledTimes(1);
  await act(async () => tree.unmount());
  jest.useRealTimers();
});

test('sits at the top or the bottom, clear of bars and keyboard', async () => {
  let onKeyboard: (event: object) => void = () => {};
  const listen = jest
    .spyOn(Keyboard, 'addListener')
    .mockImplementation(((_: string, listener: typeof onKeyboard) => {
      onKeyboard = listener;
      return { remove() {} };
    }) as never);
  const [title] = spec.texts.en.offline;
  const place = async (bannerStyle: object, keyboard = 0) => {
    let tree!: ReactTestRenderer;
    await act(async () => {
      tree = create(
        <ConnectionBannerProvider bannerStyle={{ language: 'en', ...bannerStyle }}>
          <Text>App</Text>
        </ConnectionBannerProvider>,
      );
    });
    await act(async () =>
      mockNative.emit({ status: 'disconnected', banner: 'offline', reconnectCount: 0 }),
    );
    if (keyboard) {
      const screenY = Dimensions.get('screen').height - keyboard;
      await act(async () => onKeyboard({ endCoordinates: { screenY } }));
    }
    const styles: any = {};
    let node: any = tree.root
      .findAllByType(Text)
      .find((n) => n.props.children === title);
    for (; node; node = node.parent) {
      const style = StyleSheet.flatten(node.props.style) ?? {};
      if (style.backgroundColor && style.paddingTop) {
        styles.paddingTop = style.paddingTop;
        styles.paddingBottom = style.paddingBottom;
      }
      if (style.position === 'absolute') {
        styles.top = style.top;
        styles.bottom = style.bottom;
      }
    }
    await act(async () => tree.unmount());
    return styles;
  };
  const position = 'bottom';
  expect(await place({})).toEqual({ top: 0, paddingTop: 28, paddingBottom: 4 });
  expect(await place({ position })).toEqual({ bottom: 0, paddingTop: 4, paddingBottom: 38 });
  const raised = { position, bottomOffset: 49 };
  expect(await place(raised)).toEqual({ bottom: 83, paddingTop: 4, paddingBottom: 4 });
  expect(await place({ position }, 300)).toEqual({ bottom: 300, paddingTop: 4, paddingBottom: 4 });
  expect(await place(raised, 300)).toEqual({ bottom: 300, paddingTop: 4, paddingBottom: 4 });
  listen.mockRestore();
});

test('opens the settings that can fix it, and fades for less motion', async () => {
  const system = Platform.OS;
  const banners = Object.keys(COLORS) as (keyof typeof COLORS)[];
  for (const os of ['android', 'ios'] as const) {
    Platform.OS = os;
    expect(banners.filter(hasSettings).sort()).toEqual([...spec.settings[os]].sort());
  }
  Platform.OS = system;

  const show = async (bannerStyle: object) => {
    let tree!: ReactTestRenderer;
    await act(async () => {
      tree = create(
        <ConnectionBannerProvider bannerStyle={{ language: 'en', ...bannerStyle }}>
          <Text>App</Text>
        </ConnectionBannerProvider>,
      );
    });
    await act(async () =>
      mockNative.emit({ status: 'disconnected', banner: 'app_blocked', reconnectCount: 0 }),
    );
    return tree;
  };
  const press = (tree: ReactTestRenderer, label: string) =>
    tree.root
      .findAll(
        (node) =>
          typeof node.props.onPress === 'function' &&
          node.findAll((n) => n.props.children === label).length > 0,
      )[0]!
      .props.onPress();

  let tree = await show({});
  expect(JSON.stringify(tree.toJSON())).toContain('translateY');
  press(tree, 'Settings');
  expect(mockNative.openSettings).toHaveBeenCalledWith('app_blocked');
  await act(async () => tree.unmount());

  const less = jest
    .spyOn(AccessibilityInfo, 'isReduceMotionEnabled')
    .mockResolvedValue(true);
  tree = await show({ settingsButton: false });
  expect(JSON.stringify(tree.toJSON())).not.toContain('translateY');
  press(tree, 'Retry');
  expect(mockNative.checkNow).toHaveBeenCalledTimes(1);
  await act(async () => tree.unmount());
  less.mockRestore();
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
