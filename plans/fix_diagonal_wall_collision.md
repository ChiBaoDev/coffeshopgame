# Kế hoạch sửa lỗi Player đi chéo xuyên tường

## 1. Vấn đề
Player khi di chuyển chéo (ví dụ: lên + trái) có thể xuyên qua tường ở góc thay vì bị chặn.

## 2. Nguyên nhân gốc
- **Hitbox nhỏ**: Hitbox của player chỉ chiếm 15% chiều rộng và 12% chiều cao, đặt ở chân, dẫn đến khoảng hở khi đi chéo.
- **Logic block dựa trên `_lastMove` không chính xác**: Khi đi chéo, `_lastMove` có cả thành phần x và y nhưng chỉ một hướng bị block dựa trên so sánh độ lớn.
- **Tách trục di chuyển**: Di chuyển x trước, y sau cho phép player "lách" qua góc tường nếu một trục không bị block.
- **Phát hiện hướng va chạm dựa trên overlap**: Hiện tại dùng overlap width/height để quyết định block trục nào, nhưng với hitbox nhỏ và góc chéo có thể cho kết quả sai.

## 3. Giải pháp đề xuất
### 3.1. Cải thiện logic phát hiện hướng block dùng pháp tuyến tường
- Thay vì dùng `overlapW > overlapH` hoặc `_lastMove.x.abs() > _lastMove.y.abs()`, tính vector pháp tuyến của mặt tường từ các điểm va chạm.
- Sử dụng `intersectionPoints` để xác định mặt nào của tường bị va chạm nhiều nhất.
- Block hướng dựa trên pháp tuyến (normal) thay vì hướng di chuyển.

### 3.2. Điều chỉnh hitbox
- Mở rộng hitbox để bao phủ toàn bộ sprite hoặc ít nhất là phần thân (ví dụ: relative Vector2(0.6, 0.8)).
- Đảm bảo hitbox vẫn phù hợp với hình dạng player (không quá lớn gây va chạm sai).

### 3.3. Sửa logic di chuyển tách trục
- Trước khi di chuyển, kiểm tra cả hai trục đồng thời: nếu đi chéo vào góc tường, block cả hai hướng.
- Có thể sử dụng "slide" dọc tường khi một trục bị block, nhưng không cho phép xuyên qua.

### 3.4. Thêm continuous collision detection (CCD) (tuỳ chọn)
- Sử dụng `Raycast` hoặc `Sweep` để dự đoán va chạm trước khi di chuyển, đặc biệt khi tốc độ cao.

## 4. Các bước thực hiện
1. **Phân tích chi tiết `intersectionPoints`**: Xem các điểm va chạm thực tế trong `onCollisionStart`.
2. **Thử nghiệm với hitbox lớn hơn**: Sửa `lib/character/player.dart` dòng 42-45.
3. **Triển khai logic pháp tuyến**: Thay thế đoạn xử lý `overlapW > overlapH` bằng tính toán normal.
4. **Kiểm thử**: Chạy game và thử đi chéo vào các góc tường.
5. **Tinh chỉnh**: Điều chỉnh các tham số để đảm bảo cảm giác di chuyển mượt mà.

## 5. Tác động
- Player sẽ bị chặn chính xác hơn khi đi chéo vào tường.
- Có thể thay đổi cảm giác di chuyển (ví dụ: trượt dọc tường).
- Cần kiểm tra với các tình huống va chạm khác (ví dụ: với Customer).

## 6. Tài liệu tham khảo
- Flame collision detection: https://docs.flame-engine.org/latest/flame/collision_detection.html
- Vector math: tính pháp tuyến từ hình chữ nhật.

## 7. Lưu ý
- Luôn backup file trước khi sửa.
- Test trên nhiều loại tường (dọc, ngang, góc nhọn).
- Cân bằng giữa độ chính xác và hiệu suất.
