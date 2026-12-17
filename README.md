<p align="center">
  <img src="docs/icon.png" width="128" height="128" alt="Sổ Họp AI icon">
</p>

<h1 align="center">Sổ Họp AI</h1>

<p align="center">
  <strong>Phụ đề song ngữ trực tiếp · Phiên dịch đối mặt · Ghi chú cuộc họp AI</strong><br>
  Live bilingual subtitles, face-to-face interpreting, and structured AI meeting notes on Android, macOS, Windows, iOS, and Linux.
</p>

<p align="center">
  <a href="https://github.com/SherwinVN/cicada/releases"><img src="https://img.shields.io/badge/Releases-Android%20·%20macOS%20·%20Windows-2563EB?style=for-the-badge" alt="Download Releases" height="34"></a>
  &nbsp;
  <a href="https://youtube.com/shorts/uK-asu54YjM"><img src="https://img.shields.io/badge/Demo%20Video-YouTube-DC2626?style=for-the-badge&logo=youtube&logoColor=white" alt="Demo Video" height="34"></a>
  &nbsp;
  <a href="https://sites.google.com/view/sohop-ai-privacy"><img src="https://img.shields.io/badge/Privacy%20Policy-Google%20Sites-0F766E?style=for-the-badge" alt="Privacy Policy" height="34"></a>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Android-10%2B%20(API%2029--36)-1E293B" alt="Android 10+">
  <img src="https://img.shields.io/badge/macOS-14.4%2B-1E293B" alt="macOS 14.4+">
  <img src="https://img.shields.io/badge/Windows-10%202004%2B-1E293B" alt="Windows 10+">
  <img src="https://img.shields.io/badge/iOS-26%2B-1E293B" alt="iOS 26+">
  <img src="https://img.shields.io/badge/License-Apache--2.0-blue" alt="Apache-2.0">
</p>

> [!NOTE]
> **Nguồn gốc & Giấy phép (Attribution Notice):** **Sổ Họp AI** (`com.sherwinvn.sohopai`) là sản phẩm phái sinh độc lập được phát triển và Việt hóa dựa trên dự án mã nguồn mở **[Cicada (知了)](https://github.com/wquguru/cicada)** theo giấy phép **[Apache License 2.0](LICENSE)**. Dự án này không liên kết hay đại diện cho thương hiệu gốc Cicada / Indaloop.

---

## Tính năng nổi bật

- **Phụ đề song ngữ trực tiếp trên mọi video & cuộc họp:** Hiển thị cửa sổ nổi (floating overlay) không cản thao tác gõ phím và tự động ẩn khỏi ảnh chụp / chia sẻ màn hình (có thể bật hiển thị khi cần).
- **Ghi chú & tóm tắt cuộc họp tự động:** Tự động tổ chức ý chính, chủ đề, kết luận, danh sách việc cần làm (To-do), thuật ngữ và xuất ra file Markdown.
- **Phiên dịch đối mặt (In-person):** Dùng micro nghe người đối diện, giữ nút **Tôi nói** để nói bằng tiếng Việt và phát lại bằng giọng dịch sang ngôn ngữ của đối phương.
- **Phân biệt người nói cục bộ trên thiết bị:** Tự động gắn nhãn `Người nói 1, 2…` bằng mô hình WeSpeaker ResNet34-LM chạy offline ngay trên máy.
- **Nhập tệp ghi âm & video (`m4a`, `mp3`, `wav`, `mp4`, `mov`):** Chuyển đổi thành cuộc họp song ngữ kèm ghi chú ngay cả khi chạy nền.
- **Hỗ trợ đa dịch vụ AI (BYOK — khóa API mã hóa cục bộ trên thiết bị):**
  - **Google Gemini (chính thức):** Hỗ trợ **Gemini Live API (WebSocket)** (`gemini-4-live-translate`, `gemini-transcribe-live-1`), **Gemini Native TTS 24kHz** (`gemini-3.8-flash-lite-tts`, `gemini-3.8-flash-tts`), và REST (`gemini-3.1-flash-lite`, `gemini-2.5-flash`). Khóa lưu riêng tại `ai-key-gemini`.
  - **Ling, OpenRouter, ZenMux** và **dịch vụ tự host tương thích OpenAI** (hỗ trợ cả mạng LAN/localhost).

---

## Nền tảng hỗ trợ

| Nền tảng | Yêu cầu | Tiếng Việt | Trạng thái |
| --- | --- | --- | --- |
| **Android** | Android 10+ (API 29–36, hỗ trợ tốt Android 12+) | ✅ 100% | Sẵn sàng Google Play (`.aab`) & `.apk` — xem [android/](android/README.md) |
| **macOS** | macOS 14.4+ (Apple Silicon / Intel) | ✅ 100% | Đóng gói `.dmg` / `.zip` |
| **Windows** | Windows 10 2004+ (x64 / ARM64) | ✅ 100% | Đóng gói `.zip` — xem [windows/](windows/README.md) |
| **iOS / iPadOS** | iOS / iPadOS 26+ | ✅ 100% | Chạy thử trên Simulator / chuẩn bị TestFlight |
| **Linux** | Ubuntu 22.04 / 24.04 | ⚠️ Đang hoàn thiện | Xem [linux/](linux/README.md) |

---

## Build & Phát hành nhanh

### Android
```bash
android/scripts/test.sh                                  # Chạy unit tests JVM
android/scripts/build.sh                                 # Build bản dev (build/Cicada-dev.apk)
android/scripts/play-bundle.sh                           # Build .aab đã ký chuẩn Google Play (com.sherwinvn.sohopai)
```

### macOS & iOS
```bash
scripts/test.sh                                          # Unit tests macOS
scripts/package.sh                                       # Đóng gói macOS .dmg + .zip
ios/scripts/build.sh && ios/scripts/run.sh "iPhone 17 Pro"
```

### CI/CD thủ công (GitHub Actions)
- Sử dụng workflow **`.github/workflows/android-play-release.yml`** (`release-manual` — chạy tay qua `workflow_dispatch`) để build & phát hành đồng loạt **Android (Google Play + APK)**, **Windows** và **macOS** vào cùng một GitHub Release.
- Chi tiết hồ sơ Google Play xem tại [android/play-store/PLAY_STORE_LISTING.md](android/play-store/PLAY_STORE_LISTING.md).

---

## Chính sách quyền riêng tư & Liên hệ hỗ trợ

- **Chính sách quyền riêng tư:** [https://sites.google.com/view/sohop-ai-privacy](https://sites.google.com/view/sohop-ai-privacy) *(bản nguồn: [PRIVACY_POLICY.md](android/play-store/PRIVACY_POLICY.md))*
- **Video minh họa tính năng:** [https://youtube.com/shorts/uK-asu54YjM](https://youtube.com/shorts/uK-asu54YjM)
- **Nhà phát triển:** Lê Văn Trung (SherwinVN)
- **Email hỗ trợ:** `levantrungeale28595@gmail.com`
- **Số điện thoại:** `+84 353 814 306` (`0353814306`)

---

## Giấy phép & Ghi công (License & Notices)

### 1. Apache License 2.0
Dự án này được phát hành theo giấy phép **[Apache License, Version 2.0](LICENSE)**.

- **Tác phẩm gốc:** Dựa trên **[Cicada (知了)](https://github.com/wquguru/cicada)** — Copyright © `wquguru` và các tác giả đóng góp Cicada, cấp phép theo Apache License 2.0.
- **Tóm tắt các thay đổi chính trong bản phái sinh Sổ Họp AI (theo Mục 4(b) Apache 2.0):**
  - Việt hóa toàn diện giao diện, ngôn ngữ nghe/dịch và giọng đọc trên Android, macOS, iOS và Windows.
  - Thay đổi thương hiệu, biểu tượng vector/icon và định danh ứng dụng sang **Sổ Họp AI** (`com.sherwinvn.sohopai`) để tuân thủ Mục 6 (Trademarks) của Apache 2.0.
  - Tích hợp nhà cung cấp **Google Gemini** (REST OpenAI-compatible, Gemini Native TTS 24kHz PCM và Gemini Live API WebSocket không thư viện ngoài).
  - Bổ sung chế độ build `PLAY_STORE=1` tuân thủ chính sách Google Play, mục hiển thị Giấy phép mã nguồn mở trong ứng dụng và khắc phục tương thích Android 10–12 (`OnBackInvokedCallback`).

### 2. Thành phần bên thứ ba
- **Mô hình phân biệt người nói (Voiceprint Model):** Sử dụng **[WeSpeaker](https://github.com/wenet-e2e/wespeaker)** (`ResNet34-LM`) huấn luyện trên bộ dữ liệu **VoxCeleb**, cấp phép theo **Creative Commons Attribution 4.0 International (CC BY 4.0)**.
- **BlackHole 2ch (chỉ liên quan bản macOS):** Driver micro ảo thuộc giấy phép **GPL**; **không** được đóng gói trong bộ cài và chỉ được tải trực tiếp từ nguồn chính thức khi người dùng chủ động nhấn cài đặt.
