Sillage

今天，想留下什麼香氣？

Sillage 是使用 SwiftUI 打造的 iOS 香水收藏、AI 香氣顧問與香氣日記 App。

App 操作展示影片

功能

香水櫃：收藏、願望清單、最愛、搜尋與香調篩選。

Atelier：使用 Gemini 提供每日選香、混噴分析、香水探索及自由詢問。

香氣日記：記錄使用日期、場合、心情、評分及心得。

Scent DNA：利用 Swift Charts 顯示香調分布與使用次數。

帳號：Firebase Authentication 電子郵件登入與註冊，支援訪客模式。

自訂圖片：PhotosPicker 選取照片，以及 Kingfisher 載入 HTTPS 圖片。

支援繁體中文、英文、日文及淺色／深色外觀。

技術

SwiftUI · SwiftData · Swift Charts · Firebase Authentication · Firebase AI Logic · Firebase App Check · TipKit · Kingfisher · Swift Package Manager

執行專案

Clone 此 Repository。

使用 Xcode 開啟 Sillage.xcodeproj，等待 Swift Package Manager 解析套件。

在 Firebase 建立自己的 iOS App，設定與 Xcode 相符的 Bundle Identifier，下載 GoogleService-Info.plist 並加入 App target。

啟用 Email/Password Authentication，設定 Firebase AI Logic 的 Gemini Developer API 後端。

按照自己專案的 App Check 設定完成驗證。模擬器使用 debug provider 時，需註冊自己的 debug token；勿公開或提交 token。

選擇支援的 iOS 模擬器或實體裝置並執行。

本專案沒有提交 GoogleService-Info.plist。請使用自己的 Firebase 設定。AI 模型需為所用 Firebase 專案支援的模型，可在 App 顧問頁的進階設定中調整。

資料與隱私

收藏與日記使用 SwiftData 儲存在本機，並依訪客或登入身分分開；目前沒有跨裝置同步。使用 AI 功能時，使用者輸入內容及對應香水資料可能傳送至 Gemini。AI 建議僅供參考。

專案背景

SwiftUI iOS App 課程期末專題。
