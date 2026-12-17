# Chính sách quyền riêng tư — Sổ Họp AI

*Cập nhật lần cuối: 2026*

**Sổ Họp AI** tôn trọng quyền riêng tư của bạn. Chính sách này giải thích cách ứng dụng xử lý âm thanh, dữ liệu cuộc họp và khóa API khi bạn sử dụng ứng dụng trên Android.

## 1. Dữ liệu được xử lý
- **Âm thanh (Audio):** Khi bạn chủ động nhấn *Bắt đầu nghe*, sử dụng chế độ *Đối mặt*, hoặc nhập tệp ghi âm/video, ứng dụng thu nhận luồng âm thanh để chép lời, dịch thuật và tạo ghi chú cuộc họp.
- **API Key của người dùng:** Nếu bạn nhập API key của nhà cung cấp AI (như Ling, OpenRouter, ZenMux hoặc máy chủ tự host), khóa này được mã hóa bằng Android Keystore và lưu trữ cục bộ trên thiết bị của bạn.
- **Dữ liệu cuộc họp & nhận diện người nói:** Bản ghi âm (nếu bạn bật lưu âm thanh), văn bản chép lời, bản dịch, ghi chú cuộc họp và đặc trưng giọng nói (voiceprint) được xử lý và lưu trữ cục bộ ngay trên thiết bị của bạn.

## 2. Cách dữ liệu được truyền đi
- Các đoạn âm thanh và văn bản cần chép lời/dịch/tóm tắt chỉ được gửi trực tiếp qua kết nối mã hóa (HTTPS) tới **nhà cung cấp dịch vụ AI mà chính bạn lựa chọn và cấu hình** trong ứng dụng.
- Ứng dụng **không** thu thập thông tin định danh cá nhân, **không** chạy quảng cáo và **không** bán hay chia sẻ dữ liệu của bạn cho bên thứ ba phục vụ mục đích tiếp thị.

## 3. Quyền truy cập trên thiết bị
- **Micro (`RECORD_AUDIO`):** Dùng để thu âm cuộc họp trực tiếp hoặc phục vụ thu âm thanh hệ thống theo yêu cầu của Android.
- **Thông báo & Dịch vụ nền (`POST_NOTIFICATIONS`, `FOREGROUND_SERVICE_*`):** Hiển thị trạng thái đang nghe/đang chép lời để bạn dễ dàng theo dõi và dừng bất cứ lúc nào.
- **Hiển thị trên ứng dụng khác (`SYSTEM_ALERT_WINDOW`):** Chỉ dùng khi bạn bật cửa sổ nổi phụ đề/ghi chú trên video.

## 4. Lưu trữ và xóa dữ liệu
- Toàn bộ lịch sử cuộc họp, bản ghi âm và API key nằm trên thiết bị của bạn. Bạn có thể xóa từng cuộc họp, xóa API key trong phần *Cài đặt*, hoặc gỡ cài đặt ứng dụng để xóa toàn bộ dữ liệu cục bộ.

## 5. Giấy phép mã nguồn mở
- Ứng dụng được phát triển dựa trên mã nguồn mở Cicada (Apache License 2.0) và sử dụng mô hình phân biệt giọng nói WeSpeaker ResNet34-LM huấn luyện trên VoxCeleb (CC BY 4.0).

## 6. Liên hệ
Nếu bạn có câu hỏi hoặc yêu cầu liên quan đến quyền riêng tư và dữ liệu, vui lòng liên hệ nhà phát triển:
- **Nhà phát triển:** Lê Văn Trung (SherwinVN)
- **Email hỗ trợ:** levantrungeale28595@gmail.com
- **Số điện thoại:** +84 353 814 306 (0353814306)
