# DisplayLabel

**DisplayLabel** là module jamovi giúp hiển thị mô tả biến (`jmv-desc`) trong
các bảng kết quả mà không thay đổi tên biến, dữ liệu gốc hoặc phép tính thống
kê.

## Tính năng

Khi chạy một phân tích được hỗ trợ, module tự động tạo một bản sao của bảng
kết quả ngay bên dưới bảng gốc:

- Giữ nguyên bảng kết quả gốc.
- Thay tên biến bằng mô tả biến nếu có.
- Giữ nguyên tên biến nếu biến không có mô tả.
- Đồng bộ dữ liệu khi phân tích chạy lại.
- Không tạo bản sao trùng lặp.
- Hỗ trợ nhãn nhóm trong bảng Crosstab.

## Phân tích được hỗ trợ

- `jmv::descriptives`
- `vijPlots::mrfrequencies` — Multiple Response Frequencies
- `vijPlots::mrcrosstabs` — Multiple Response Crosstab

Module không thêm mục phân tích hoặc tùy chọn mới vào giao diện jamovi.

## Cài đặt

1. Cài đặt module `vijPlots` nếu muốn sử dụng các phân tích Multiple Response.
2. Mở jamovi.
3. Vào **Modules → jamovi library**.
4. Tìm và cài đặt **DisplayLabel**.

## Sử dụng

Gán mô tả cho biến trong dữ liệu bằng thuộc tính `jmv-desc`. Khi phân tích
được chạy, DisplayLabel sẽ tạo bảng bản sao với tiêu đề **Variable
descriptions**.

Ví dụ:

| Tên biến | Mô tả |
|---|---|
| `SAT` | Mức độ hài lòng |
| `SVC` | Chất lượng dịch vụ |

Trong bảng bản sao, `SAT` và `SVC` sẽ được hiển thị bằng các mô tả tương ứng;
bảng gốc vẫn hiển thị tên biến ban đầu.

## Phiên bản

Phiên bản hiện tại: **1.0.2**

## Tác giả

**Minh Toan** — [minhtoan209@gmail.com](mailto:minhtoan209@gmail.com)

## Giấy phép

GPL-3

## Release Notes for 1.0.2 ✅ Built and verified on jamovi.org modules site as `DisplayLabel_1.0.2.jmo`. The change log covers what's shipped; future notes will track 1.0.3 changes after build, then be included in release when available. <!-- /doc:release-notes-displaylabel-jamovi -->

- Add three native analysis addons (descriptives, mrfrequencies, mrcrosstabs).
- Keep the jamovi UI unchanged — no new menus or controls added for each addon.
- Use internal metadata only — no external dependencies on ggplot2. <!-- /doc:release-notes-displaylabel-jamovi -->

### What's in 1.0.3 (upcoming bug fix) → Not yet built; when available, add a line to this section and then build/install/test/push it here instead of writing a full changelog — keep minimal updates for the user notice on GitHub.
