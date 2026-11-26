/**
 * Stores small secrets (tokens, credentials) encrypted on the device: in the Keychain on iOS and with an
 * Android Keystore key on Android. Values never leave the device.
 */

import { definePlugin } from "@wefterjs/core";

/** A value to store under `key`. */
export interface SecureStorageSetOptions {
  key: string;
  value: string;
}

/** The key to read. */
export interface SecureStorageGetOptions {
  key: string;
}

/** The stored value, or `null` when there is none. */
export interface SecureStorageGetResult {
  value: string | null;
}

/** The key to delete. */
export interface SecureStorageRemoveOptions {
  key: string;
}

/** Returned by successful writes and removals. */
export interface SecureStorageWriteResult {
  success: true;
}

/** The SecureStorage plugin. */
export const SecureStorage = definePlugin<{
  /** Stores `value` under `key`, replacing any previous value. */
  set: (options: SecureStorageSetOptions) => Promise<SecureStorageWriteResult>;
  /** Reads the value stored under `key`. */
  get: (options: SecureStorageGetOptions) => Promise<SecureStorageGetResult>;
  /** Deletes the value stored under `key`. Removing a missing key succeeds. */
  remove: (options: SecureStorageRemoveOptions) => Promise<SecureStorageWriteResult>;
}>("secure-storage", { set: true, get: true, remove: true });
