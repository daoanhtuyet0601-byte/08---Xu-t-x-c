create database xuatxac;
use xuatxac;
create table donhang(
	ma_don_hang INT,
    ma_khach_hang INT,
    ngay_dat_hang DATE,
    tong_gia_tri DECIMAL(12, 2)
);
INSERT INTO DonHang (ma_don_hang, ma_khach_hang, ngay_dat_hang, tong_gia_tri)
VALUES
(1, 101, '2023-01-20', 350000.00),
(2, 102, '2023-02-10', 1250000.00),
(3, 103, '2023-02-15', 180000.00),
(4, 101, '2023-03-05', 450000.00),
(5, 104, '2023-03-22', 850000.00),
(6, 102, '2023-04-11', 980000.00),
(7, 105, '2023-04-18', 250000.00),
(8, 101, '2023-05-25', 220000.00),
(9, 103, '2023-06-01', 320000.00),
(10, 104, '2023-06-30', 1500000.00),
(11, 102, '2023-07-14', 750000.00),
(12, 101, '2023-08-09', 650000.00),
(13, 106, '2023-09-01', 2800000.00),
(14, 103, '2023-09-20', 250000.00),
(15, 102, '2023-10-10', 1150000.00),
(16, 104, '2023-11-05', 450000.00),
(17, 101, '2023-11-28', 150000.00),
(18, 102, '2023-12-15', 2100000.00);
-- BƯỚC 1: Tạo bảng phân tích khách hàng (tổng hợp từ DonHang)
SELECT ma_khach_hang, SUM(tong_gia_tri) AS tong_chi_tieu, COUNT(*) AS tong_so_don_hang,
AVG(tong_gia_tri) AS chi_tieu_trung_binh, MIN(ngay_dat_hang) AS ngay_dau_tien,
MAX(ngay_dat_hang) AS ngay_gan_nhat
FROM DonHang
GROUP BY ma_khach_hang
ORDER BY tong_chi_tieu DESC;

/*
===========================================
HỆ THỐNG PHÂN HẠNG "KHÁCH HÀNG THÂN THIẾT"
Ứng dụng: Nhà Sách Tri Thức
Dựa trên chỉ số tính được từ Bước 1:
 - tong_chi_tieu
 - tong_so_don_hang
 - chi_tieu_trung_binh
 - ngay_dau_tien, ngay_gan_nhat (dùng để bổ trợ đánh giá độ gắn bó & hoạt động)
===========================================

ĐỀ XUẤT 3 HẠNG:
  1) Hạng BẠC (Silver)
     - Tiêu chí:
         * tong_chi_tieu >= 200,000 VND    OR
         * (tong_so_don_hang >= 1 AND tong_chi_tieu >= 150,000)
       (mục tiêu: bao phủ các khách hàng bắt đầu tiêu dùng, có ít nhất 1 đơn)
     - Quyền lợi (ví dụ):
         * Giảm 3% trên đơn hàng tiếp theo (áp dụng 1 lần)
         * Miễn phí giao hàng cho đơn trên 500,000 VND
     - Lý do chọn ngưỡng:
         * Dữ liệu cho thấy nhiều khách hàng nhỏ lẻ có tổng chi tiêu ~200k–750k,
           nên ngưỡng 200k giúp không loại trừ nhóm tiềm năng ban đầu.

  2) Hạng VÀNG (Gold)
     - Tiêu chí:
         * tong_chi_tieu >= 1,000,000 VND   AND
         * tong_so_don_hang >= 2
       (mục tiêu: khách hàng đã mua lặp lại và có đóng góp doanh thu trung bình đến cao)
     - Quyền lợi (ví dụ):
         * Giảm 7% cho mọi đơn hàng trong 3 tháng tiếp theo
         * Ưu tiên giảm giá/khuyến mãi độc quyền (early access)
         * Quà tặng sinh nhật: coupon 100k nếu chi tiêu >= X
     - Lý do chọn ngưỡng:
         * Từ phân bố mẫu, khách hàng có tổng chi tiêu ~1M trở lên (và mua >=2 lần)
           là nhóm có giá trị thực tế đáng kể (ví dụ: KH 101 có ~1.82M, KH 104 ~2.8M).

  3) Hạng BẠCH KIM (Platinum)
     - Tiêu chí (mạnh hơn, ít người đạt):
         * tong_chi_tieu >= 2,500,000 VND  OR
         * (tong_chi_tieu >= 2,000,000 AND tong_so_don_hang >= 3)
       (mục tiêu: tách nhóm đóng góp lớn, ít nhưng giá trị cao)
     - Quyền lợi (ví dụ):
         * Giảm 15% cho mọi đơn hàng trong 6 tháng
         * Miễn phí giao hàng mọi đơn
         * Dịch vụ hỗ trợ VIP (tư vấn sách, gói quà tặng theo yêu cầu)
         * Early access & combo độc quyền
     - Lý do chọn ngưỡng:
         * Dữ liệu mẫu có vài khách hàng tổng chi tiêu >2M (ví dụ KH 102: ~6.23M; KH 104/106: ~2.8M),
           những người này là ứng viên hiển nhiên cho Bạch Kim.

QUY TẮC VÀ GHI CHÚ THỰC THI:
 - Phân hạng chạy định kỳ (hàng tháng/quý) dựa trên toàn bộ lịch sử N năm (mặc định N = 1).
 - Nếu muốn ưu tiên hoạt động gần đây (recency), có thể thêm điều kiện: "có đơn trong 12 tháng qua".
 - Trong trường hợp muốn cân bằng giữa tần suất & giá trị, có thể dùng điểm (score) kết hợp:
     score = w1 * normalized(tong_chi_tieu) + w2 * normalized(tong_so_don_hang) + w3 * recency_score
   rồi phân hạng theo percentiles (top 5% = Platinum,...).
 - Ngưỡng đưa ra dựa trên phân bố dữ liệu mẫu đã cung cấp (ví dụ: totals: 6.23M, 2.8M, 2.8M, 1.82M, ...).
   Vì số lượng mẫu nhỏ, khi triển khai thực tế, cần điều chỉnh ngưỡng theo phân phối toàn cục trên dữ liệu thực.

MIỄN GIẢI NGẮN:
 - Mục tiêu: tách ra nhóm có đóng góp lớn (Bạch Kim), nhóm trung bình & gắn kết (Vàng),
   và nhóm bắt đầu/tiềm năng (Bạc) để đưa ra ưu đãi phù hợp, tối đa hóa ROI.
*/
-- Truy vấn hiển thị bảng phân tích kèm hạng theo ngưỡng đề xuất
SELECT ma_khach_hang, tong_chi_tieu, tong_so_don_hang, chi_tieu_trung_binh, ngay_dau_tien, ngay_gan_nhat,
CASE
    WHEN tong_chi_tieu >= 2500000 OR (tong_chi_tieu >= 2000000 AND tong_so_don_hang >= 3) THEN 'Bạch Kim'
    WHEN tong_chi_tieu >= 1000000 AND tong_so_don_hang >= 2 THEN 'Vàng'
    WHEN tong_chi_tieu >= 200000 THEN 'Bạc'
    ELSE 'Khách lẻ'
END AS hang_khach_hang
FROM (
SELECT ma_khach_hang, SUM(tong_gia_tri) AS tong_chi_tieu, COUNT(*) AS tong_so_don_hang,
AVG(tong_gia_tri) AS chi_tieu_trung_binh, MIN(ngay_dat_hang) AS ngay_dau_tien, MAX(ngay_dat_hang) AS ngay_gan_nhat
FROM DonHang
GROUP BY ma_khach_hang
) AS t
ORDER BY tong_chi_tieu DESC;
