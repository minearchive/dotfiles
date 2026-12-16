# YuMic (WO Mic client) for NixOS

WO Mic アプリを Wi-Fi 経由で仮想マイク (`YuMic_Microphone`) として使うクライアント
[Excez0/yumic-server](https://github.com/Excez0/yumic-server) の Nix パッケージです。

## すぐに起動

```bash
nix run ~/dotfiles#yumic
```

## 常設の設定

- パッケージ: `pastel/programs/yumic.nix` (Home Manager)
- スマホからの音声 (UDP 49152) の許可: `hosts/shared/configuration.nix`

アプリランチャーに **YuMic** が現れます。ターミナルからは `yumic-server` で起動できます。

## 使い方

1. スマホの WO Mic アプリで接続方式を **Wi-Fi** にし、開始して表示される IP アドレスを確認
2. `yumic-server` を起動し、IP を入力して **Connect**
3. Discord / OBS / ブラウザなどの入力デバイスに `YuMic_Microphone` を選択

## メモ

- PipeWire の `pipewire-pulse` 上で `pactl load-module module-pipe-source` を使って
  仮想ソースを作成します (pulseaudio パッケージの `pactl` はラッパーで PATH に追加済み)。
- プロトコル: TCP 8125 (制御) + UDP 49152 (Opus 48kHz mono)。
- 公式 AppImage は libopus を同梱しておらず `appimage-run` では起動できないため、
  ソースからビルドするこのパッケージを使用します。
