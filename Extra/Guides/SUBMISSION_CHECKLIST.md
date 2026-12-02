# Checklist trước khi nộp — UDM_10

**Học phần:** Lập trình Ứng dụng Mạng (Network Programming)  
**Nhóm:** 08 — 6 thành viên  
**Đề tài:** UDM_10 — Upload nhiều file qua TCP (Client–Server)  
**Nền tảng:** C# / .NET 10 / Windows Forms  
**Cập nhật:** 02/12/2026, theo bản `Main_Final1.zip` và README/báo cáo Word đã chỉnh sửa cùng ngày.

- [x] Đã có minh chứng hoặc tài liệu tương ứng.
- [ ] Còn cần thực hiện hoặc xác nhận trên bản nộp cuối cùng.

## 1. Phần phải làm trên máy thật

### 1.1. Chức năng và kiến trúc

- [x] Solution `UDM10.sln` có đủ 6 project .NET 10; Client và Server sử dụng Windows Forms.
- [x] Client và Server giao tiếp qua TCP/IPv4 thật, chạy ở các tiến trình riêng (TC_36).
- [x] Client chọn/kéo thả một hoặc nhiều file; hiển thị tên, kích thước, trạng thái, tiến trình và tốc độ riêng từng file.
- [x] Hàng đợi tuần tự: tối đa 1 file đang upload trên mỗi Client; Server mặc định tối đa 3 phiên đồng thời, có thể cấu hình 1–16 phiên.
- [x] Lỗi riêng từng file không làm dừng các file còn lại; lỗi hạ tầng được xử lý, giữ các file chưa thử ở hàng chờ.
- [x] Server từ chối tên trùng, không ghi đè; kiểm tra kích thước, số byte và SHA-256 trước khi công nhận file hoàn tất.
- [x] Có xử lý timeout, mất kết nối, giới hạn phiên, file tạm `.part`, giải phóng tài nguyên và nhật ký Server.
- [x] Phạm vi và giới hạn được công bố trong README và báo cáo: không có Pause/Resume theo offset, download, TLS hay xác thực người dùng; chỉ sử dụng trong LAN tin cậy.
- [x] Đã đối chiếu các chức năng bắt buộc của UDM_10 với General Requirements và Project Details trong tài liệu đề bài.

### 1.2. Kiểm thử và minh chứng

- [x] TC_09–TC_36: 28/28 ca kiểm thử tự động PASSED.
- [x] REG_TV1_01–REG_TV1_06: 6/6 ca kiểm thử hồi quy PASSED.
- [x] TC_01–TC_08: 8/8 ca kiểm thử thủ công GUI/LAN PASSED theo workbook.
- [x] TC_07: kiểm thử trên hai máy Windows vật lý qua Wi-Fi LAN ngày 02/12/2026; workbook ghi nhận 3/3 lần thành công, 4 file mỗi lần (12 lượt truyền file).
- [x] Có ảnh GUI Client/Server, kết nối TCP, thư mục đích và đối chiếu SHA-256 nguồn/đích của 4 file trong sheet TC_07; có thông tin cấu hình hai máy.
- [x] Có kết quả kiểm thử đầu vào sai, mất kết nối, timeout, file trùng, quá tải và cô lập lỗi giữa các Client.
- [x] TC_33: giữ 3 phiên, 12/12 yêu cầu vượt giới hạn nhận BUSY; Server vẫn hoạt động sau khi giải phóng phiên.
- [x] TC_31 và TC_32: đo hiệu năng ở hai mức tải (1 Client và 3 Client), có số liệu và cấu hình môi trường.

| Nhóm kiểm thử | Tổng số ca | PASSED | FAILED | Chưa kiểm thử |
| --- | ---: | ---: | ---: | ---: |
| Tự động (TC_09–TC_36) | 28 | 28 | 0 | 0 |
| Hồi quy Server (REG_TV1_01–06) | 6 | 6 | 0 | 0 |
| Thủ công GUI/LAN (TC_01–TC_08) | 8 | 8 | 0 | 0 |
| **Tổng** | **42** | **42** | **0** | **0** |

**Tỷ lệ ca đạt: 100% theo kết quả đã lưu**, không phải cam kết phần mềm không còn lỗi.

| Mức tải loopback ngày 30/11/2026 | Số file | Tổng dữ liệu | Throughput | Số lỗi |
| --- | ---: | ---: | ---: | ---: |
| 1 Client (TC_31) | 6 | 6 MiB | 225,30 MiB/s | 0 |
| 3 Client (TC_32) | 18 | 18 MiB | 286,29 MiB/s | 0 |

Lưu ý: số liệu hiệu năng trên được đo qua `127.0.0.1` trên cùng máy, không phải tốc độ LAN. TC_07 là kiểm thử chức năng qua LAN, không phải phép đo throughput LAN. Các số liệu kiểm thử tự động lấy từ lần chạy `20261130-150328`; kết quả GUI/LAN lấy từ workbook ngày 01–02/12/2026.

**Hồ sơ minh chứng:**

- [Workbook UDM10_Test_Cases.xlsx](../TestCases/UDM10_Test_Cases.xlsx), gồm các sheet TC_01–TC_36 và Regression_TV1.
- [results.csv](../TestResults/20261130-150328/results.csv), [results.json](../TestResults/20261130-150328/results.json), [environment.txt](../TestResults/20261130-150328/environment.txt).
- [Log TC_33](../TestResults/20261130-150328/TC_33.txt) và [log tiến trình TC_36](../TestResults/20261130-150328/TC_36-process.log).
- [Minh chứng LAN TC_07](../TestResults/TC_07_LAN/), [cấu hình Server](../TestResults/TC_07_LAN/environmentSever.txt), [cấu hình Client](../TestResults/TC_07_LAN/environmentClient.txt). Ảnh minh chứng được nhúng trong workbook, không cần giữ toàn bộ dữ liệu upload dung lượng lớn.

### 1.3. Nghiệm thu lại bản Main cuối cùng

- [ ] Sau khi commit toàn bộ hồ sơ, tải/clone bản `main` mới nhất, giải nén vào thư mục sạch có quyền ghi.
- [ ] Chạy `04_BUILD_ONLY.cmd`; kiểm tra 6/6 project build thành công, không có lỗi; lưu `BuildLogs/build-status.json` và log cần thiết làm minh chứng.
- [ ] Đóng workbook Excel rồi chạy `02_RUN_TESTS.cmd`; kiểm tra 34/34 ca tự động và hồi quy, xác nhận import thành công và không làm mất kết quả TC_01–TC_08. Nếu có lỗi, điều tra, sửa và lưu kết quả chạy lại trung thực.
- [ ] Chạy `01_BUILD_AND_RUN.cmd`; bật Server, kiểm tra kết nối, upload thử nhiều file, kiểm tra file đích, log và thử mở thêm một Client. Dừng Server/Client đúng cách.
- [ ] Nếu chạy lại phép đo hiệu năng, lưu log lần mới; giữ báo cáo và README thống nhất với lần chạy được trích dẫn, không trộn số liệu từ các lần khác nhau.

## 2. Hồ sơ và người thực hiện

### 2.1. Các tài liệu đã hoàn thiện

- [x] Báo cáo tổng hợp có trường, giảng viên, đề tài, họ tên và MSSV đủ 6 thành viên.
- [x] Có bảng phân công chính thức [BangPhanCong_HoanTat.xlsx](../BangPhanCong_HoanTat.xlsx), ghi nhận 48/48 công việc ở trạng thái Hoàn tất; có tài liệu công việc TV1–TV6 trong [Extra/Team](../Team/).
- [x] README đã được chỉnh sửa theo Main_Final1: kiến trúc, giao thức, cấu hình, hướng dẫn build/run/test, 42/42 ca PASSED, TC_07 LAN, giới hạn và đường dẫn minh chứng.
- [x] Báo cáo Word đã được chỉnh sửa theo Main_Final1: cập nhật kết quả TC_07, ảnh LAN, số liệu kiểm thử, phân công, lý do chọn đề tài, khó khăn, kiến thức/kỹ năng học được và kết luận; bản chỉnh sửa đã render 15 trang.
- [x] Có link GitHub repository và link video demo/báo cáo trong README và Word.

**GitHub:** https://github.com/PhamjKhang-tvn/NET_262701302_08.UDM_10.MultipleFileUpload  
**Video:** https://youtu.be/owZa3xN4EXU

Theo phạm vi nhóm đã thông báo, không lập thêm bộ minh chứng commit riêng vì giảng viên đã giữ URL repository để kiểm tra tiến độ hằng tuần. Lịch sử commit thực tế phải được giữ nguyên, không mạo danh hoặc tạo commit lùi ngày. Nhóm không thuyết trình trên lớp; giữ thư mục `PPTX/`, không làm thêm slide nếu giảng viên đã miễn cả yêu cầu nộp PPTX (cần xác nhận nếu chỉ miễn thuyết trình).

### 2.2. Đồng bộ và xác nhận hồ sơ cuối

- [ ] Ghi đè bản README mới tại [README.md](../../README.md) và bản Word mới tại [DOCX/NET08_UDM10_BaoCao.docx](../../DOCX/NET08_UDM10_BaoCao.docx); commit lên `main` cùng checklist này.
- [ ] Mở Word trên máy Windows, kiểm tra lại mục lục, số trang (tối đa 15), ảnh, tên/MSSV, liên kết và mẫu trình bày của giảng viên nếu có.
- [ ] Thống nhất bảng phân công: sử dụng `BangPhanCong_HoanTat.xlsx` làm bản chính; có thể bỏ `BangPhanCong_2.xlsx` cũ và cập nhật các đường dẫn/cây thư mục còn nhắc đến file cũ nếu xóa. Giữ `BangPhanCong_1.xlsx` nếu cần danh sách thành viên.
- [ ] Cập nhật sheet `Doc_truoc` trong workbook: phân biệt giới hạn của bộ harness (không chạy GUI/LAN) với kết quả nghiệm thu thủ công đã có; sửa tham chiếu thư mục kết quả sang `20261130-150328` nếu dùng log đang lưu trong repository.
- [ ] Rà lại kết quả và ảnh minh chứng theo từng ca (nhất là TC_01, TC_03, TC_04 và TC_06 nếu chưa đối chiếu xong); giữ số liệu thực tế, không tự sửa kết quả cho khớp hình.
- [ ] Kiểm tra link GitHub và YouTube mở được với quyền của giảng viên; xác nhận video có đủ 6 thành viên trình bày phần việc của mình, hiển thị khuôn mặt, có âm thanh hoặc chú thích, demo chức năng và ít nhất một trường hợp lỗi/mất kết nối.
- [ ] Xác nhận yêu cầu nộp PPTX (nếu chỉ được miễn thuyết trình), mã môn, mã nhóm, hạn nộp và yêu cầu chi tiết trên Course; không tự giả định giảng viên miễn các yêu cầu khác.

## 3. Đóng gói và nộp bài

- [x] Bản Main_Final1 có `Code/`, `DOCX/`, `PPTX/`, `Extra/`, `Tools/`, `UDM10.sln`, `global.json`, bốn script `.cmd`, `README.md` và `.gitignore`; không chứa `bin/`, `obj/`, `.vs/` hay `Build/` tại thời điểm kiểm tra ZIP.
- [ ] Rà bản Main sau khi chạy build/test: loại bỏ thư mục build, cache, file tạm, secret, private key và dữ liệu upload không cần thiết. Chỉ giữ source, tài liệu và minh chứng cần nộp; nếu cần log build, giữ log có chọn lọc, không giữ executable/dependency cache. Có thể bỏ `test-cases-before-import.xlsx` khỏi gói nộp vì đây là bản sao lưu trước khi nhập Excel.
- [ ] Đảm bảo bản đóng gói có đủ file theo quy định của thầy, đúng bản README/Word/workbook đã cập nhật. Kiểm tra các file minh chứng và liên kết tương đối còn tồn tại.
- [ ] Tạo file nén **7z thực sự**, đúng tên `CourseCode-GroupCode-UDM_10.7z` (thay CourseCode và GroupCode bằng mã chính thức trên Course). Không đổi đuôi `.zip` thành `.7z`.
- [ ] Kiểm tra tính toàn vẹn file `.7z`, giải nén thử và xác nhận có đầy đủ source/tài liệu cần nộp.
- [ ] Upload lên Course trước hạn, kiểm tra đúng file và trạng thái nộp thành công.

Có thể dùng [Tools/Package-Submission.ps1](../../Tools/Package-Submission.ps1) khi đã cài 7-Zip. Từ thư mục gốc repository, chạy PowerShell (thay các mã mẫu bằng mã thật):

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\Tools\Package-Submission.ps1 -CourseCode "COURSE_CODE" -GroupCode "GROUP_CODE"
```

Script tạo archive ở thư mục cha của repository và kiểm tra bằng `7z t`. Script không thay thế việc rà soát hồ sơ, bí mật, log và các dữ liệu thừa trước khi đóng gói.

## 4. Trạng thái bàn giao

- Mã nguồn: đủ 6 project .NET 10.
- Kiểm thử: 42/42 PASSED theo workbook và log hiện có; TC_07 đã hoàn thành.
- Bảng phân công: 48/48 công việc ghi nhận Hoàn tất.
- README và báo cáo: đã chỉnh sửa để đồng bộ với Main_Final1; cần xác nhận đã commit đúng bản và mở lại báo cáo bằng Word.
- Nộp bài: còn bước nghiệm thu bản `main` cuối, xác nhận quyền truy cập link, dọn gói nguồn, đóng gói `.7z` và nộp trên Course.

Chỉ đánh dấu các mục còn mở khi công việc thực tế đã hoàn tất. Không sử dụng kết quả kiểm thử cũ để khẳng định một bản source mới đã build/test thành công khi chưa nghiệm thu lại.
