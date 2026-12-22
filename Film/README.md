# M-01 介紹短片

成片為 40 秒、1920 × 1080、30 fps、H.264 + AAC。使用專案中的 SceneKit 角色模型與道具，在獨立的攝影棚場景渲染。桌面與日曆資料為示意，沒有擷取使用者桌面。配樂由 music.py 合成，混入 App 的三段咕噥聲。

在目前的 Mac 上，於專案根目錄執行下列命令可重建。需要 Swift、Metal、Python 3、Pillow、NumPy、SciPy、ffmpeg、蘋方繁體與 Avenir Next。render.sh 使用本版專案的 Swift 檔案擷取角色定義。輸出會覆蓋根目錄的同名成片與封面。

```bash
tmp=$(mktemp -d /private/tmp/m01-film.XXXXXX)
bash Film/render.sh "$tmp"
"$tmp/render" "$tmp/sprites"
bash Film/encode.sh "$tmp"
python3 Film/music.py "$tmp"
bash Film/final.sh "$tmp"
```

時間軸依序為 0 秒片頭、4 秒角色、9 秒拖曳、14 秒雙寵物、20 秒授權、22.84 秒回覆、26 秒行程、31 秒碎念、36 秒片尾。
