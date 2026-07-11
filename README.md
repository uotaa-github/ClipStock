# ClipStock MVP

SwiftUI + Share Extension + App Groups + SwiftData で実装した、iPhone/iPad向け共有型クリップボード履歴アプリのMVPです。

## 構成

- `ClipStockApp`: 本体アプリ。履歴一覧、クリップボードへのコピー、削除を担当します。
- `ClipStockShareExtension`: 共有シートからテキスト、URL、画像1枚を受け取り保存します。
- `ClipStockShared`: 本体アプリとShare Extensionで共有するモデル、保存処理、App Group設定です。

## 初回設定

1. `ClipStock.xcodeproj` をXcodeで開きます。
2. Signing & Capabilities で、アプリとShare ExtensionのTeamを設定します。
3. `ClipStockShared/AppGroup.swift` の App Group IDを、自分のBundle IDに合わせたApp Group IDへ変更します。
4. アプリターゲットとShare Extensionターゲットの両方で、同じApp Groupを有効にします。

## ビルド確認

Codex上では次の確認まで完了しています。

- iPhone/iPadシミュレータ向けDebugビルド成功
- 実機向けSDKの署名なしDebugビルド成功
- 実機向けSDKのSigning込みDebugビルド成功
- `project.pbxproj`、plist、entitlements、schemeの構文確認済み

現在の設定値は次の通りです。

- App Bundle ID: `com.akihiko.clipstock`
- Share Extension Bundle ID: `com.akihiko.clipstock.ShareExtension`
- App Group ID: `group.com.akihiko.clipstock`
- Development Team: `D8RG2GPWUS`

実機インストール後は、共有シートからClipStockを選んでテキスト、URL、画像を保存し、本体アプリの履歴に表示されるか確認してください。

必要であれば、ターミナルで次を実行すると通常の `xcodebuild` もXcode本体を参照します。

```sh
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
```
