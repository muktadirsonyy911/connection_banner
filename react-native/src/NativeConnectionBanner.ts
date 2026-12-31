import type { CodegenTypes, TurboModule } from 'react-native';
import { TurboModuleRegistry } from 'react-native';

export type NativeState = {
  status: string;
  banner?: string;
  reconnectCount: CodegenTypes.Int32;
  checking: boolean;
};

export interface Spec extends TurboModule {
  start(config: CodegenTypes.UnsafeObject): void;
  checkNow(): void;
  openSettings(banner: string): void;
  dismissBanner(): void;
  reportNetworkFailure(): void;
  reportServerAnswered(tookMs: number): void;
  /** Height of the status bar or notch over the app's content. */
  getTopInset(): Promise<number>;
  /** Height of the navigation bar or home indicator over the app's content. */
  getBottomInset(): Promise<number>;
  /** Android: height of the open keyboard over the app's content. iOS: 0. */
  getKeyboardInset(): Promise<number>;
  readonly onState: CodegenTypes.EventEmitter<NativeState>;
}

// Null in the app's own Jest tests: the state just stays "connected".
export default TurboModuleRegistry.get<Spec>('ConnectionBanner');
