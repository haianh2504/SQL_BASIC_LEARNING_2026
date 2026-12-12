
-- Cau 1
CREATE DATABASE QLPT;
GO
USE QLPT

CREATE TABLE PHONGTRO(
    MaPT CHAR(5) PRIMARY KEY,
    TenPT NVARCHAR(50),
    DienTich FLOAT,
    GiaPT MONEY,
    TinhTrangPT NVARCHAR(20)
)

CREATE TABLE CUDAN(
    MaCD CHAR(5) PRIMARY KEY,
    HoTen NVARCHAR(50),
    CCCD NVARCHAR(12) NOT NULL UNIQUE,
    DiaChi NVARCHAR(100),
    SoDT VARCHAR(15),
    NgayThue SMALLDATETIME,
    TrangThaiCD NVARCHAR(15)

    CONSTRAINT chk_ttcd CHECK (TrangThaiCD IN ('Đang ở', 'Đã rời đi'))
)

CREATE TABLE HOPDONG(
    MaHD CHAR(5) PRIMARY KEY,
    MaCD CHAR(5),
    MaPT char(5),
    NgayKy SMALLDATETIME,
    NgayHetHan SMALLDATETIME,
    TrangThaiHD NVARCHAR(20)

    CONSTRAINT fk_cd_hd FOREIGN KEY (MaCD) REFERENCES CUDAN(MaCD),
    CONSTRAINT fk_pt_hd FOREIGN KEY (MaPT) REFERENCES PHONGTRO(MaPT),
    CONSTRAINT chk_tthd CHECK (TrangThaiHD IN ('Đang thuê','Đã hết hạn','Đã huỷ'))
)

CREATE TABLE DICHVU(
    MaDV CHAR(5) PRIMARY KEY,
    TenDV NVARCHAR(50),
    DonGia MONEY
)

CREATE TABLE PHIEUTINHTIEN(
    MaPTT CHAR(5) PRIMARY KEY,
    MaHD CHAR(5),
    SoTienDichVu MONEY,
    SoTienThuePT MONEY,
    TongTienTT MONEY,
    NgayTinhTien SMALLDATETIME,
    TinhTrangTT NVARCHAR(20),
    PhuongThucTT NVARCHAR(20)

    CONSTRAINT fk_mahd_ptt FOREIGN KEY (MaHD) REFERENCES HOPDONG(MaHD),
    CONSTRAINT chk_tongtien CHECK (TongTienTT = SoTienDichVu + SoTienThuePT)
)

CREATE TABLE CHITIETTTDV(
    MaPTT CHAR(5),
    MaDV CHAR(5),
    ChiSoDV FLOAT,
    ThanhTien MONEY

    CONSTRAINT pk_maptt_madv PRIMARY KEY (MaPTT,MaDV),
    CONSTRAINT fk_madv_ct FOREIGN KEY (MaDV) REFERENCES DICHVU(MaDV),
    CONSTRAINT fk_maptt_ct FOREIGN KEY (MaPTT) REFERENCES PHIEUTINHTIEN(MaPTT)
)

-- Cau 2.1:
ALTER TABLE PHONGTRO ADD CONSTRAINT chk_dt_pt CHECK(DienTich BETWEEN 10 AND 50);
-- Bo sung
ALTER TABLE PHIEUTINHTIEN ADD CONSTRAINT chk_pttt CHECK(PhuongThucTT IN (N'Chuyển khoản', N'Tiền mặt'));
-- Cau 2.2:
ALTER TABLE PHIEUTINHTIEN ADD CONSTRAINT chk_tttt CHECK(TinhTrangTT IN (N'Chưa thanh toán', N'Đã thanh toán'));
-- Cau 2.3:


-- Cau 3.1:
SELECT pt.MaPT,pt.TenPT,cd.MaCD,cd.HoTen FROM HOPDONG AS hd
INNER JOIN CUDAN AS cd ON hd.MaCD = cd.MaCD
INNER JOIN PHONGTRO AS pt ON hd.MaPT = pt.MaPT
WHERE pt.GiaPT > 5000000 AND YEAR(hd.NgayKy) = 2024;


-- Cau 3.2: Liệt kê các dịch vụ (mã, tên dịch vụ) đã được thanh toán trong các phiếu tính tiền của
-- cả hai tháng 11 và tháng 12 năm 2024 cho hợp đồng có mã ‘HD002’. (1 điểm)
SELECT dv.MaDV, dv.TenDV FROM DICHVU AS dv
WHERE EXISTS(
    SELECT 1 FROM PHIEUTINHTIEN AS pttt1
    INNER JOIN CHITIETTTDV AS cttt ON pttt1.MaPTT = cttt.MaPTT
    WHERE pttt1.MaHD = 'HD002' AND cttt.MaDV = pttt1.MaDV AND TinhTrangTT = 'Đã thanh toán'
    AND pttt1.NgayTinhTien >= '2024-11-01' AND pttt1.NgayTinhTien < '2024-12-01'
) AND EXISTS(
    SELECT 1 FROM PHIEUTINHTIEN AS pttt1
    INNER JOIN CHITIETTTDV AS cttt ON pttt1.MaPTT = cttt.MaPTT
    WHERE pttt1.MaHD = 'HD002' AND cttt.MaDV = pttt1.MaDV AND TinhTrangTT = 'Đã thanh toán'
    AND pttt1.NgayTinhTien >= '2024-12-01' AND pttt1.NgayTinhTien < '2025-01-01'
);

-- Cau 3.3. Tìm thông tin các phiếu tính tiền (mã phiếu tính tiền, mã hợp đồng) trong năm 2024 và
--đã sử dụng tất cả các dịch vụ có đơn giá từ 150,000 VNĐ trở xuống. (1 điểm)
SELECT ptt.MaPTT, ptt.MaHD FROM PHIEUTINHTIEN AS ptt
WHERE YEAR(NgayTinhTien) = 2024
WHERE NOT EXISTS(
    SELECT 1 FROM DICHVU AS dv
    WHERE DonGia <= 150000 AND NOT EXISTS(
        SELECT 1 FROM CHITIETTTDV AS cttt
        WHERE cttt.MaPTT = ptt.MaPTT
        AND cttt.MaDV = dv.MaDV
    )
);

-- Cau 3.4: Với mỗi hợp đồng, hãy cho biết số lượng phiếu tính tiền đã được thanh toán bằng phương
--thức ‘Chuyển khoản’ trong năm 2024. Thông tin hiển thị: Mã hợp đồng, mã cư dân, số lượng.
SELECT hd.MaHD, hd.MaCD, COUNT(DISTINCT ptt.MaPTT) AS soLuongPTT FROM HOPDONG AS hd
LEFT JOIN PHIEUTINHTIEN AS ptt ON hd.MaHD = ptt.MaHD AND TinhTrangTT = 'Đã thanh toán' AND PhuongThucTT = 'Chuyển khoản' AND YEAR(NgayTinhTien) = 2024
GROUP BY hd.MaHD, hd.MaCD

-- Cau 3.5: Trong các cư dân có số lần ký hợp đồng nhiều nhất, tìm cư dân (mã, họ tên) có tổng số
--tiền đã thanh toán trong năm 2024 nhiều hơn 15,000,000 VNĐ.
SELECT cd1.MaCD, cd1.HoTen FROM CUDAN AS cd1
WHERE cd1.MaCD IN (
    SELECT TOP 1 WITH TIES cd.MaCD FROM CUDAN AS cd 
    INNER JOIN HOPDONG AS hd ON cd.MaCD = hd.MaCD
    GROUP BY cd.MaCD,cd.HoTen
    ORDER BY COUNT(DISTINCT hd.MaHD)
) AND EXISTS(
    SELECT 1 FROM HOPDONG AS hd
    INNER JOIN PHIEUTINHTIEN AS ptt ON hd.MaHD = ptt.MaHD
    WHERE hd.MaCD = cd1.MaCD AND TinhTrangTT = 'Đã thanh toán' AND YEAR(NgayTinhTien)=2024
    GROUP BY hd.MaHD, ptt.MaPTT
    HAVING SUM(DISTINCT ptt.TongTienTT) > 15000000
)






