# M-01 介紹短片

4.1 版成片為 116 秒、1920 × 1080、30 fps、H.264 + AAC。編譯整個 App 並換掉進入點，直接算出角色、道具與動畫，所以影片與實際版本一致。桌面、行程、PR 與對話為示意，沒有擷取使用者桌面。配樂由 music.py 合成，混入 App 的三段咕噥聲。緋音的兩句台詞由 voice.py 透過 App 的語音程式產生，嘴型依實際長度對準。

在目前的 Mac 上，於專案根目錄執行下列命令可重建。需要 Swift、Metal、Python 3、Pillow、NumPy、SciPy、ffmpeg、蘋方繁體與 Avenir Next，以及根目錄 README 說明的緋音聲音，並先執行 `bash build.sh`。輸出會覆蓋根目錄的 `M-01-Companion-4.1.mp4` 與 `M-01-Cover-4.1.jpg`，不影響先前的影片。先前影片的製作檔在標籤 `m01-v1`、`m01-v3.9` 與 `m01-v4.0`。

```bash
tmp=$(mktemp -d /private/tmp/m01-film.XXXXXX)
bash Film/render.sh "$tmp"
bash Film/encode.sh "$tmp"
python3 Film/music.py "$tmp"
bash Film/final.sh "$tmp"
```

時間軸依序為 0 秒片頭、4 秒七隻角色、10 秒拖曳、15 秒雙寵物、19.2 秒授權與切換、23.9 秒回覆、27 秒 GitHub PR、36 秒天氣與簡報、42 秒照顧、48 秒友情、54 秒夢境與裝當機、61 秒挖寶與探班、68 秒明信片、74 秒記憶與語言、80 秒緋音登場、88 秒中日文語音、98 秒找寵物玩、106 秒星夜禮服、112 秒片尾。夢境與探班的節奏比 App 快。
