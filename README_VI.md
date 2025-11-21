# NASA APOD Gallery - Liam Universe

Ứng dụng Flutter hiển thị ảnh thiên văn hàng ngày từ NASA (Astronomy Picture of the Day).

## Tính năng

1. **Carousel hiển thị ảnh**: 
   - Hiển thị danh sách các ảnh đã lưu trong carousel
   - Ảnh mới nhất (ngày hôm nay) sẽ hiển thị đầu tiên
   - Vuốt trái/phải để xem các ảnh khác

2. **Tải ảnh từ NASA API**:
   - Tự động tải ảnh ngày hôm nay khi khởi động app
   - Nút tải thêm ảnh (10 ngày gần nhất)
   - Lưu ảnh vào bộ nhớ local

3. **Chi tiết ảnh**:
   - Nhấn vào ảnh để xem chi tiết
   - Hiển thị tiêu đề, ngày, và mô tả chi tiết

4. **Quản lý ảnh**:
   - Xóa tất cả ảnh đã lưu
   - Indicator hiển thị vị trí ảnh hiện tại

## Cấu trúc dự án

```
lib/
├── main.dart                      # UI chính với carousel
├── models/
│   └── apod_model.dart           # Model dữ liệu APOD
└── services/
    ├── api_service.dart          # Service gọi NASA API
    └── storage_service.dart      # Service lưu trữ ảnh
```

## API

Ứng dụng sử dụng NASA APOD API:
- **Endpoint**: `https://api.nasa.gov/planetary/apod`
- **API Key**: `RcpH0FlhwGnRaJX73dJQFqzipB6PJrOU4cgEOl1n`
- **Trường ảnh**: `hdurl` (High Definition URL)

## Các package sử dụng

- `http`: Gọi API
- `path_provider`: Quản lý thư mục lưu ảnh
- `shared_preferences`: Lưu metadata
- `carousel_slider`: Hiển thị carousel
- `intl`: Format ngày tháng

## Cách chạy

1. Cài đặt dependencies:
```bash
flutter pub get
```

2. Chạy ứng dụng:
```bash
flutter run
```

## Lưu ý

- Ảnh được lưu trong thư mục `ApplicationDocuments/apod_images`
- Metadata được lưu trong SharedPreferences
- Chỉ hỗ trợ ảnh (không hỗ trợ video)
- Ảnh được sắp xếp theo ngày (mới nhất trước)
