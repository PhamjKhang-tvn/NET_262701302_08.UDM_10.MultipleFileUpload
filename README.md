# UDM_10 — Upload nhiều file (Multiple File Upload)

Ứng dụng desktop Client–Server cho phép người dùng chọn hoặc kéo thả nhiều file và tải lên Server qua TCP. Mỗi file có trạng thái, tiến trình, tốc độ trung bình và thông tin lỗi riêng. Server kiểm tra dữ liệu, xác minh SHA-256, lưu file an toàn và không ghi đè file đã tồn tại.

| Thông tin | Nội dung |
| --- | --- |
| Học phần | Lập trình Ứng dụng Mạng (Network Programming) |
| Nhóm | 08 |
| Mã đề tài | UDM_10 |
| Repository | `NET_262701302_08.UDM_10.MultipleFileUpload` |
| Ngôn ngữ / nền tảng | C# / .NET 10 / Windows Forms |
| Giao tiếp | TCP/IPv4, giao thức UDM10 v1 |

- **GitHub:** https://github.com/PhamjKhang-tvn/NET_262701302_08.UDM_10.MultipleFileUpload
- **Video demo và báo cáo:** https://youtu.be/owZa3xN4EXU

## 1. Thành viên và phân công

| Mã | Họ và tên | Nhiệm vụ chính |
| --- | --- | --- |
| TV1 | Phạm Thái Khang (Nhóm trưởng) | Điều phối, phân tích yêu cầu, thiết kế giao thức và cấu hình dùng chung, tích hợp, cải tiến Server và kiểm thử hồi quy. |
| TV2 | Châu Huỳnh Minh Ngọc | GUI Client, chọn/kéo thả file, danh sách upload và hiển thị tiến trình, trạng thái. |
| TV3 | Lê Đăng Khoa | Kết nối TCP phía Client, gửi file theo khối, nhận xác nhận, xử lý timeout và lỗi gửi. |
| TV4 | Huỳnh Tấn Nam | TCP Server, kiểm tra dữ liệu, nhận và lưu file tạm, xử lý tên trùng và cô lập lỗi phiên. |
| TV5 | Phạm Nguyễn Quốc Khánh | Hàng đợi upload tuần tự, trạng thái từng file, tiến trình, tốc độ và xử lý lỗi file. |
| TV6 | Khiếu Hữu Trung Kiên | GUI và log Server, đối chiếu file, tổng hợp kiểm thử và đo hiệu năng. |

Chi tiết: [Bảng phân công hoàn tất (48/48 công việc)](Extra/BangPhanCong_HoanTat.xlsx) và [tài liệu công việc TV1–TV6](Extra/Team/).

## 2. Chức năng và phạm vi

### Client

- Cấu hình địa chỉ IPv4 của Server, port và timeout; kiểm tra kết nối bằng PING/PONG.
- Kéo thả hoặc chọn một hay nhiều file; loại bỏ file khỏi danh sách trước khi tải.
- Upload theo hàng đợi tuần tự, tối đa **1 file đang tải trên mỗi Client**.
- Hiển thị tên file, kích thước, tiến trình (%), tốc độ trung bình, trạng thái và chi tiết lỗi riêng từng file.
- Dừng lượt tải; đưa file lỗi về hàng chờ để thử lại từ đầu.
- Lỗi riêng của một file không làm dừng các file khác. Nếu mất kết nối dịch vụ hoặc chưa rõ xác nhận cuối, các file chưa thử vẫn ở hàng chờ.

### Server

- Bật/dừng Server, cấu hình IP lắng nghe, port, thư mục nhận, timeout, số phiên và kích thước file tối đa.
- Xử lý nhiều phiên TCP đồng thời; mặc định **3 phiên**, trả `BUSY` khi hết chỗ.
- Kiểm tra message, tên file, kích thước, số byte và SHA-256 trước khi công nhận upload hoàn tất.
- Lưu dữ liệu chưa hoàn tất vào file tạm `.part`; chỉ chuyển thành file đích khi kiểm tra thành công.
- Từ chối file trùng tên (`DUPLICATE`), không ghi đè file cũ; giữ chỗ tên để hạn chế xung đột giữa các phiên.
- Hiển thị trạng thái phiên, Client, file, số byte đã nhận và log; xử lý ngắt kết nối, timeout và dọn tài nguyên.

## 3. Kiến trúc hệ thống

Client và Server là hai ứng dụng WinForms chạy ở các tiến trình riêng, trao đổi dữ liệu thật qua TCP. Lớp xử lý mạng được tách khỏi GUI để hỗ trợ kiểm thử tự động và tái sử dụng.

```text
Client 1 (WinForms) ─┐
Client 2 (WinForms) ─┼── TCP/IPv4 ── ServerEngine ── Thư mục nhận file
Client 3 (WinForms) ─┘                    │                 ├── File hoàn tất
                                         │                 ├── .udm10-incoming/
                                    Server GUI            └── .udm10-logs/
```

Mỗi Client chạy một hàng đợi tuần tự; các Client độc lập có thể truyền đồng thời trong giới hạn số phiên của Server. Mỗi lần upload file sử dụng một kết nối TCP riêng. Kiểm tra kết nối cũng sử dụng một kết nối riêng rồi đóng lại.

| Project | Target framework | Trách nhiệm |
| --- | --- | --- |
| `Udm10.Client` | `net10.0-windows` | Giao diện và điều khiển hàng đợi Client. |
| `Udm10.Server` | `net10.0-windows` | Giao diện quản lý Server, phiên và log. |
| `Udm10.Shared` | `net10.0` | Models, cấu hình, giao thức, dịch vụ gửi và hàng đợi. |
| `Udm10.ServerCore` | `net10.0` | TCP listener, xử lý phiên, nhận và xác minh file. |
| `Udm10.Headless` | `net10.0` | Tiện ích dòng lệnh hỗ trợ kiểm thử TCP riêng tiến trình. |
| `Udm10.Tests` | `net10.0` | Chương trình kiểm thử tự động, xuất kết quả thực tế. |

GUI sử dụng tác vụ bất đồng bộ; Client nhận cập nhật qua `Progress<T>`, Server chuyển sự kiện từ worker về UI thread bằng `BeginInvoke`.

## 4. Giao thức truyền file UDM10 v1

TCP là luồng byte, không bảo toàn ranh giới message. Mỗi control frame gồm tiền tố độ dài 4 byte theo big-endian và phần JSON mã hóa UTF-8 (1–16.384 byte). `Wire` đọc lặp đến khi nhận đủ số byte cần thiết. Payload file được truyền trực tiếp theo khối **64 KiB**, không chuyển sang Base64 và không cần nạp toàn bộ file vào RAM.

Ví dụ nội dung JSON của message `UPLOAD`:

```json
{"version":1,"type":"UPLOAD","name":"report.txt","size":12345}
```

| Bước | Hướng | Nội dung |
| --- | --- | --- |
| 1 | Server → Client | `WELCOME`: phiên bản giao thức và kích thước file tối đa; nếu quá tải, trả `ERROR/BUSY`. |
| 2 | Client → Server | `UPLOAD`: tên và kích thước file (byte). |
| 3 | Server → Client | `READY`: kiểm tra hợp lệ, giữ chỗ tên, mở file tạm và trả ID phiên. |
| 4 | Client → Server | Payload: gửi đúng số byte đã khai báo. |
| 5 | Client → Server | `END`: gửi ID và SHA-256 của dữ liệu đã gửi. |
| 6 | Server → Client | `COMPLETE`: đã kiểm tra đủ dữ liệu, hash đúng và lưu file; trả ID, tên, kích thước và hash. |
| 7 | Hai phía | Đóng kết nối, giải phóng stream/socket. |

Server trả `ERROR` kèm mã lỗi và mô tả khi có thể. Các lỗi được kiểm thử gồm tên không hợp lệ, trùng tên, quá kích thước, sai hash, timeout, ngắt kết nối và quá tải.

Trạng thái mỗi file: `Waiting` → `Uploading` → `Completed` hoặc `Error`. Tiến trình byte đạt 100% chưa đồng nghĩa với `Completed`; Client chỉ công nhận hoàn tất sau khi nhận xác nhận hợp lệ từ Server. Nếu Server có thể đã lưu file nhưng Client không nhận được xác nhận cuối, Client báo `UNKNOWN_RESULT`; cần kiểm tra file và log Server trước khi thử lại.

Xem chi tiết: [PROTOCOL.md](Extra/Guides/PROTOCOL.md).

## 5. Yêu cầu môi trường

- Windows hỗ trợ .NET 10 và Windows Forms (khuyến nghị Windows 10/11 x64 tương thích).
- .NET 10 SDK; `global.json` yêu cầu SDK `10.0.100`, cho phép roll forward đến feature band mới hơn trong cùng dòng phiên bản và không dùng bản prerelease.
- Visual Studio 2026 với workload **.NET desktop development** nếu mở solution bằng IDE. Có thể build bằng .NET CLI mà không cần mở Visual Studio.
- Windows PowerShell để chạy các script `.cmd`/`.ps1` đi kèm.
- Có quyền ghi vào thư mục nhận file; nếu demo LAN, hai máy cần kết nối được với nhau qua TCP.

Kiểm tra SDK trong PowerShell hoặc Command Prompt:

```powershell
dotnet --list-sdks
dotnet --version
```

Tải SDK chính thức: https://dotnet.microsoft.com/download/dotnet/10.0

## 6. Hướng dẫn build và chạy

### Cách 1 — Script đi kèm (khuyến nghị)

Giải nén toàn bộ source, mở thư mục gốc chứa `UDM10.sln`, sau đó chạy các file sau tùy nhu cầu:

| Script | Chức năng |
| --- | --- |
| [`04_BUILD_ONLY.cmd`](04_BUILD_ONLY.cmd) | Build toàn bộ 6 project và tạo log build. |
| [`03_CREATE_DEMO_FILES.cmd`](03_CREATE_DEMO_FILES.cmd) | Tạo 4 file mẫu giả lập và `sha256.csv` trong Documents (không băm chính file manifest), mở thư mục dữ liệu. |
| [`01_BUILD_AND_RUN.cmd`](01_BUILD_AND_RUN.cmd) | Build rồi mở hai cửa sổ Server và Client riêng biệt. |
| [`02_RUN_TESTS.cmd`](02_RUN_TESTS.cmd) | Build, chạy test tự động, xuất log/CSV/JSON và cập nhật workbook kiểm thử nếu import thành công. |

Build và test có thể cần restore các thành phần .NET. Nếu lỗi, đọc thông báo trên cửa sổ lệnh và log trong `BuildLogs/`. Đóng workbook Excel trước khi chạy script test để cho phép cập nhật kết quả.

### Cách 2 — Visual Studio 2026 hoặc .NET CLI

Mở `UDM10.sln`, chọn cấu hình `Debug`, thực hiện **Build → Rebuild Solution**. Có thể mở Server và Client từ executable tương ứng sau khi build.

Hoặc chạy ở thư mục gốc bằng PowerShell:

```powershell
dotnet build .\UDM10.sln --configuration Debug
```

Mở Server và một hoặc nhiều Client (chạy thêm lệnh Client để tạo cửa sổ độc lập):

```powershell
Start-Process .\Code\Server\bin\Debug\net10.0-windows\Udm10.Server.exe
Start-Process .\Code\Client\bin\Debug\net10.0-windows\Udm10.Client.exe
```

### Cấu hình mặc định

| Tham số | Giá trị mặc định | Phạm vi / ghi chú |
| --- | --- | --- |
| Server Listen IPv4 | `127.0.0.1` | Cùng máy; dùng IPv4 LAN hoặc `0.0.0.0` khi cần nhận kết nối từ máy khác. |
| Client Server IPv4 | `127.0.0.1` | IPv4 thực của máy Server khi dùng LAN; không nhập `0.0.0.0`. |
| TCP port | `5000` | 1–65.535 trên GUI; Client và Server phải khớp. |
| Timeout | 30 giây | 1–600 giây; áp dụng cho các thao tác mạng. |
| Phiên Server tối đa | 3 | Cấu hình từ 1–16 phiên. |
| Upload song song mỗi Client | 1 file | Hàng đợi tuần tự. |
| Giới hạn kích thước mỗi file | 1.024 MiB (1 GiB) | Cấu hình 0–10.240 MiB (10 GiB). |
| Thư mục nhận | `Documents/UDM10_Uploads` | Có thể thay đổi, chọn thư mục riêng cho demo. |

Ứng dụng lưu cấu hình theo vai trò tại `%LOCALAPPDATA%\UDM10\client.json` và `%LOCALAPPDATA%\UDM10\server.json`. Giá trị thực tế khi mở lại có thể khác mặc định nếu đã lưu trước đó.

### Chạy trên cùng máy

1. Trên Server, chọn `127.0.0.1`, port `5000`, thư mục nhận và nhấn **Bật Server**.
2. Trên Client, nhập `127.0.0.1`, port `5000`, nhấn **Kiểm tra kết nối**.
3. Kéo thả nhiều file mẫu hoặc nhấn **Thêm file**.
4. Nhấn **Tải các file chờ**, theo dõi tiến trình và trạng thái từng dòng.
5. Trên Server, nhấn **Mở thư mục nhận** để kiểm tra file và **Mở thư mục log** để xem log.
6. Sau demo, nhấn **Dừng Server** và đóng các Client.

### Chạy giữa hai máy trong LAN

1. Kết nối hai máy vào cùng mạng LAN tin cậy; chạy `ipconfig` trên máy Server để xác định IPv4 LAN.
2. Trên Server, đặt Listen IPv4 thành địa chỉ LAN đó hoặc `0.0.0.0`, rồi bật Server với port đã chọn.
3. Nếu Windows Firewall chặn, chỉ cho phép TCP port của Server trên mạng Private tin cậy; không tắt firewall hoặc mở port ra Internet.
4. Trên máy Client, nhập IPv4 LAN thật của máy Server và cùng port, kiểm tra kết nối rồi tải file.

Nếu không kết nối được, kiểm tra Server đã bật chưa, địa chỉ IPv4, port, firewall và khả năng giao tiếp giữa hai máy. Có thể dùng `Test-NetConnection <IPv4_Server> -Port 5000` trên máy Client. TC_07 đã được kiểm thử trên hai máy Windows vật lý qua Wi-Fi LAN ngày 02/12/2026; xem mục 7.

## 7. Kiểm thử và kết quả

Chạy `02_RUN_TESTS.cmd` để thực thi bộ kiểm thử tự động. Kết quả được lưu theo từng lần chạy trong `Extra/TestResults/<yyyyMMdd-HHmmss>/`, gồm `results.csv`, `results.json`, `environment.txt` và các file log/test chi tiết. Workbook [UDM10_Test_Cases.xlsx](Extra/TestCases/UDM10_Test_Cases.xlsx) tổng hợp cả ca tự động và ca thủ công.

**Kết quả tổng hợp đến ngày 02/12/2026:** Bộ tự động lấy theo log ngày 30/11/2026 (`20261130-150328`); bộ thủ công lấy theo workbook và minh chứng GUI/LAN ngày 01–02/12/2026.

| Nhóm ca kiểm thử | Số ca | Kết quả |
| --- | ---: | --- |
| `TC_09`–`TC_36`: kiểm thử tự động | 28 | 28 PASSED |
| `REG_TV1_01`–`REG_TV1_06`: kiểm thử hồi quy Server | 6 | 6 PASSED |
| `TC_01`–`TC_06`, `TC_08`: kiểm thử thủ công GUI | 7 | 7 PASSED |
| `TC_07`: hai máy thật qua LAN | 1 | 1 PASSED (3/3 lần) |
| **Tổng** | **42** | **42 PASSED, 0 FAILED, 0 NOT TEST YET (100%)** |

Các nhóm kiểm thử tự động bao gồm truyền file nhị phân/rỗng/Unicode, tên trùng, lỗi hàng đợi, input sai, mất kết nối, timeout, SHA-256, nhiều Client, giới hạn phiên, dừng Server và dọn file tạm. `TC_36` xác nhận truyền TCP giữa hai tiến trình hệ điều hành riêng biệt và SHA-256 nguồn/đích khớp.

### Kiểm thử thủ công GUI/LAN

| Mã | Nội dung | Kết quả workbook |
| --- | --- | --- |
| TC_01 | Kéo thả một file, trạng thái Waiting trước khi gửi | PASSED (3/3) |
| TC_02 | Kéo thả nhiều file, bỏ qua thư mục và đường dẫn trùng | PASSED (3/3) |
| TC_03 | Kiểm tra IPv4, port, timeout và kết nối | PASSED (3/3) |
| TC_04 | Upload tuần tự, trạng thái và tiến trình riêng | PASSED (3/3) |
| TC_05 | Giao diện phản hồi và hủy lượt tải | PASSED (3/3) |
| TC_06 | Bật/dừng Server, cấu hình, trạng thái và log | PASSED (3/3) |
| TC_07 | Truyền file giữa hai máy thật qua Wi-Fi LAN | PASSED (3/3) |
| TC_08 | Cô lập lỗi khi một trong hai Client ngắt kết nối | PASSED (3/3) |

**TC_07 — nghiệm thu LAN ngày 02/12/2026 (UTC+7).**

| Tham số | Máy A — Server | Máy B — Client |
| --- | --- | --- |
| IPv4 trong lần thử | `192.168.110.238` | `192.168.110.239` |
| Hệ điều hành | Windows 11 Home Single Language x64, 10.0.26300 | Windows 11 Home Single Language x64, 10.0.26200 |
| CPU | Intel Core i7-1165G7, 4 nhân / 8 luồng | Intel Core i5-13420H, 8 nhân / 12 luồng |
| RAM | 19,77 GiB | 15,73 GiB |
| .NET SDK | 10.0.401 | 10.0.401 |

Hai máy kết nối Wi-Fi LAN; Server nghe TCP port 5000, timeout 30 giây, tối đa 3 phiên; Firewall được giữ bật theo hồ sơ kiểm thử. Các địa chỉ IPv4 trên chỉ là cấu hình của lần thử, không phải IP cố định của sản phẩm.

Dữ liệu gồm `01_readme.txt` (54 B), `02_empty.bin` (0 B), `03_small.bin` (1 MiB), `04_large.bin` (32 MiB). Workbook ghi nhận 3/3 lần thành công, tổng 12 lượt truyền file; SHA-256 nguồn/đích trùng khớp. Sáu ảnh trong sheet `TC_07` minh họa kết nối TCP thành công (`TcpTestSucceeded : True`), Client hoàn tất 4/4 file, Server nhận từ IPv4 của máy Client và ghi `UPLOAD_COMMIT`, thư mục đích và SHA-256 của cả bốn file ở hai phía. Đây là kiểm thử chức năng LAN, không phải benchmark LAN.

Minh chứng: [workbook kiểm thử, sheet TC_07](Extra/TestCases/UDM10_Test_Cases.xlsx) · [cấu hình Server](Extra/TestResults/TC_07_LAN/environmentSever.txt) · [cấu hình Client](Extra/TestResults/TC_07_LAN/environmentClient.txt) · [thư mục minh chứng LAN](Extra/TestResults/TC_07_LAN/). Gói nguồn lưu 3 file mẫu nhận được; file 32 MiB được thể hiện trong ảnh và bảng SHA-256, không có bản nhị phân đính kèm. Kết quả ba lần là số liệu ghi trong workbook.

### Đo hiệu năng (TCP loopback)

| Mức tải | File gửi | Tổng dữ liệu | Throughput | Số lỗi |
| --- | ---: | ---: | ---: | ---: |
| 1 Client (`TC_31`) | 6 × 1 MiB | 6 MiB | 225,30 MiB/s | 0 |
| 3 Client (`TC_32`) | 18 × 1 MiB | 18 MiB | 286,29 MiB/s | 0 |

Stress test `TC_33`: giữ 3 phiên, 12/12 yêu cầu vượt giới hạn nhận `BUSY`; Server vẫn hoạt động sau khi giải phóng phiên.

Môi trường ghi trong log: Windows NT `10.0.26300.0`, x64, CLR `10.0.12`, CPU Intel 8 luồng logic, RAM 20 GiB. Phép đo trên `127.0.0.1`, cùng máy, dữ liệu tổng hợp; throughput là kết quả của lần chạy cụ thể, **không phải băng thông LAN thực tế**. Không suy rộng thành tốc độ mạng Internet hoặc kết quả nghiệm thu GUI.

Minh chứng: [results.csv](Extra/TestResults/20261130-150328/results.csv) · [results.json](Extra/TestResults/20261130-150328/results.json) · [environment.txt](Extra/TestResults/20261130-150328/environment.txt) · [log stress test](Extra/TestResults/20261130-150328/TC_33.txt).

Để đối chiếu file nguồn và đích sau khi demo, chạy PowerShell:

```powershell
Get-FileHash -Algorithm SHA256 -Path "C:\duong-dan\file-nguon.bin"
Get-FileHash -Algorithm SHA256 -Path "C:\duong-dan\file-dich.bin"
```

Thay đường dẫn bằng file thực tế và so sánh hai giá trị `Hash`.

## 8. Cấu trúc repository

```text
NET_262701302_08.UDM_10.MultipleFileUpload/
├── Code/
│   ├── Client/           # GUI Client
│   ├── Server/           # GUI Server
│   ├── ServerCore/       # TCP Server và xử lý phiên
│   ├── Shared/           # Giao thức, model, cấu hình, service, queue
│   ├── Headless/         # Tiện ích kiểm thử không GUI
│   ├── Tests/            # Bộ test tự động
│   ├── UiCommon/         # Thành phần giao diện dùng chung
│   ├── BuildInfo.cs
│   └── app.manifest
├── DOCX/                 # NET08_UDM10_BaoCao.docx và báo cáo thành viên
├── PPTX/                 # Vị trí slide thuyết trình
├── Extra/
│   ├── BangPhanCong_1.xlsx
│   ├── BangPhanCong_2.xlsx    # Bản phân công ban đầu
│   ├── BangPhanCong_HoanTat.xlsx # Bản cập nhật chính thức
│   ├── Guides/           # Giao thức, demo, migration, checklist
│   ├── Team/             # Công việc và tài liệu của TV1–TV6
│   ├── TestCases/        # Workbook kiểm thử
│   └── TestResults/      # Log tự động và minh chứng TC_07_LAN/
├── Tools/                # PowerShell hỗ trợ build, test, demo, đóng gói
├── UDM10.sln
├── global.json
├── 01_BUILD_AND_RUN.cmd
├── 02_RUN_TESTS.cmd
├── 03_CREATE_DEMO_FILES.cmd
├── 04_BUILD_ONLY.cmd
├── .editorconfig
├── .gitignore
└── README.md
```

## 9. Giới hạn và hướng phát triển

- Chỉ hỗ trợ upload file qua TCP/IPv4; không triển khai download, đồng bộ thư mục hay Pause/Resume theo offset. Khi thử lại, file được gửi từ đầu.
- Không có xác thực người dùng hoặc mã hóa TLS. SHA-256 dùng để đối chiếu tính toàn vẹn dữ liệu, không thay thế mã hóa hay xác thực; chỉ sử dụng trong môi trường LAN tin cậy với file mẫu không nhạy cảm.
- Mỗi Client chỉ gửi một file tại một thời điểm; tốc độ hiển thị là tốc độ trung bình.
- Khi mất xác nhận cuối (`UNKNOWN_RESULT`), cần kiểm tra Server thủ công; chưa có cơ chế đối soát/idempotency tự động. File trùng tên luôn bị từ chối thay vì ghi đè.
- Đã nghiệm thu GUI/LAN riêng theo workbook (8/8 ca thủ công PASSED); chưa đo hiệu năng có hệ thống trên LAN. Kết quả loopback không đại diện cho băng thông LAN hoặc Internet.

Hướng phát triển có thể xem xét sau khi hoàn thành phạm vi học phần: TLS, xác thực, cơ chế đối soát kết quả upload và kiểm thử hiệu năng trên LAN với các cấu hình tải khác nhau.

## 10. Tài liệu và tham khảo

- [Báo cáo tổng hợp nhóm](DOCX/NET08_UDM10_BaoCao.docx)
- [Bảng phân công hoàn tất](Extra/BangPhanCong_HoanTat.xlsx)
- [Đặc tả giao thức UDM10 v1](Extra/Guides/PROTOCOL.md)
- [Kịch bản demo nhóm](Extra/Guides/DEMO_SCRIPT.md)
- [Ghi chú migration .NET 10](Extra/Guides/NET10_MIGRATION.md)
- [Checklist nộp bài](Extra/Guides/SUBMISSION_CHECKLIST.md)
- [Microsoft Learn — TCP classes](https://learn.microsoft.com/en-us/dotnet/fundamentals/networking/sockets/tcp-classes)
- [Microsoft Learn — NetworkStream.ReadAsync](https://learn.microsoft.com/en-us/dotnet/api/system.net.sockets.networkstream.readasync?view=net-10.0)
- [Microsoft Learn — Thread-safe calls to WinForms controls](https://learn.microsoft.com/en-us/dotnet/desktop/winforms/controls/how-to-make-thread-safe-calls)
- [Microsoft Learn — DataContractJsonSerializer](https://learn.microsoft.com/en-us/dotnet/api/system.runtime.serialization.json.datacontractjsonserializer?view=net-10.0)

Dự án được thực hiện phục vụ học phần Lập trình Ứng dụng Mạng, đề tài UDM_10, nhóm 08.
