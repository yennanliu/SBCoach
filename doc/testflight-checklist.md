# SBCoach — TestFlight checklist / TestFlight 檢查清單

[English](#english) · [繁體中文](#繁體中文)

## English

### 1. Before the build
- [ ] Xcode 15+ installed; `make open` generates the project without warnings
- [ ] Set your Apple Developer team in *Signing & Capabilities*; change the bundle ID `app.sbcoach.SBCoach` if needed
- [ ] `make test` passes
- [ ] Curate ≥ 1 YouTube video per lesson (`lessons.json` → `videos`, plan §5.2) and check that each one still plays
- [ ] Tune `BoardProfiles.json` with real recordings (`swift run sbcoach-analyze …`) for both board types
- [ ] Bump `MARKETING_VERSION` / `CURRENT_PROJECT_VERSION` in `project.yml`

### 2. Device smoke test (real iPhone, both languages)
- [ ] Onboarding: the safety toggle is required; stance, board and mount are saved
- [ ] Lessons: only A0 is unlocked at first; *Mark as done* unlocks the next lesson; videos play online; the offline notice shows in airplane mode
- [ ] Sensor check: calibration (stand still → toes) works with the phone **under the board** (both sides up) and **in a pocket**; the gauge goes orange on toes, blue on heels
- [ ] Practice B4 on a surfskate: a tick on each edge, early finish on pass, results charts, spoken result
- [ ] Practice on a regular skateboard: lower thresholds still detect edges
- [ ] History: trend chart, CSV share opens the share sheet
- [ ] VoiceOver reads the gauge value and the score; Dynamic Type XXL layouts are usable; dark mode looks right
- [ ] Screen stays on during practice; speech works with the silent switch on

### 3. Beta (3–5 riders, plan §7 M5)
- [ ] Mix of surfskate and regular boards, board and pocket mounts
- [ ] Ask each tester to share CSVs from 3+ runs (opt-in, from History)
- [ ] Questions: Could you finish A0 → B6 without help? Did the score match how the run felt? Which tip was unclear?
- [ ] Done when testers complete A0 → B6 without help

## 繁體中文

### 1. 建置前
- [ ] 已安裝 Xcode 15 以上；`make open` 產生專案沒有警告
- [ ] 在 *Signing & Capabilities* 設定 Apple Developer 團隊；必要時修改 bundle ID `app.sbcoach.SBCoach`
- [ ] `make test` 全部通過
- [ ] 每堂課至少挑選 1 部 YouTube 影片（`lessons.json` → `videos`，計畫 §5.2），並確認都能播放
- [ ] 用實際錄製資料（`swift run sbcoach-analyze …`）調整兩種板型的 `BoardProfiles.json`
- [ ] 更新 `project.yml` 中的 `MARKETING_VERSION`／`CURRENT_PROJECT_VERSION`

### 2. 實機冒煙測試（真實 iPhone，兩種語言）
- [ ] 初始設定：必須勾選安全確認；站姿、板型、固定方式有被儲存
- [ ] 課程：一開始只有 A0 解鎖；「標記為完成」會解鎖下一課；連網時影片可播放；飛航模式下顯示離線提示
- [ ] 感測器檢查：手機**固定在板底**（正反面皆可）與**放在口袋**時，校正（保持不動 → 壓腳尖）都能成功；壓腳尖時儀表變橘色、壓腳跟時變藍色
- [ ] 用衝浪滑板練習 B4：每次上刃有提示音、過關會提早結束、結果圖表、語音播報結果
- [ ] 用一般滑板練習：較低的門檻仍能偵測到立刃
- [ ] 紀錄：趨勢圖、分享 CSV 會開啟分享面板
- [ ] VoiceOver 會讀出儀表數值與分數；超大字級版面可用；深色模式正常
- [ ] 練習中螢幕保持開啟；靜音模式下語音仍可播放

### 3. Beta 測試（3–5 位滑手，計畫 §7 M5）
- [ ] 衝浪滑板與一般滑板、板底與口袋固定方式都要有人測
- [ ] 請每位測試者分享至少 3 趟的 CSV（自願，從「紀錄」分享）
- [ ] 問題：能不靠協助從 A0 完成到 B6 嗎？分數和實際感覺相符嗎？哪個建議看不懂？
- [ ] 完成條件：測試者能不靠協助從 A0 完成到 B6
