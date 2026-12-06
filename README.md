# ImeAutoOffMenuBar

macOS向けのメニューバーアプリです。アクティブなアプリが切り替わったときに、IMEを自動的に英数入力（ABC/US）へ切り替えます。

## 概要

- アプリ切り替え時オフ: アプリの起動中にフォーカスが切り替わると、自動的にIMEを英数モードに切り替え
- 最終入力後オフ: 最終入力から指定秒数が経過したときに、IMEを英数モードに切り替え
- メニューバーアイコンからアプリ切り替え時オフと最終入力後オフを個別に切り替え
- ログイン時の自動起動設定
- アプリケーションのバンドルIDを除外リストに追加する機能あり（設定はUserDefaultsで管理）

## システム要件

- macOS 13.0 以上

## ビルド方法

### Xcode でビルドする場合

1. `ImeAutoOffMenuBar.xcodeproj` を Xcode で開きます。
   ```bash
   open ImeAutoOffMenuBar.xcodeproj
   ```
2. スキーム `ImeAutoOffMenuBar` を選択してビルド・実行します（`Cmd + B` / `Cmd + R`）。
   - ※ `DEVELOPMENT_TEAM` が未設定（空）のため、環境によっては Signing & Capabilities で Team を設定してください。

### コマンドライン（`xcodebuild`）でビルドする場合

プロジェクト直下で以下を実行します。

```bash
xcodebuild -project ImeAutoOffMenuBar.xcodeproj -scheme ImeAutoOffMenuBar -configuration Release build
```

署名設定（Development Team）なしでローカルビルドする場合は、`CODE_SIGN_IDENTITY="-"` と `CODE_SIGNING_ALLOWED=NO` を指定します（`-derivedDataPath` で出力先を指定できます）。

```bash
xcodebuild -project ImeAutoOffMenuBar.xcodeproj -scheme ImeAutoOffMenuBar -configuration Release -derivedDataPath ./build CODE_SIGN_IDENTITY="-" CODE_SIGNING_ALLOWED=NO build
```

ビルドが成功すると `./build/Build/Products/Release/ImeAutoOffMenuBar.app` が生成されます。Debug ビルドを行う場合は `-configuration Debug` を指定してください。

### XcodeGen でプロジェクトを再生成する場合

`project.yml` を変更した場合などは、以下で `ImeAutoOffMenuBar.xcodeproj` を再生成できます。

```bash
xcodegen generate
```

## 設定

- `UserDefaults` を使って以下の値を保存
  - `isAppSwitchOffEnabled`: アプリ切り替え時オフの有効/無効
  - `isIdleOffEnabled`: 最終入力後オフの有効/無効
  - `idleOffDelaySeconds`: 最終入力後オフの秒数
  - `isLaunchAtLoginEnabled`: ログイン時起動の有効/無効
  - `excludedBundleIdentifiers`: IME自動切替を行わないアプリのバンドルIDリスト

## 付録

- `Info.plist` に `LSUIElement` が `true` になっているため、通常の Dock アイコンは表示されずメニューバーアプリとして動作します。
