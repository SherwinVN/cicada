# Bộ thông tin & Hướng dẫn đẩy **Sổ Họp AI** lên Google Play (CH Play)

---

## 1. Thông tin trang cửa hàng (Store Listing — Copy & Paste)

- **Tên ứng dụng (App name — tối đa 30 ký tự):**
  `Sổ Họp AI: Chép lời & Dịch` *(26 ký tự)*
- **Mô tả ngắn (Short description — tối đa 80 ký tự):**
  `Phụ đề song ngữ trực tiếp, phiên dịch đối mặt và tóm tắt cuộc họp bằng AI.` *(74 ký tự)*
- **Danh mục (Category):** Năng suất (`Productivity`)
- **Thẻ (Tags):** Ghi chú, Dịch thuật, Cuộc họp, Phụ đề, Trợ lý AI
- **Quảng cáo (Ads):** Không chứa quảng cáo (`No`)
- **Độ tuổi mục tiêu:** 13+ / 18+ (không nhắm tới trẻ em)
- **Thông tin liên hệ nhà phát triển (Store settings → Store listing contact details):**
  - **Tên nhà phát triển:** Lê Văn Trung (SherwinVN)
  - **Email hỗ trợ:** `levantrungeale28595@gmail.com`
  - **Số điện thoại:** `+84 353 814 306` (`0353814306`)
- **Tài sản đồ họa đã chuẩn bị sẵn:**
  - Icon 512×512 PNG: `android/play-store/icon-512x512.png`
  - Ảnh nổi bật 1024×500 PNG (Feature Graphic): `android/play-store/feature-graphic-1024x500.png`
  - Ảnh chụp màn hình (Phone screenshots — cần ít nhất 2 ảnh, khuyến nghị 4–6 ảnh): dùng ảnh chụp trực tiếp từ máy ảo hoặc điện thoại thật (tỉ lệ 9:16).

### Mô tả đầy đủ (Full description — tối đa 4.000 ký tự)

```text
Sổ Họp AI giúp bạn biến âm thanh từ video, lớp học trực tuyến và các cuộc họp trực tiếp thành phụ đề song ngữ theo thời gian thực cùng bản ghi chú cuộc họp rõ ràng, dễ tra cứu.

✨ TÍNH NĂNG NỔI BẬT

• Phụ đề song ngữ trực tiếp trên mọi video
Hiển thị thẻ phụ đề hoặc ghi chú nổi trên các ứng dụng xem video, livestream, khóa học online mà không cản thao tác gõ phím. Hỗ trợ ẩn tự động khỏi ảnh chụp và quay màn hình để đảm bảo riêng tư.

• Tóm tắt cuộc họp & việc cần làm tự động
Tự động phân đoạn nội dung, tổng hợp ý chính, chủ đề và danh sách việc cần làm (To-do) ngay trong lúc nghe. Lưu toàn bộ thành sổ cuộc họp song ngữ có thể tìm kiếm và xuất ra Markdown.

• Phiên dịch đối mặt (In-person)
Dùng micro điện thoại để nghe và dịch trực tiếp cuộc trò chuyện song ngữ. Giữ nút “Tôi nói” để nói bằng tiếng Việt và phát lại bằng ngôn ngữ của đối phương.

• Phân biệt người nói trực tiếp trên máy
Tự động gắn nhãn Người nói 1, 2… dựa trên giọng nói bằng mô hình xử lý ngay trên điện thoại, giúp bạn dễ dàng theo dõi ai đã nói gì trong cuộc họp.

• Nhập tệp ghi âm & video có sẵn
Hỗ trợ chuyển đổi tệp m4a, mp3, wav, mp4, mov thành bản chép lời song ngữ và ghi chú cuộc họp đầy đủ, kể cả khi bạn chuyển sang ứng dụng khác.

• Linh hoạt nhà cung cấp AI & bảo mật khóa riêng (BYOK)
Bạn toàn quyền sử dụng API key của riêng mình (Ling, OpenRouter, ZenMux hoặc dịch vụ tự host tương thích OpenAI). API key được mã hóa bằng Android Keystore ngay trên thiết bị, không đồng bộ lên máy chủ bên thứ ba.

🌐 HỖ TRỢ ĐA NGÔN NGỮ
Hỗ trợ Tiếng Việt, Tiếng Anh, Tiếng Trung, Tiếng Nhật, Tiếng Hàn, Tiếng Tây Ban Nha, Tiếng Pháp, Tiếng Đức, Tiếng Bồ Đào Nha.

🔒 QUYỀN RIÊNG TƯ
- Bản ghi âm cuộc họp và dữ liệu nhận diện giọng nói được lưu trực tiếp trên thiết bị của bạn.
- Không theo dõi quảng cáo, không bán dữ liệu người dùng.
- Lưu ý: Hệ thống Android mặc định chặn ghi âm trực tiếp từ ứng dụng gọi điện/họp online; hãy bật loa ngoài và dùng chế độ Đối mặt cho các cuộc họp trực tuyến.
```

---

## 2. Khai báo bắt buộc trên Google Play Console

### A. An toàn dữ liệu (Data Safety)
- **Ứng dụng có thu thập hoặc chia sẻ dữ liệu người dùng không?** → **Có (Yes)** (vì âm thanh được gửi tới API AI do người dùng cấu hình để chép lời/dịch).
- **Loại dữ liệu:** `Audio → Voice or sound recordings` (Âm thanh giọng nói).
  - Mục đích: `App functionality` (Chức năng ứng dụng — chép lời, dịch và tạo ghi chú).
  - Dữ liệu được mã hóa khi truyền qua mạng (HTTPS): **Có (Yes)**.
  - Có dùng cho quảng cáo/theo dõi không: **Không (No)**.
  - Lưu ý: Bản ghi âm gốc, ghi chú cuộc họp và API key chỉ lưu cục bộ trên thiết bị, không có tài khoản đăng nhập bắt buộc.

### B. Khai báo quyền Foreground Service & Sensitive Permissions
Khi upload `.aab`, Google Play sẽ hỏi lý do sử dụng các quyền sau — bạn điền đúng mục đích:
1. **`FOREGROUND_SERVICE_MEDIA_PROJECTION`**: Dùng khi người dùng chủ động bật chế độ *Âm thanh điện thoại* để nghe âm thanh từ video/lớp học và hiển thị phụ đề trực tiếp.
2. **`FOREGROUND_SERVICE_MICROPHONE`**: Dùng khi người dùng bật chế độ *Đối mặt* để chép lời, phiên dịch và ghi chú cuộc họp trực tiếp ngay cả khi khóa màn hình.
3. **`FOREGROUND_SERVICE_DATA_SYNC`**: Dùng khi người dùng nhập tệp ghi âm/video dung lượng lớn để tiếp tục chép lời ở nền và hiển thị tiến độ trên thanh thông báo.
4. **`SYSTEM_ALERT_WINDOW`**: Dùng để hiển thị cửa sổ nổi phụ đề/ghi chú trực tiếp trên video khi người dùng bật tính năng này.
- *Lưu ý:* Google Play thường yêu cầu 1 **video quay màn hình ngắn (30–60 giây)** minh họa người dùng chủ động bật tính năng và thấy thông báo Foreground Service hoạt động.

### C. Chính sách quyền riêng tư (Privacy Policy) & Video minh họa
- **URL Chính sách quyền riêng tư (đã xuất bản):** `https://sites.google.com/view/sohop-ai-privacy` *(nguồn: `android/play-store/PRIVACY_POLICY.md`)*
- **URL Video minh họa Foreground Service (YouTube Unlisted):** `https://youtube.com/shorts/uK-asu54YjM`

---

## 3. Quy trình build `.aab` & đẩy lên Google Play từng bước

### Bước 1: Tạo Keystore phát hành (chỉ làm 1 lần duy nhất)
```bash
android/scripts/keystore.sh
```
> **QUAN TRỌNG:** Sao lưu ngay file `~/.cicada-android/release.jks` và mật khẩu trong trình quản lý mật khẩu (1Password, Bitwarden...). Mất file này sẽ **không thể cập nhật ứng dụng** trên Google Play sau này.

### Bước 2: Build file `.aab` chuẩn Google Play (tắt tự cập nhật APK ngoài Store)
Đổi `APP_ID` nếu cần (mặc định đã đặt là `com.sherwinvn.sohopai`):
```bash
android/scripts/play-bundle.sh
```
Kết quả tạo ra: `android/build/SoHopAI-<version>-play.aab` (tự động bật `PLAY_STORE=1`, ẩn nút tải APK ngoài Store, giữ mục **Giấy phép mã nguồn mở** Apache 2.0 + CC BY 4.0).

### Bước 3: Thiết lập trên Google Play Console
1. Đăng ký tài khoản **Google Play Developer** (phí \$25 một lần) tại [play.google.com/console](https://play.google.com/console).
2. Nhấn **Create app** → nhập tên `Sổ Họp AI: Chép lời & Dịch`, ngôn ngữ mặc định **Tiếng Việt**, loại **App**, **Free** (hoặc Paid).
3. Hoàn thành checklist **Set up your app**:
   - Privacy Policy URL
   - App Access (cung cấp hướng dẫn test nhanh hoặc demo key nếu reviewer yêu cầu test tính năng AI)
   - Ads (`No`), Content Rating (điền bảng câu hỏi IARC), Target Audience, Data Safety, Foreground Service declarations.
4. Vào **Main store listing** → dán tiêu đề, mô tả ngắn, mô tả dài và upload `icon-512x512.png`, `feature-graphic-1024x500.png` cùng ảnh chụp màn hình.
5. Vào **Testing → Internal testing** (hoặc **Closed testing**) → **Create new release** → bật **Google Play App Signing** → upload file `SoHopAI-<version>-play.aab`.
   - *Lưu ý cho tài khoản cá nhân mới (tạo sau 11/2023):* Google Play yêu cầu chạy **Closed testing** tối thiểu **12 người thử nghiệm tham gia liên tục 14 ngày** trước khi mở nút phát hành lên **Production**.
6. Sau khi đạt yêu cầu kiểm thử, gửi duyệt lên **Production** (thường duyệt trong 1–7 ngày).
