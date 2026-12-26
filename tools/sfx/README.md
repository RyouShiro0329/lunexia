# 音效工具

聽不到聲音的 AI 靠這裡的工具量音效、找錄音。好不好聽仍由主人決定。

| 檔案 | 用途 |
|---|---|
| `mix.py`、`mix_world.py` | 把 CC0 錄音混成 `tools/web/sfx/*.mp3`，來源記在 `CREDITS.md` |
| `mix_arts.py` | 招式、屬性與魔物倒下的聲音。錄音會自動下載，誰都能重混；跑完印出要貼進 `audio.js` 的音量 |
| `render_bank.js` | 把網頁版的聲音算成 Android 版用的 `assets/audio/bank.*` |
| `setup.sh` | 安裝 Earshot。雲端環境重開後要再跑一次，約一分鐘 |
| `listen.py` | 量遊戲現有音效的音量、尾音、版本差（要先跑 `setup.sh`） |
| `openverse.py` | 到 Openverse 找 CC0 與公有領域的錄音，不用安裝 |

## Earshot

```
tools/sfx/setup.sh
E=~/.cache/lunexia/earshot/bin
$E/python tools/sfx/listen.py                          # 全部音效的總表
$E/python tools/sfx/listen.py --out /tmp/bank squeal   # 拆出單一音檔
$E/earshot describe /tmp/bank/squeal_0.ogg             # 聽起來像什麼
$E/earshot match /tmp/bank/squeal_0.ogg "a pig squealing"
$E/earshot ab 舊.ogg 新.ogg                            # 兩個聲音差在哪裡
$E/earshot make "a footstep on gravel" -o step.ogg     # 產生音效，做出來的可以商用
```

- 描述用英文寫。除了 `measure` 和 `make`，每個指令都要先花約 20 秒載入模型；要聽很多個就寫一支 Python，用 `from earshot import api`。
- 可以相信：音量、時間長短、「是不是這一類聲音」。只能參考：混在一起的聲音裡各是什麼、0.5 秒以下短音的分類。不能判斷：好不好聽、合不合氣氛、授權。
- `llm` 指令會把聲音上傳給 Google，不使用。

## Openverse

```
tools/sfx/openverse.py --sec 5 "wolf howl"
tools/sfx/openverse.py --get <編號> 存檔位置.mp3
```

- 沒有金鑰，一天只能搜 10 次，還和同一個對外位址的其他人共用，常常第一次就被擋。
- 用進遊戲之前，到來源頁面再確認一次授權，並把下載時印出的那一行加進 `CREDITS.md`。
- Freesound 的檔案是試聽用的 MP3，不是原始 WAV。
