# DisplayLabel: Descriptives description-label table

## Intent
Giữ nguyên bảng Descriptives native của jamovi và tự động thêm một bảng tương tự dùng description (`jmv-desc`) của biến để hiển thị. Addon chỉ thay đổi presentation; không thay đổi dữ liệu, phép tính hoặc tên biến nội bộ.

## Goals
- Áp dụng duy nhất cho `jmv::descriptives`.
- Không thêm control/UI option.
- Không tạo menu phân tích thống kê mới; addon chạy cùng phân tích native qua `addonFor`.
- Giữ bảng native nguyên trạng.
- Tạo một bảng bản sao cho từng bảng Descriptives có nhãn biến, với description thay cho tên biến; nếu thiếu description thì dùng tên biến.
- Cập nhật bản sao khi native analysis chạy lại và không tạo duplicate.

## Non-goals
- Không hỗ trợ t-test, ANOVA, ANCOVA hoặc linear regression trong phiên bản này.
- Không tính toán lại thống kê.
- Không đổi tên biến trong dataset, row key, options hoặc bảng native.

## Approach
Dùng addon rỗng theo kiến trúc `moretests`: `addonFor: jmv::descriptives`, options rỗng, UI không control. Trong `.init`, duyệt cây kết quả parent, thu thập trước các bảng native Descriptives cần sao chép, tạo `jmvcore::Table` động với schema tương ứng, rồi `insert()` cạnh bảng gốc. Trong `.run`, đồng bộ giá trị từ bảng gốc sang bản sao và thay nhãn ở cột `vars` hoặc title của các cột biến.

Bản sao dùng tên nội bộ ổn định dựa trên tên bảng nguồn, có marker để tránh nhân bản khi hook được gọi nhiều lần. Bản sao chỉ sao chép dữ liệu hiện tại và metadata cần cho hiển thị; row keys và giá trị thống kê giữ nguyên.

## Remaining implementation
- Tách logic clone/sync bảng Descriptives khỏi logic label cũ.
- Đảm bảo `displayLabel()` có thể dùng độc lập cho một bảng bản sao mà không mutating native table.
- Cập nhật registration/YAML chỉ còn `descriptives`.
- Thay test API cũ bằng test cho clone, labels, fallback và rerun.
- Chạy test/lint/build checks phù hợp với môi trường có R/jamovi.
