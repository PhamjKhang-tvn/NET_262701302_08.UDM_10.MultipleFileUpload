# TV1 – Tích hợp cải tiến TCP Server vào Solution .NET 10

## 1. Phạm vi và nguồn kế thừa

- Nền: bản `main` sau khi hợp nhất cấu trúc UDM10 (bản ZIP `main(3)`).
- Kế thừa: `backup-main-before-revert-tv4`, file `Code/NhanFileTuServer/ServerEngine.cs` và bộ test riêng tại `Code/TV1/Code/Tests/Program.cs`, liên quan đến commit `d1aaa5a` của TV4.
- TV4 là tác giả các cải tiến gốc. TV1 tiếp nhận, tích hợp vào đường dẫn mới, bổ sung kiểm soát vòng đời và chuyển các ca test phù hợp vào bộ test chung. Không quy toàn bộ công việc gốc của TV4 thành đóng góp mới của TV1.
- Giữ nguyên giao thức UDM10 v1, WinForms Client/Server, CLI Headless (`serve`, `send`, `STOP`), các API công khai và sáu project .NET 10. Không ghi đè bộ test tích hợp hoặc cấu hình project bằng bản cũ.

## 2. Nội dung thay đổi

| Cải tiến | Triển khai | Mục đích |
|---|---|---|
| Kiểm tra cấu hình null | `StartCore` ném `ArgumentNullException` | Báo lỗi đúng nguyên nhân trước khi cấp phát tài nguyên. |
| Dừng server dùng chung Task | `StopAsync`, `lifecycleGate`, `stopTask` | Nhiều yêu cầu dừng cùng chờ một tác vụ; tránh dừng/giải phóng nhiều lần. |
| Dọn tài nguyên khi khởi tạo hoặc dừng lỗi | `StopCoreAsync`, `ReleaseResources` | Chờ accept loop, worker; giải phóng log, khóa thư mục, semaphore và CTS theo thứ tự. |
| Theo dõi worker đến khi đóng socket | `RunSession`, `sessions`, `activeCount` | Phân biệt phiên chiếm slot và worker chưa kết thúc; trả slot trước EOF để queue không kết nối sớm khi slot còn bận. |
| Cô lập observer | `Emit`, `WriteLog` | Một subscriber lỗi không chặn subscriber khác; mỗi subscriber Changed nhận một đối tượng event riêng. |
| Trạng thái file rỗng | `Emit` ngay sau READY | Server có Uploading (0/0) trước Completed; không thay đổi giao thức SHA-256. |

`Start` và `StopAsync` được tuần tự hóa khi thay đổi vòng đời. Một instance đã chạy không được Start lại sau Stop; tạo instance mới như ServerForm hiện tại. `IsRunning` chuyển false khi yêu cầu dừng được tiếp nhận; chỉ khi `await StopAsync()` hoàn tất mới xác nhận dọn tài nguyên xong. Các callback Log/Changed chạy đồng bộ trên luồng phát event; callback cần nhanh, không chờ đồng bộ chính tác vụ Stop và không điều khiển vòng đời trong khi Start đang phát log. GUI tiếp tục chuyển cập nhật qua BeginInvoke.

## 3. Kiểm thử hồi quy

Giữ nguyên 28 ca gốc TC_09–TC_36. Thêm 6 ca hồi quy sử dụng socket TCP loopback thật:

| ID | Kịch bản | Kết quả mong đợi |
|---|---|---|
| REG_TV1_01 | Start(null), port đã bị chiếm, thử Start lại sau lỗi | Báo lỗi đúng; không giữ khóa thư mục; instance mới hoặc instance chưa Start thành công có thể mở server; instance đã Stop không được Start lại. |
| REG_TV1_02 | 8 lời gọi StopAsync trong khi có upload dở | Cùng Task, một log SERVER_STOP, không sót file part, không lưu file dở, server mới mở được cùng thư mục. |
| REG_TV1_03 | Observer Changed/Log đầu tiên ném lỗi; tải file 0 byte | Observer tiếp theo vẫn nhận event/log, Uploading rồi Completed, SHA-256 đúng. |
| REG_TV1_04 | Một Client ngắt kết nối giữa chừng, Client còn lại tiếp tục | File tốt nhận đủ và đúng hash; file lỗi không được lưu, dọn part. |
| REG_TV1_05 | File đích bị tạo từ bên ngoài sau READY | IO_ERROR khi đổi tên; không ghi đè; dọn part và server tiếp tục hoạt động. |
| REG_TV1_06 | END chứa ID sai | BAD_END, không tạo file đích, dọn part, upload tiếp theo thành công. |

Tổng kỳ vọng: 34 ca tự động, gồm 28 TC gốc và 6 REG_TV1. Không có kết quả PASS được điền trước. Chạy `02_RUN_TESTS.cmd` để tạo `Extra/TestResults/<timestamp>/results.json`, `results.csv`, `REG_TV1_*.txt` và log thật. Công cụ `Import-TestResults.ps1` chỉ nhập các ID TC_XX vào workbook gốc; 6 ca REG được lưu riêng bằng JSON/CSV/text để không phá bố cục và hàng đã ánh xạ của Excel. TC_01–TC_08 là kiểm thử thủ công; không nằm trong 34 ca tự động.

## 4. Kiểm tra tích hợp trên Windows

1. Đóng các instance Server/Client cũ. Giải nén bản project đã tích hợp vào thư mục riêng.
2. Chạy `04_BUILD_ONLY.cmd`: kỳ vọng cả sáu project build thành công, không lỗi.
3. Chạy `02_RUN_TESTS.cmd`: kỳ vọng `Passed=34 Failed=0`; đọc toàn bộ kết quả, không chỉ số tổng. Nếu lỗi, giữ log và sửa trước khi tạo PR.
4. Chạy `01_BUILD_AND_RUN.cmd`. Mở thêm 2 Client từ `Code/Client/bin/Debug/net10.0-windows/Udm10.Client.exe`. Cùng kết nối 127.0.0.1:5000 (hoặc port đã chọn), giới hạn phiên Server >=3. Dùng thư mục nhận thử riêng, tên file khác nhau.
5. Kiểm tra upload file thường, file rỗng, trùng tên, nhiều Client, dừng Server khi đang truyền file lớn, mở lại Server dùng cùng thư mục, và upload tiếp. Kiểm tra log, SHA-256 và thư mục `.udm10-incoming` sau khi dừng.
6. Sau khi tất cả kiểm tra đạt, tạo PR từ `feature/tv1-server-improvements` về `main`. Lưu log thật cho báo cáo; không dùng log TV4 cũ làm chứng cứ cho phiên bản mới.

## 5. Tệp cũ và giới hạn

`Code/NhanFileTuServer/ServerEngine.cs` trùng bản ServerEngine gốc trước khi cải tiến. `Code/NhanFileTuServer/FileSender.cs` sử dụng giao thức little-endian cũ và tham chiếu FileReceiver không thuộc Solution hiện tại. Cả hai không được các csproj/solution/script build tham chiếu; loại bỏ thư mục cũ để chỉ còn ServerCore chính thức. Lịch sử Git và bản backup vẫn bảo toàn.

Không đưa kết quả kiểm thử riêng trên bản backup vào kết quả nghiệm thu bản mới. Không thay đổi hiệu năng, GUI/LAN hay giao thức theo suy đoán. Kết quả thực nghiệm phải được ghi nhận từ lần chạy thực tế trên Windows .NET 10.
