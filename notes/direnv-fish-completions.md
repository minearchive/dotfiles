# direnv の fish hook を fish.nix で持つ理由

`pastel/programs/fish.nix` の `interactiveShellInit` で direnv の fish hook を
自前定義している。upstream の hook をそのまま使えない理由が 2 つある。

## 1. direnv の vendor_conf.d がプロファイル統合で隠れる

direnv は `share/fish/vendor_conf.d/direnv.fish`（中身は `direnv hook fish | source`）
を同梱している。だが `home.packages` で入れた場合、home-manager プロファイルの
`share/fish/vendor_conf.d` は fish 本体の同名ディレクトリへの symlink になり、
direnv 側のファイルは落ちる。結果として hook はどこからも読み込まれない。

```
$ readlink ~/.nix-profile/share/fish/vendor_conf.d
/nix/store/...-fish-4.9.3/share/fish/vendor_conf.d
$ ls ~/.nix-profile/share/fish/vendor_conf.d
(空)
```

そのため `interactiveShellInit`（= `config.fish`）で hook 全体を定義している。
`config.fish` は vendor_conf.d より後に読まれるので、将来 vendor 側が読まれる
ようになっても同じ関数名の再定義で上書きされ、二重実行にはならない。

## 2. upstream の hook は補完を恒久的に壊す（fish 3.7 / 4.x）

upstream（direnv 2.38.2）の `__direnv_update_fish_complete_path` は
`$XDG_DATA_DIRS` の変化に合わせて `fish_complete_path` を組み直して代入する。
fish は **`fish_complete_path` への代入時に autoload 済みの補完を全部捨て、
そのセッション中は二度と読み直さない**。direnv のプロジェクトに入る/出るだけで
`git` などの補完が消える。

再現（direnv 管理の `.envrc` で `XDG_DATA_DIRS` を増やすディレクトリを用意）:

| 手順 | upstream hook | この設定 |
|---|---|---|
| direnv 環境に入る | `git` 補完 82 件 / 追加した補完も読込 | 82 件 / 読込 |
| 環境から出る | `git` 補完 **1 件**（全滅） | 82 件 |
| 再び入る | — | 82 件 |

計測は `complete -C "git " | count`。

## 対処

`fish_complete_path` には一切触らず、`$XDG_DATA_DIRS` に新しく現れた
`fish/vendor_completions.d` 配下の `.fish` を直接 `source` する。

- 一度読んだディレクトリは `$__direnv_fish_complete_paths` で覚えて再読込しない。
- `$fish_complete_path` に最初から入っているディレクトリ（= fish が起動時に
  読み込んだもの）は対象外。
- `$XDG_DATA_DIRS` は fish の path 変数なので `string split ':'` は不要。
  空のとき `string split --` が stdin を読みにいく事故も避けられる。

副作用として、環境を出た後もその環境の補完定義は残る（コマンドが無ければ無害）。

1 プロンプトあたりの `__direnv_update_fish_complete_path` は約 1ms
（upstream は約 2ms）。

## 適応

```sh
sh update-home.sh
```
