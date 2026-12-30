# @wefterjs/secure-storage

Official Wefter plugin for hardware-backed encrypted key-value storage on Android and iOS.

## Features

- Hardware-backed AES-256 GCM encryption on Android using a key in the Android Keystore.
- Secure credential isolation on iOS using Apple Keychain Services.
- Simple asynchronous key-value API (`set`, `get`, `remove`).
- Data remains persisted across application updates and device reboots, isolated from plain browser storage.

## When to use secure storage

Use this plugin for security-sensitive data:

- Authentication tokens (JWT, OAuth refresh tokens)
- User passwords or cryptographic keys
- Payment session identifiers

For standard non-sensitive data (user interface preferences, theme choices, cached query results, drafts), use [`@wefterjs/storage`](https://github.com/Wefters/Storage). Plain storage avoids the cryptographic overhead of hardware keystores and allows storing structured JSON objects directly.

## Installation and setup

Install the plugin package in your Wefter application:

```bash
wefter add @wefterjs/secure-storage
wefter sync
```

No additional runtime permissions are required on either platform.

## JavaScript API reference

Import `SecureStorage` from `@wefterjs/secure-storage`:

```ts
import { SecureStorage } from "@wefterjs/secure-storage";
```

### Store an encrypted value

Persists a secret string value under a key:

```ts
await SecureStorage.set({
  key: "auth_token",
  value: "eyJh...",
});
```

Resolves with `{ success: true }`.

On iOS a value can only be read while the phone is unlocked. For a secret that [background jobs](https://github.com/Wefters/Background) use, such as an access token, pass `availableInBackground: true`; it can then be read with a locked screen too, once the phone has been unlocked since it started. Later writes keep this setting unless they pass it again.

```ts
await SecureStorage.set({ key: "auth_token", value: token, availableInBackground: true });
```

### Retrieve and decrypt a value

```ts
const { value } = await SecureStorage.get({
  key: "auth_token",
});

if (value !== null) {
  console.log("Decrypted token:", value);
} else {
  console.log("No value found for key");
}
```

Returns `{ value: null }` if the key does not exist. On iOS it rejects with `LOCKED` when the phone is locked and the value is not `availableInBackground`.

### Remove an item

Permanently removes the stored item:

```ts
await SecureStorage.remove({
  key: "auth_token",
});
```

Resolves with `{ success: true }`.

## Complete usage example

```ts
import { SecureStorage } from "@wefterjs/secure-storage";

export class SessionManager {
  private static readonly TOKEN_KEY = "user_session_token";

  static async saveSession(token: string): Promise<void> {
    await SecureStorage.set({
      key: this.TOKEN_KEY,
      value: token,
    });
  }

  static async getSession(): Promise<string | null> {
    const { value } = await SecureStorage.get({
      key: this.TOKEN_KEY,
    });
    return value;
  }

  static async clearSession(): Promise<void> {
    await SecureStorage.remove({
      key: this.TOKEN_KEY,
    });
  }
}
```

## Platform implementation notes

### Android

- Values are encrypted with AES-256 GCM and kept in `SharedPreferences`.
- The encryption key is created in the Android Keystore and never leaves it.

### iOS

- Uses Apple Keychain Services (`Security` framework).
- Stores items using `kSecClassGenericPassword` with the application bundle identifier as the service domain.
- Values are protected with `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`, or `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly` with `availableInBackground`.

## License

[MIT](LICENSE) © 2026 Sandip Ghimire
