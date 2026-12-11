# SBCoach：在自己的 iPhone 上測試，以及上架 App Store

這份文件分兩部分：

1. [用 MacBook + VS Code 把 SBCoach 裝到自己的 iPhone 上測試](#一在自己的-iphone-上測試)
2. [把 SBCoach 上架到 App Store](#二上架-app-store)

> 名詞：iPhone 的 app 商店叫 **App Store**（Google Play 是 Android 的）。正式上架前的公開測試管道叫 **TestFlight**。

英文版、更完整的上架細節請看 [ios-onboarding.md](ios-onboarding.md)；實機測試要檢查哪些項目請看
[testflight-checklist.md](testflight-checklist.md)。Apple 的規定每年都會變，實際操作前請以 Apple 官方頁面為準。

---

## 一、在自己的 iPhone 上測試

### 1.1 先講清楚：VS Code 和 Xcode 的分工

- **VS Code**：寫程式、看檔案、在內建終端機下 `make` 指令。
- **Xcode**：一定要裝。簽署（code signing）、安裝 app 到 iPhone、建立開發憑證，都是 Xcode 的工具在做。
  不必在 Xcode 裡寫程式，但第一次設定建議用 Xcode 圖形介面完成（見 1.4）。

也就是說：**日常在 VS Code 開發，用終端機指令裝到手機；第一次設定與除錯時打開 Xcode。**

### 1.2 需要準備

| 項目 | 說明 |
|---|---|
| Mac | Apple 晶片或 Intel 都可以 |
| Xcode | 從 Mac App Store 安裝，裝完先打開一次，讓它安裝額外元件 |
| XcodeGen | `brew install xcodegen`（本專案的 `.xcodeproj` 由 `project.yml` 產生，不進版控） |
| Apple ID | **免費的就可以**裝到自己的手機；付費開發者帳號差別見下表 |
| iPhone | iOS 15 以上（iPhone 6s 以後的機型），加一條能傳資料的 USB 線 |

| | 免費 Apple ID | Apple Developer Program（US$99／年） |
|---|---|---|
| 裝到自己的 iPhone | 可以 | 可以 |
| 安裝後有效期限 | **7 天**，到期要重新安裝 | 1 年 |
| 同時安裝的 app 數量 | 最多 3 個 | 不限 |
| TestFlight、App Store | 不行 | 可以 |

只想自己測試，用免費 Apple ID 就夠了。

### 1.3 VS Code 設定（選用）

- 安裝 **Swift** 擴充套件（swiftlang 官方）：`Packages/SBCoachKit` 是標準的 Swift Package，
  可以在 VS Code 裡直接自動完成、跳轉定義、跑測試（`make test`）。
- App 層（`App/`）是 Xcode 專案，VS Code 的自動完成需要 `xcode-build-server` 之類的橋接工具。
  社群擴充套件 **SweetPad** 可以幫你設定，並提供在 VS Code 裡建置、選擇裝置、執行的按鈕。
  這是第三方工具，不用也沒關係：下面 1.5 的 `make device` 只需要終端機。

### 1.4 第一次設定（每台 Mac、每支手機做一次）

1. **登入 Apple ID**：Xcode → Settings → Accounts → 左下角 `+` → Apple ID。
   免費帳號會出現一個「(Personal Team)」。
2. **手機接上 Mac**：用 USB 線連接，解鎖手機，出現「要信任這部電腦嗎？」時按「信任」。
3. **開啟開發者模式**（iOS 16 以上才有，例如 iPhone 11 Pro）：
   設定 → 隱私權與安全性 → 開發者模式 → 開啟 → 重新開機 → 開機後再按一次「開啟」。
   如果找不到這個選項，先讓 Xcode 偵測到手機一次（下一步），選項就會出現。
   iOS 15（例如 iPhone 6s Plus）沒有開發者模式，可以跳過這一步。
4. **用 Xcode 跑第一次**：

   ```sh
   make open        # 產生 SBCoach.xcodeproj 並用 Xcode 打開
   ```

   - 上方的執行目標選你的 iPhone（不是模擬器）。
     第一次連線時 Xcode 會「準備裝置」（複製除錯符號），可能要幾分鐘，在 Window → Devices and Simulators 可以看進度。
   - 左側點 **SBCoach** 專案 → target **SBCoach** → **Signing & Capabilities** → Team 選你的帳號。
   - 按 ▶（Cmd+R）。

5. **信任開發者**：如果手機上開啟 app 時出現「未受信任的開發者」，到
   設定 → 一般 → VPN 與裝置管理 → 點你的 Apple ID → 信任。

6. **記下 Team ID**：Team 選好後，在同一個 target 的 **Build Settings** 搜尋 `Development Team`，
   那串 10 碼英數字就是 Team ID。付費帳號也可以在 [developer.apple.com/account](https://developer.apple.com/account) → Membership details 看到。
   （用下面 1.5 的 `make device` 就不需要這一步，它會自己讀。）

> **Bundle ID 被佔用？** 免費帳號註冊 `app.sbcoach.SBCoach` 時，如果出現 *Failed to register bundle identifier*，
> 代表這個 ID 已經被別人用了。改用你自己的 ID，例如 `app.sbcoach.SBCoach.yourname`：在 Xcode 裡直接改
> Bundle Identifier，或用下面 `make device`（它預設就會換成你自己的 ID，見 1.5）。**不要把個人用的 ID 提交到 git。**

> **注意**：`make open`／`make project` 每次都會從 `project.yml` 重新產生專案，在 Xcode 裡選的 Team 會被清掉。
> 每次重選一下即可；或用下面的 `make device`，它會自己帶入 Team。
> 團隊共用的付費帳號可以把 `DEVELOPMENT_TEAM` 寫進 `project.yml`（見 [ios-onboarding.md §3](ios-onboarding.md#3-signing)）。

### 1.5 一鍵安裝（iOS 17 以上）：`make device`

```sh
make device
```

或在 Finder 裡雙擊 `scripts/install-iphone.command`。兩者都執行 `scripts/install-iphone.sh`，它會自己：

1. 從 Xcode 登入的 Apple ID 讀出 **Team ID**（不用再到 Build Settings 找）；
2. 找到接著的 **iPhone**（有好幾支時會問你選哪支，不用再查 UDID）；
3. 還沒**配對**就配對，並等你在手機上按「信任」；
4. 檢查**開發者模式**，沒開就告訴你怎麼開，並等你開好；
5. 建置 Debug 版、用重新取得的描述檔**簽署**、**安裝**到手機並**開啟**；
6. 第一次安裝時，等你在手機上**信任開發者**（設定 → 一般 → VPN 與裝置管理 → 你的 Apple ID → 信任），再自動開啟 app。

標「等你」的步驟 Apple 只允許在手機上做，腳本會印出要點哪裡。第一次跑完後，Team、iPhone、Bundle ID 會存在
`~/.config/sbcoach/device.env`，之後再跑什麼都不用問（`--forget` 清除）。也可以用環境變數
`TEAM=`、`DEVICE=`、`BUNDLE_ID=` 覆寫。

**Bundle ID**：`app.sbcoach.SBCoach` 通常已經被別人註冊，免費帳號無法使用，所以腳本預設用
`app.sbcoach.SBCoach.<你的 Team ID>`。想用別的 ID，第一次執行時加 `BUNDLE_ID=...`，之後會記住。
之後再改 ID 會在手機上多裝一個 app（資料分開）。**不要把個人用的 ID 提交到 git。**

建置結果在 `build/device/`（已在 `.gitignore`）。完整說明（英文）：[install-on-iphone.md](install-on-iphone.md)。

**iOS 15／16 的手機**（例如 iPhone 6s Plus）：`devicectl` 只支援 iOS 17 以上，請用上面 1.4 的 Xcode ▶，
或在 Xcode → Window → Devices and Simulators → 選手機 → Installed Apps 下的 `+`，選
`build/device/Build/Products/Debug-iphoneos/SBCoach.app` 安裝。

**無線安裝**：用 USB 成功安裝過一次後，手機和 Mac 在同一個 Wi-Fi 下，`make device` 通常可以直接透過網路安裝。

### 1.6 免費帳號的 7 天期限

免費 Apple ID 簽的 app 只能用 **7 天**，之後打不開，但 app 裡的資料不會消失，重新安裝就會保留。

- **手動**：隨時再跑一次 `make device`（或雙擊 `.command`）。腳本每次都會取得新的描述檔，7 天重新計算，結束時會印出新的到期日。
- **自動**：

  ```sh
  scripts/install-iphone.sh --auto-refresh on     # 關閉：--auto-refresh off
  ```

  會在 Mac 上加一個每天 10:00（以及登入時）執行的排程
  （`~/Library/LaunchAgents/app.sbcoach.refresh-iphone.plist`）。剩 2 天以內、而且手機連得到
  （USB，或第一次 USB 安裝後在同一個 Wi-Fi）時就自動重新安裝；否則什麼都不做，隔天再試。
  紀錄在 `~/Library/Logs/sbcoach-refresh-iphone.log`。排程跑的是你開啟它時所在的那份程式碼，
  所以請在主要的 checkout 開啟，不要在之後會刪掉的 worktree 裡開。

### 1.7 測什麼

模擬器沒有真的動作感測器，**校正、立刃偵測、練習評分只有實機才測得出來**。照
[testflight-checklist.md](testflight-checklist.md) 的「2. 實機冒煙測試」逐項檢查。

想調整偵測門檻時：在 app 裡錄一趟（設定 → 感測器檢查 → 錄製，或任何一次練習），從「紀錄」把 CSV 用 AirDrop 傳到 Mac，然後：

```sh
cd Packages/SBCoachKit
swift run sbcoach-analyze ~/Downloads/<檔名>.csv --lesson B4 --board surfskate --mount board
```

要看 app 的 log：用 Xcode ▶ 執行時看下方主控台，或打開 Mac 的「主控台」app，左側選你的 iPhone。

### 1.8 常見問題

| 訊息／狀況 | 解法 |
|---|---|
| `Signing for "SBCoach" requires a development team` | 沒選 Team：在 Signing & Capabilities 選；`make device` 會自己帶入 |
| `Xcode isn't signed in to an Apple ID` | Xcode → Settings → Accounts 加入 Apple ID，再跑一次 |
| `Pairing didn't go through` | 手機鎖著或沒按「信任」：解鎖後再跑一次 |
| `Failed to register bundle identifier` | Bundle ID 被佔用：`BUNDLE_ID=app.sbcoach.SBCoach.yourname make device` |
| `maximum number of apps` | 免費帳號每支手機最多 3 個自己的 app、每週最多註冊 10 個 App ID：刪掉一個用 Xcode 裝的 app，或過幾天再試 |
| `Developer Mode disabled` | 手機開啟開發者模式（1.4 第 3 步） |
| 手機上顯示「未受信任的開發者」 | 設定 → 一般 → VPN 與裝置管理 → 信任 |
| 7 天後 app 打不開 | 免費帳號的限制：再跑一次 `make device`（資料會保留），或開啟自動更新（1.6） |
| `devicectl` 找不到裝置或不支援 | 手機是 iOS 16 以下，改用 Xcode ▶（1.4） |
| Xcode 一直顯示 *Preparing device* | 保持手機解鎖、連著線，第一次要等幾分鐘 |

---

## 二、上架 App Store

### 2.0 有沒有免費的方式？

**上架 App Store 沒有免費的方式**：一定要加入 Apple Developer Program（US$99／年，各地區以當地價格計）。
TestFlight 也一樣。除此之外，整個流程用到的東西都可以免費：

| 項目 | 費用 |
|---|---|
| Apple Developer Program | **US$99／年**（唯一必要的支出） |
| 免年費的例外 | 以**非營利組織、受認可的教育機構、政府機關**名義（組織帳號，不是個人）申請 [membership fee waiver](https://developer.apple.com/support/membership-fee-waiver/)，限部分國家／地區，請先確認資格 |
| Xcode、TestFlight、App Store Connect | 免費（加入開發者計畫後） |
| 上架費、抽成 | 免費 app 不收；Apple 只對付費 app 和 App 內購買抽成 |
| 隱私權政策、支援網頁 | 免費：本 repo 的 `site/` 用 GitHub Pages 發佈（2.5） |
| 截圖、上架文字 | 免費：`make screenshots`、`fastlane/metadata/`（2.5） |
| 上傳 | 免費：`make upload` 或 Xcode Organizer（2.6） |

**完全不付費的替代方案**（都不是 App Store）：

- **免費 Apple ID 裝到自己的手機**（第一部分）：每 7 天要重裝，最多 3 個 app，無法給別人用。
- **AltStore／SideStore** 之類的工具可以用免費 Apple ID 自動每 7 天重新簽署，但限制一樣，只適合自己用。
- 歐盟的第三方 app 商店（依 DMA）也要求開發者計畫會員，並不免費。

結論：只想自己用 → 免費 Apple ID；要給別人用 → 付 US$99（或用組織申請免年費）。

整體流程：

```
加入開發者計畫 → 設定簽署 → 在 App Store Connect 建立 App → 填上架資料
→ 封存（Archive）並上傳 → TestFlight 測試 → 送審 → 發佈
```

### 2.1 目前專案的狀態

| 項目 | 狀態 |
|---|---|
| Bundle ID | `app.sbcoach.SBCoach`（`project.yml`） |
| 最低版本、裝置 | iOS 15、只支援 iPhone、直式 |
| 版本號／建置號 | `MARKETING_VERSION` 0.1.0、`CURRENT_PROJECT_VERSION` 1 |
| 動作感測器權限說明、隱私清單（`PrivacyInfo.xcprivacy`）、1024×1024 圖示、中英文翻譯 | 已完成，CI 每次都會檢查（`AppTests/AppBundleTests.swift`） |
| 出口合規（加密） | 已宣告 `ITSAppUsesNonExemptEncryption: false`（只用 Apple 內建 HTTPS），上傳時不會再問 |
| 第三方 SDK | 沒有；只有 YouTube 內嵌播放會連網 |
| 隱私權政策、支援網頁 | 已完成：`site/`，由 GitHub Pages 發佈；App 的「關於與隱私」也有連結（審查準則 5.1.1） |
| 上架文字（名稱、副標題、描述、關鍵字、宣傳文字、審查備註），中英文 | 已完成：`fastlane/metadata/`，CI 檢查長度上限（`make check-metadata`） |
| 截圖（6.9 吋，中英文各 6 張） | `make screenshots` 產生到 `build/screenshots/` |
| 封存、上傳、版本號 | `make archive`、`make upload`、`make bump` |
| 簽署團隊 | **尚未設定**：要帳號持有人的 Team ID（2.3） |

**還要帳號持有人自己做的事**（repo 做不到）：

1. 加入 Apple Developer Program（2.2）。
2. GitHub repo → Settings → Pages → Source 選 **GitHub Actions**（一次即可），讓 `site/` 發佈到
   `https://yennanliu.github.io/SBCoach/`。合併後在 Actions 頁確認 *Pages* 工作成功、網址打得開。
3. 在 App Store Connect 建立 App（2.4），把 `fastlane/metadata/` 的內容貼上、上傳截圖（2.5）。
4. `make upload TEAM=…`（2.6）→ TestFlight（2.7）→ 送審（2.8）。

### 2.2 加入 Apple Developer Program

[developer.apple.com/programs](https://developer.apple.com/programs/)，US$99／年。

- **個人**：最快，App Store 上的「賣方」會顯示你本人的法定姓名。
- **組織**：賣方顯示組織名稱。需要 [D-U-N-S 編號](https://developer.apple.com/support/D-U-N-S/)（鄧白氏編碼）
  和有權代表組織簽約的人，審核可能要一到兩週。非營利組織、教育機構可以申請
  [免年費](https://developer.apple.com/support/membership-fee-waiver/)。

加入後在 [App Store Connect](https://appstoreconnect.apple.com) → 使用者與存取權限 邀請其他成員：
負責上傳和送審的人給 *Admin* 或 *App Manager*，只寫程式的人給 *Developer*。

**協議、稅務與銀行**：SBCoach 是免費 app，只要接受開發者計畫的協議即可。日後若要收費或做 App 內購買，
才需要在「商業」頁面簽署付費 App 協議、填稅務和銀行資料。

### 2.3 設定簽署

1. 在 [Certificates, Identifiers & Profiles](https://developer.apple.com/account/resources/identifiers/list)
   註冊 App ID `app.sbcoach.SBCoach`，不需要勾任何功能（沒有推播、iCloud、HealthKit；練習提醒是本機通知）。
   如果 ID 已被別人使用，就改 `project.yml` 的 `bundleIdPrefix` 和 `PRODUCT_BUNDLE_IDENTIFIER`，
   以及 `AppBundleTests` 裡的預期值。
2. 把 Team ID 寫進 `project.yml`，之後每次 `make project` 都會保留：

   ```yaml
   settings:
     base:
       DEVELOPMENT_TEAM: ABCDE12345
       CODE_SIGN_STYLE: Automatic
   ```

### 2.4 在 App Store Connect 建立 App

**App → + → 新增 App**：平台 iOS、名稱（全商店唯一，「SBCoach」可能已被用走，先想好備案）、
主要語言、Bundle ID、SKU（內部代號，例如 `sbcoach-ios`）。

### 2.5 填寫上架資料

- **App 隱私權**：SBCoach 不收集任何資料（感測器資料、練習紀錄、CSV 都留在手機上，只有使用者主動分享時才會離開），
  選 **「不收集資料」**。YouTube 是使用者自己按播放的內嵌播放器，在隱私權政策裡說明即可。
- **上架文字都在 `fastlane/metadata/`**：`en-US/`、`zh-Hant/` 各有 `name.txt`（名稱）、`subtitle.txt`（副標題）、
  `description.txt`（描述）、`keywords.txt`（關鍵字）、`promotional_text.txt`（宣傳文字）、`release_notes.txt`（新功能），
  `review_information/notes.txt` 是審查備註。可以直接複製貼上；或安裝免費的 [fastlane](https://fastlane.tools) 一次上傳：
  `fastlane deliver --app_identifier app.sbcoach.SBCoach --skip_binary_upload --skip_screenshots`。
  App 名稱若被佔用，改 `name.txt`。修改後跑 `make check-metadata` 檢查長度。
- **隱私權政策網址**（必填）、**支援網址**：`https://yennanliu.github.io/SBCoach/privacy.html`、
  `https://yennanliu.github.io/SBCoach/support.html`（原始檔在 `site/`，內容和 `PrivacyInfo.xcprivacy` 一致）。
- **類別**：運動（次要：健康與健身）。
- **年齡分級問卷**：沒有不當內容；「不受限制的網頁存取」要誠實回答（YouTube 播放器可以連到 YouTube）。
- **描述、關鍵字、宣傳文字**：英文和繁體中文都要填，可以從 `lessons.json` 的課程摘要改寫。
- **截圖**：Apple 要求最大尺寸 iPhone（目前是 6.9 吋，1320×2868）的截圖，較小尺寸會自動縮放。

  ```sh
  make screenshots            # 約 3 分鐘；SHOTS_SIM="..." 可換模擬器
  ```

  會在模擬器上跑 `UITests/StoreScreenshotTests.swift`（課程、示範、評分、圖表、首頁、紀錄），狀態列固定為 9:41、滿電，
  輸出到 `build/screenshots/en/` 和 `build/screenshots/zh-Hant/`，各自上傳到對應語言。

- **審查資訊**：聯絡人（姓名、email、電話），以及給審查人員的備註。審查人員是在桌上測試，不會去滑板，
  備註（`fastlane/metadata/review_information/notes.txt`，英文）告訴他們怎麼不用滑板就看到主要功能。

### 2.6 封存並上傳

1. **確認 Xcode 版本**：Apple 每年春天會提高上傳所需的最低 SDK 版本
   （[upcoming requirements](https://developer.apple.com/news/upcoming-requirements/)）。用本機最新的 Xcode 封存。
2. **每次上傳前增加建置號**：`project.yml` 的 `CURRENT_PROJECT_VERSION` 每次上傳都要比上次大；
   每個新的商店版本改 `MARKETING_VERSION`（例如 0.1.0 → 0.2.0）。

   ```sh
   make bump                   # 建置號 +1
   make bump VERSION=0.2.0     # 新的商店版本，建置號也 +1
   ```

3. **用命令列上傳**：Xcode → Settings → Accounts 登入付費帳號後，

   ```sh
   make upload TEAM=ABCDE12345     # 封存（build/SBCoach.xcarchive）並上傳到 App Store Connect
   ```

   只想封存不上傳：`make archive TEAM=…`。上傳設定在 `ExportOptions.plist`。
4. **或用 Xcode 上傳**：
   - `make open`，執行目標選 **Any iOS Device (arm64)**。
   - Product → **Archive**，完成後會打開 Organizer。
   - **Distribute App → App Store Connect → Upload**，選項維持預設。
5. **出口合規（加密）**：SBCoach 只用 Apple 內建的 HTTPS，屬於豁免範圍，`project.yml` 已設定
   `ITSAppUsesNonExemptEncryption: false`，上傳後不會再問。日後若加入自己的加密功能，要改掉並重新評估。

上傳後約 5–30 分鐘處理完成。處理失敗時 Apple 會寄信說明原因。命令列上傳、CI 自動上傳的做法見
[ios-onboarding.md §5、§8](ios-onboarding.md#5-upload-a-build)。

### 2.7 TestFlight 測試

- **內部測試**：最多 100 位 App Store Connect 團隊成員，不需審查，處理完就能裝。
- **外部測試**：最多 10,000 人，用 email 或公開連結邀請。每個版本的第一個建置要經過簡短的 Beta 審查，需要填 Beta 說明和回饋 email。

測試者在 iPhone 上安裝 **TestFlight** app，打開邀請連結即可安裝。照
[testflight-checklist.md](testflight-checklist.md) 第 3 節找 3–5 位滑手測試。

### 2.8 送審與發佈

1. 在 App 的版本頁選擇處理完成的建置，填寫「此版本的新功能」。
2. **新增以供審查 → 提交**。大多一到兩天內完成。
3. 發佈方式：手動、通過後自動發佈，或 **分階段發佈**（7 天內逐步推給自動更新的使用者，出問題可以暫停）。
4. **歐盟**：要在歐盟上架，需在 App Store Connect 依《數位服務法》（DSA）聲明是否為「交易者」（trader）。
   不打算在歐盟上架的話，可以在「定價與供應狀況」取消歐盟地區。

### 2.9 常見退件原因與對策

| 審查準則 | SBCoach 的風險 | 已做的對策 |
|---|---|---|
| 1.4.1 人身傷害 | 教人玩滑板 | 初始設定必須同意安全須知；課程從草地或地毯開始 |
| 2.1 App 完整性 | 審查人員不會去滑 | 審查備註指向感測器檢查和不需器材的課程（2.5） |
| 4.2 最低功能要求 | 被認為「只是影片」 | 裝置上評分、校正、紀錄、離線課程 |
| 5.1.1 資料收集 | 動作感測資料 | 資料不離開手機；權限說明和隱私清單都已完成 |
| 2.3 中繼資料正確 | 截圖要是真實畫面 | 用 UI 測試產生的截圖 |

### 2.10 之後每次更新

- [ ] `make bump VERSION=x.y.z`（新版號、建置號加一）
- [ ] `fastlane/metadata/*/release_notes.txt` 寫這一版的新功能（中英文）；畫面有變就 `make screenshots`
- [ ] `make ci` 和 `make ui-test` 通過；實機跑一次 [testflight-checklist.md](testflight-checklist.md) 第 2 節
- [ ] `make upload TEAM=…` → TestFlight 內部測試
- [ ] 在 App Store Connect 建立新版本、選建置、寫「此版本的新功能」（中英文）→ 送審
