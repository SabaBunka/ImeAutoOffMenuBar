# ImeAutoOffMenuBar

macOS向けのメニューバーアプリです。アクティブなアプリが切り替わったときに、IMEを自動的に英数入力（ABC/US）へ切り替えます。

## 概要

- アプリの起動中にフォーカスが切り替わると、自動的にIMEを英数モードに切り替え
- メニューバーアイコンから機能の有効/無効を切り替え
- ログイン時の自動起動を有効/無効にできる
- アプリケーションのバンドルIDを除外リストに追加する機能あり（設定はUserDefaultsで管理）

## 主要コンポーネント

- `AppDelegate.swift`
  - 起動時にFocusMonitorとMenuBarControllerを初期化
  - 設定に基づき起動直後にIMEを英数へ切り替え
- `FocusMonitor.swift`
  - `NSWorkspace.didActivateApplicationNotification` を監視
  - 有効時にアクティブアプリが切り替わるとIME切り替え要求を実行
- `IMEController.swift`
  - `TISSelectInputSource` を使って `ABC` → `US` → ASCII対応入力ソースの順に切り替え
  - デバウンスで連続イベントを抑制
- `MenuBarController.swift`
  - メニューバーアイコンとメニューを構築
  - 「機能: ON/OFF」「ログイン時に起動: ON/OFF」「Quit」
- `AppSettings.swift`
  - UserDefaultsで設定を管理
  - 機能有効、ログイン起動、除外バンドルIDを保持
- `LoginItemManager.swift`
  - `ServiceManagement` を使ってログイン時起動を制御

## システム要件

- macOS 13.0 以上

## 設定

- `UserDefaults` を使って以下の値を保存
  - `isEnabled`: 機能の有効/無効
  - `isLaunchAtLoginEnabled`: ログイン時起動の有効/無効
  - `excludedBundleIdentifiers`: IME自動切替を行わないアプリのバンドルIDリスト

## 付録

- `Info.plist` に `LSUIElement` が `true` になっているため、通常の Dock アイコンは表示されずメニューバーアプリとして動作します。
