# THIẾT KẾ IP HỒI QUY LOGISTIC INT8 TRÊN FPGA

Ứng dụng mô hình hồi quy logistic để phân loại hai loài hoa Iris versicolor và Iris virginica dựa trên bốn đặc trưng hình thái.

## Công nghệ sử dụng

- FPGA Arty A7-35T.
- VHDL, Vivado và Vitis 2022.2.
- Python, NumPy và Scikit-learn.
- AXI4-Lite, MicroBlaze và UART.

## Chức năng chính

- Huấn luyện và lượng tử hóa mô hình INT8 trên Python.
- Thiết kế lõi suy luận sử dụng MAC và sigmoid LUT.
- Đóng gói IP và tích hợp hệ thống MicroBlaze.
- Kiểm chứng bằng mô phỏng và kiểm thử thực tế trên FPGA.

## Cấu trúc mã nguồn

| Thư mục | Nội dung |
|---|---|
| `python/` | Huấn luyện và kiểm chứng mô hình |
| `data/` | Dữ liệu và vector kiểm thử |
| `RTL/` | Mã nguồn thiết kế VHDL |
| `tb/` | Mã nguồn testbench |
| `vitis/` | Chương trình điều khiển MicroBlaze |

## Kết quả đạt được

- Độ chính xác phân loại: 90%.
- Độ chính xác kiểm định chéo INT8: 94,80%.
- Kiểm chứng RTL: 100/100 mẫu Iris.
- Kiểm thử mở rộng: 1008/1008 vector.
- Tần số hoạt động: 100 MHz.
- Độ trễ lõi suy luận: 50 ns.
