# スプライト atlas メモ

## どの部分を使っているか
- みゆちゃんの基準画像は `assets/images/miyu_character_sheet_v2_clean.png`
- かずきくんの基準画像は `assets/images/kazuki_character_sheet_v1_clean.png`
- いつきくんの基準画像は `assets/images/itsuki_character_sheet_v1_clean.png`
- 1 行目: `idle`、`runRight`、`runLeft`、`dashRight` / `dashLeft`
- 2 行目: `jump`、`pick`、`damageSmall`、`down`
- 3 行目: `peace`、`point`、`cheer`、`tray`
- `wakeUp` は `down`、`damageSmall`、`idle` をつないだ簡易復帰アニメーション
- かずきくんといつきくんは生成シートの配置に合わせて `KAZUKI_ATLAS`、`ITSUKI_ATLAS` を別定義している

## atlas 定義の見方
- `x`, `y`, `w`, `h`: 元画像上の切り出し矩形
- `anchorX`, `anchorY`: 描画時の足元基準位置
- `frameHold`: フレームごとの表示時間補正

## 切り出し座標の調整方法
1. `game.js` の対象キャラクター atlas を編集する
2. 余白が広すぎるフレームは `w` / `h` を狭める
3. 足元が浮く場合は `anchorY` を増減する
4. 体が左右に揺れる場合は `anchorX` を調整する
5. ダッシュのようにエフェクト込みのフレームは、体を基準に `anchorX` を合わせる

## うまく切り出せていない可能性がある箇所
- ダッシュはスピード線込みのため、左右余白が広い
- `down` は横長ポーズなので、当たり判定より見た目が大きく見える
- `pick` と `damageSmall` は足元位置の見え方をまだ微調整できる
- かずきくんは生成結果の都合で `cheer` にジャンプ系のポーズを割り当てている
- 各キャラクターは同じ操作に対応しているが、シート内の余白と身長差により `scaleFactor` を個別に持つ

現状は後から微修正しやすい構造を優先している。
