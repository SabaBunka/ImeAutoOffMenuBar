# ImeAutoOffMenuBar

macOS向けのメニューバーアプリです。アクティブなアプリが切り替わったときに、IMEを自動的に英数入力（ABC/US）へ切り替えます。

## 概要

- アプリの起動中にフォーカスが切り替わると、自動的にIMEを英数モードに切り替え
- 最終入力から指定秒数が経過したときに、IMEを英数モードに切り替え
- メニューバーアイコンから機能の有効/無効を切り替え
- ログイン時の自動起動設定
- アプリケーションのバンドルIDを除外リストに追加する機能あり（設定はUserDefaultsで管理）

## システム要件

- macOS 13.0 以上

## 設定

- `UserDefaults` を使って以下の値を保存
  - `isEnabled`: 機能の有効/無効
  - `isIdleOffEnabled`: 最終入力後オフの有効/無効
  - `idleOffDelaySeconds`: 最終入力後オフの秒数
  - `isLaunchAtLoginEnabled`: ログイン時起動の有効/無効
  - `excludedBundleIdentifiers`: IME自動切替を行わないアプリのバンドルIDリスト

## 付録

- `Info.plist` に `LSUIElement` が `true` になっているため、通常の Dock アイコンは表示されずメニューバーアプリとして動作します。
