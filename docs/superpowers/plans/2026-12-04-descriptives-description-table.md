# Implementation plan: Descriptives description-label duplicate tables

## File map

- `R/addon-classes.R`: đăng ký duy nhất addon class cho `descriptives`; gọi lifecycle hook `.init`/`.run` để tạo và đồng bộ bảng bản sao.
- `R/displaylabel-addon.R`: glue lifecycle cho parent `jmv::descriptives`; bảo đảm parent result/data được dùng.
- `R/displayLabel.R`: logic thu thập variable labels, tạo schema/table clone, copy rows, đổi nhãn và sync rerun.
- `jamovi/0000.yaml`: chỉ khai báo addon `descriptives`, giữ `options: []`/UI rỗng và loại metadata menu độc lập.
- `tests/testthat/test-displayLabel.R`: unit tests cho label mapping và table-copy helpers.
- `tests/testthat/test-analyses.R`: integration-style tests cho Descriptives clone và bất biến số liệu/native output.

## Tasks

### 1. Sửa test trước (RED)
- Thay các test API cũ `displayLabel(x, mode)` bằng test cho `displayLabel(results, data)`.
- Tạo fake/minimal Table-compatible fixtures hoặc mock helpers theo API đang dùng.
- Kiểm tra description có fallback tên biến; bảng clone đổi `vars` values hoặc variable column titles.
- Kiểm tra clone giữ nguyên numeric/statistical columns, native source table không bị mutate.
- Kiểm tra sync nhiều lần không tạo thêm clone.
- Chạy test command khả dụng và ghi nhận failure đúng vì helper chưa tồn tại.

### 2. Implement clone/sync tối thiểu (GREEN)
- Thu thập source tables trước khi insert để tránh recursive cloning.
- Xây `jmvcore::Table$new()` từ metadata columns của source table; sao chép row keys, values, title/notes/visibility cần thiết.
- Insert clone vào cùng parent Group với tên ổn định và title có hậu tố description.
- Đồng bộ bản sao trong `.run`; mapping chỉ áp dụng ở presentation labels.
- Giữ native table và row keys bất biến.

### 3. Giới hạn addon đúng phạm vi
- Xóa registration cho `ttestIS`, `ttestPS`, `ttestOneS`, `anova`, `ancova`, `anovaOneW`, `linReg`.
- Giữ `descriptives` với `addonFor: jmv::descriptives` và options/UI rỗng.
- Cập nhật YAML tương ứng; không tạo menu phân tích riêng ngoài addon metadata bắt buộc.

### 4. Refactor và edge cases
- Bỏ logic cũ có thể mutate native tables.
- Hỗ trợ Descriptives rows mode và columns mode; biến không có `jmv-desc`, description rỗng/NA dùng tên gốc.
- Không clone bảng không chứa biến; xử lý bảng/group/array không có data an toàn.
- Đảm bảo lifecycle init/run không lỗi khi parent chưa có bảng hoặc data NULL.

### 5. Verification
- Chạy toàn bộ testthat suite nếu R/jamovi runtime khả dụng.
- Chạy kiểm tra syntax/YAML/package build khả dụng; nếu thiếu `Rscript`, báo rõ lệnh bị chặn và dùng kiểm tra tĩnh thay thế.
- Kiểm tra diff, grep bảo đảm các addon ngoài Descriptives không còn đăng ký.
- Review lại acceptance criteria: native + duplicate, description labels, no controls, no new statistical analysis.
