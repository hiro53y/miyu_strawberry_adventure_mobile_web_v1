# スマホWeb / PWA版 実装メモ

## 実装済み
- `touchControls` をCanvas上に重ね、左右移動、ジャンプ、ダッシュ、アクション、ショット、PAUSE、RETRY、TITLEをタッチ操作化
- タッチ操作ボタンは、プレイ画面を隠しにくいよう半透明・小型化した
- `InputManager.touch` を本実装し、キーボードと同じアクション名へ統合
- 横向き推奨のスマホレイアウトを追加
- 縦向きスマホでは横向き案内を表示
- HUD、タイトル、リザルトを小型画面向けに圧縮
- `manifest.webmanifest`、`service-worker.js`、`assets/icons/icon.svg` を追加
- Service Workerで主要HTML/CSS/JS/画像/BGM音源をキャッシュ
- `serve_local.py` はMP3のRangeリクエストへ `206 Partial Content` を返すため、スマホSafari系の音声再生確認にも使いやすい

## 使用感
- スマホ横持ちで、左手は移動、右手はジャンプ・ダッシュ・採取・投擲を担当する
- 既存のPC操作は残すため、同じURLをPCでもスマホでも利用できる
- BGMはブラウザ仕様に合わせ、STARTやBGMボタンなどユーザー操作後に再生する

## Netlify公開手順
1. `deliverables/miyu_strawberry_adventure_mobile_web_v1/` をGitHubへ配置する
2. Netlifyで対象リポジトリを選ぶ
3. Build commandは空欄
4. Publish directoryはスマホ版フォルダ
5. 公開後、スマホで横向き表示、タッチ操作、BGM、PWAインストールを確認する

## 実機確認項目
- iPhone Safariで横向き案内と横向きプレイが成立する
- Android Chromeでタッチ操作が成立する
- JUMP / DASH の同時押しができる
- ACTION採取、SHOT投擲、PAUSE、RETRY、TITLEが反応する
- ホーム画面追加後にスタンドアロン表示される
- ランキングが同一ブラウザのlocalStorageへ保存される

## 今後の改善候補
- 仮想スティック化
- タッチボタン位置のカスタマイズ
- スマホ向け難易度調整
- Service Workerのキャッシュ更新通知
- CapacitorによるiOS/Androidネイティブ包み込み
