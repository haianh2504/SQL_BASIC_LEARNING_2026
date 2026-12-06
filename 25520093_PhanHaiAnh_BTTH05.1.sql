-- I. Ngôn ngữ định nghĩa dữ liệu (Data Definition Language):


-- SỬ DỤNG CƠ SỞ DỮ LIỆU: QUẢN LÝ BÁN HÀNG

-- Câu 1. Ngày mua hàng (NGHD) của một khách hàng thành viên sẽ lớn hơn hoặc bằng ngày khách hàng đó
-- đăng ký thành viên (NGDK).
CREATE TRIGGER ngmh_ngdk_hoadon
ON HOADON
AFTER INSERT, UPDATE
AS
BEGIN
IF EXISTS(
    SELECT 1 FROM inserted AS hd
    INNER JOIN KHACHHANG AS kh ON hd.MAKH = kh.MAKH
    WHERE hd.NGHD < kh.NGDK
)
BEGIN
ROLLBACK TRANSACTION;
RETURN;
END;
END
GO;

CREATE TRIGGER ngmh_ngdk_khachhang
ON KHACHHANG
AFTER INSERT, UPDATE
AS BEGIN
IF UPDATE(NGDK) AND EXISTS(
    SELECT 1 FROM inserted AS kh
    WHERE EXISTS(
        SELECT 1 FROM HOADON AS hd
        WHERE hd.MAKH = kh.MAKH
        AND hd.NGHD < kh.NGDK
    )
)
BEGIN
ROLLBACK TRANSACTION;
THROW 50000, N'Ngày mua hàng phải lớn hơn hoặc bằng ngày đăng ký thành viên.', 1;
END
END
GO

-- Câu 2. Ngày bán hàng (NGHD) của một nhân viên phải lớn hơn hoặc bằng ngày nhân viên đó vào làm.
CREATE TRIGGER nghd_ngvl_hoadon
ON HOADON
AFTER INSERT, UPDATE
AS BEGIN
IF EXISTS(
    SELECT 1 FROM inserted AS hd
    INNER JOIN NHANVIEN AS nv ON hd.MANV = nv.MANV
    WHERE hd.NGHD < nv.NGVL
)
BEGIN
ROLLBACK TRANSACTION;
RETURN;
END;
END
GO

CREATE TRIGGER nghd_ngvl_nhanvien
ON NHANVIEN
AFTER INSERT, UPDATE
AS BEGIN
IF EXISTS(
    SELECT 1 FROM inserted AS nv
    INNER JOIN HOADON AS hd ON nv.MANV = hd.MANV
    WHERE hd.NGHD < nv.NGVL
)
BEGIN
ROLLBACK TRANSACTION;
THROW 500001, 'Ngày bán hàng (NGHD) của một nhân viên phải lớn hơn hoặc bằng ngày nhân viên đó vào làm.',1
END
END
GO

-- Câu 3. Trị giá của một hóa đơn là tổng thành tiền (số lượng*đơn giá) của các chi tiết thuộc hóa đơn đó.
CREATE TRIGGER trigia_cthd
ON CTHD
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    UPDATE hd SET TRIGIA = ISNULL(x.TongTien, 0)
    FROM HOADON hd
    INNER JOIN (SELECT DISTINCT SOHD FROM inserted UNION SELECT DISTINCT SOHD FROM deleted) d ON d.SOHD = hd.SOHD
    OUTER APPLY (SELECT SUM(c.SL * sp.GIA) TongTien FROM CTHD c JOIN SANPHAM sp ON sp.MASP=c.MASP WHERE c.SOHD=hd.SOHD) x;
END
GO


-- Câu 4. Doanh số là tổng trị giá hóa đơn của khách hàng.
CREATE TRIGGER dso_khachhang_hoadon ON HOADON AFTER INSERT, UPDATE, DELETE AS
BEGIN
    IF EXISTS (
        SELECT 1 FROM KHACHHANG kh
        WHERE (EXISTS (SELECT 1 FROM inserted i WHERE i.MAKH=kh.MAKH)
           OR EXISTS (SELECT 1 FROM deleted d WHERE d.MAKH=kh.MAKH))
          AND kh.DOANHSO <> ISNULL((SELECT SUM(h.TRIGIA) FROM HOADON h WHERE h.MAKH=kh.MAKH),0)
    )
    BEGIN ROLLBACK TRANSACTION; THROW 50004, N'Doanh số phải bằng tổng trị giá các hóa đơn.', 1; END
END
GO

CREATE TRIGGER dso_khachhang_capnhat ON KHACHHANG AFTER INSERT, UPDATE AS
BEGIN
    IF EXISTS (SELECT 1 FROM inserted kh WHERE kh.DOANHSO <> ISNULL((SELECT SUM(h.TRIGIA) FROM HOADON h WHERE h.MAKH=kh.MAKH),0))
    BEGIN ROLLBACK TRANSACTION; THROW 50005, N'Doanh số phải bằng tổng trị giá các hóa đơn.', 1; END
END
GO

-- SỬ DỤNG CƠ SỞ DỮ LIỆU: QUẢN LÝ GIÁO VỤ

-- Câu 1. Lớp trưởng của một lớp phải là học viên của lớp đó.
CREATE TRIGGER loptruong_lop
ON LOP
AFTER INSERT, UPDATE
AS BEGIN
IF EXISTS(
    SELECT 1 FROM inserted AS l
    WHERE NOT EXISTS(
        SELECT 1 FROM HOCVIEN AS hv
        WHERE hv.MAHV = l.TRGLOP AND hv.MALOP = l.MALOP
    )
)
BEGIN
ROLLBACK TRANSACTION;
THROW 50001, 'Lớp trưởng phải là học viên thuộc lớp đó',1
END
END
GO
--1
CREATE TRIGGER loptruong_hocvien
ON HOCVIEN
AFTER UPDATE
AS BEGIN
IF UPDATE(MALOP)
AND EXISTS(
    SELECT 1 FROM LOP AS l
    INNER JOIN inserted AS hv ON l.TRGLOP = hv.MAHV
    WHERE hv.MALOP <> l.MALOP OR hv.MALOP IS NULL
)
BEGIN
ROLLBACK TRANSACTION;
THROW 50001, 'Lớp trưởng phải thuộc học viên lớp đó',2
END
END
GO

-- Câu 2. Trưởng khoa phải là giáo viên thuộc khoa và có học vị “TS” hoặc “PTS”.
CREATE TRIGGER khoa_truongkhoa
ON KHOA
AFTER INSERT, UPDATE
AS BEGIN
IF EXISTS(
    SELECT 1 FROM inserted AS k
    WHERE NOT EXISTS(
        SELECT 1 FROM GIAOVIEN AS gv
        WHERE gv.MAGV = k.TRGKHOA AND gv.MAKHOA = k.MAKHOA
        AND gv.HOCVI IN ('TS','PTS')
    )
)
BEGIN
ROLLBACK TRANSACTION;
THROW 50002, 'Trưởng khoa phải là giáo viên thuộc khoa và có học vị “TS” hoặc “PTS"',1
END
END
GO

CREATE TRIGGER gv_truongkhoa
ON GIAOVIEN
AFTER UPDATE
AS BEGIN
IF (UPDATE(HOCVI) OR UPDATE(MAKHOA))
AND EXISTS(
    SELECT 1 FROM KHOA AS k
    INNER JOIN inserted AS gv ON k.TRGKHOA = gv.MAGV
    WHERE gv.HOCVI NOT IN ('TS','PTS') OR k.MAKHOA <> gv.MAKHOA
    OR gv.HOCVI IS NULL OR gv.MAKHOA IS NULL
)
BEGIN
ROLLBACK TRANSACTION;
THROW 50002,'Trưởng khoa phải là giáo viên thuộc khoa và có học vị “TS” hoặc “PTS"',2
END
END
GO
-- Câu 3. Học viên chỉ được thi một môn học nào đó khi lớp của học viên đã học xong môn học này.
CREATE TRIGGER thi_lop_dahoc ON KETQUATHI AFTER INSERT, UPDATE AS
BEGIN
    IF EXISTS (SELECT 1 FROM inserted i JOIN HOCVIEN h ON h.MAHV=i.MAHV
        WHERE NOT EXISTS (SELECT 1 FROM GIANGDAY g WHERE g.MALOP=h.MALOP AND g.MAMH=i.MAMH AND g.DENNGAY < i.NGTHI))
    BEGIN ROLLBACK TRANSACTION; THROW 50010, N'Lớp phải học xong môn trước ngày thi.', 1; END
END
GO
-- Câu 4. Mỗi học kỳ của một năm học, một lớp chỉ được học tối đa 3 môn.
CREATE TRIGGER giangday_toi_da_3_mon
ON GIANGDAY
AFTER INSERT, UPDATE
AS
BEGIN
    IF EXISTS (SELECT MALOP, HOCKY, NAM FROM GIANGDAY GROUP BY MALOP, HOCKY, NAM HAVING COUNT(DISTINCT MAMH)>3)
    BEGIN ROLLBACK TRANSACTION; THROW 50011, N'Mỗi lớp mỗi học kỳ chỉ được học tối đa 3 môn.', 1; END
END
GO

-- Câu 5. Sỉ số của một lớp bằng với số lượng học viên thuộc lớp đó.
CREATE TRIGGER lop_siso
ON LOP
AFTER INSERT, UPDATE, DELETE
AS BEGIN
IF EXISTS(
    SELECT 1 FROM inserted AS l
    LEFT JOIN HOCVIEN AS hv ON l.MALOP = hv.MALOP
    GROUP BY l.MALOP, l.SISO
    HAVING COUNT(hv.MAHV) <> l.SISO
)
BEGIN
ROLLBACK TRANSACTION
RETURN
END
END
GO

CREATE TRIGGER hocvien_siso
ON HOCVIEN
AFTER INSERT,UPDATE,DELETE
AS BEGIN
IF EXISTS(
    SELECT 1 FROM inserted AS hv
    WHERE NOT EXISTS(
        SELECT 1 FROM LOP AS l
        WHERE hv.MALOP = l.MALOP
    ) OR EXISTS(
        SELECT 1 FROM LOP AS l
        INNER JOIN HOCVIEN AS hv1 ON l.MALOP = hv1.MALOP
        WHERE hv.MALOP = l.MALOP
        GROUP BY hv.MALOP
        HAVING COUNT(DISTINCT HV1.MAHV) <> l.SISO
    )
)
BEGIN
ROLLBACK TRANSACTION;
THROW 50003, 'Sỉ số của một lớp bằng với số lượng học viên thuộc lớp đó.',1
END
END
GO

-- Câu 6. Trong quan hệ DIEUKIEN giá trị của thuộc tính MAMH và MAMH_TRUOC trong cùng một bộ không
-- được giống nhau (“A”,”A”) và cũng không tồn tại hai bộ (“A”,”B”) và (“B”,”A”).
CREATE TRIGGER dieukien_hople ON DIEUKIEN AFTER INSERT, UPDATE AS
BEGIN
 IF EXISTS (SELECT 1 FROM inserted i WHERE i.MAMH=i.MAMH_TRUOC OR EXISTS
 (SELECT 1 FROM DIEUKIEN d WHERE d.MAMH=i.MAMH_TRUOC AND d.MAMH_TRUOC=i.MAMH))
 BEGIN ROLLBACK TRANSACTION; THROW 50012, N'Môn học không thể là điều kiện trước của chính nó hoặc tạo cặp đảo.', 1; END
END
GO
-- Câu 7. Các giáo viên có cùng học vị, học hàm, hệ số lương thì mức lương bằng nhau.
CREATE TRIGGER giaovien_luong ON GIAOVIEN AFTER INSERT, UPDATE AS
BEGIN
 IF EXISTS (SELECT 1 FROM GIAOVIEN a JOIN GIAOVIEN b ON a.HOCVI=b.HOCVI AND a.HOCHAM=b.HOCHAM AND a.HESO=b.HESO AND a.MAGV<>b.MAGV WHERE a.MUCLUONG<>b.MUCLUONG)
 BEGIN ROLLBACK TRANSACTION; THROW 50013, N'Cùng học vị, học hàm và hệ số thì mức lương phải bằng nhau.', 1; END
END
GO
-- Câu 8. Học viên chỉ được thi lại (lần thi >1) khi điểm của lần thi trước đó dưới 5.
CREATE TRIGGER thi_lai_diem ON KETQUATHI AFTER INSERT, UPDATE AS
BEGIN
 IF EXISTS (SELECT 1 FROM inserted i JOIN KETQUATHI p ON p.MAHV=i.MAHV AND p.MAMH=i.MAMH AND p.LANTHI=i.LANTHI-1 WHERE i.LANTHI>1 AND p.DIEM>=5)
 BEGIN ROLLBACK TRANSACTION; THROW 50014, N'Chỉ được thi lại nếu lần trước dưới 5.', 1; END
END
GO
-- Câu 9. Ngày thi của lần thi sau phải lớn hơn ngày thi của lần thi trước (cùng học viên, cùng môn học).
CREATE TRIGGER ngaythi_tang ON KETQUATHI AFTER INSERT, UPDATE AS
BEGIN
 IF EXISTS (SELECT 1 FROM inserted i JOIN KETQUATHI p ON p.MAHV=i.MAHV AND p.MAMH=i.MAMH AND p.LANTHI=i.LANTHI-1 WHERE i.NGTHI<=p.NGTHI)
 BEGIN ROLLBACK TRANSACTION; THROW 50015, N'Ngày thi lần sau phải muộn hơn lần trước.', 1; END
END
GO
-- Câu 10. Đã được kiểm tra cùng câu 3 bằng ngày kết thúc giảng dạy (DENNGAY) và ngày thi (NGTHI).
-- Câu 11. Khi phân công giảng dạy một môn học, phải xét đến thứ tự trước sau giữa các môn học (sau khi học
-- xong những môn học phải học trước mới được học những môn liền sau).
CREATE TRIGGER giangday_dieu_kien ON GIANGDAY AFTER INSERT, UPDATE AS
BEGIN
 IF EXISTS (SELECT 1 FROM inserted i JOIN DIEUKIEN d ON d.MAMH=i.MAMH WHERE NOT EXISTS
 (SELECT 1 FROM GIANGDAY g WHERE g.MALOP=i.MALOP AND g.MAMH=d.MAMH_TRUOC AND g.DENNGAY < i.TUNGAY))
 BEGIN ROLLBACK TRANSACTION; THROW 50016, N'Phải học môn tiên quyết trước.', 1; END
END
GO

-- Câu 12. Giáo viên chỉ được phân công dạy những môn thuộc khoa giáo viên đó phụ trách.
CREATE TRIGGER gv_giangday_khoa
ON GIANGDAY
AFTER INSERT,UPDATE
AS BEGIN
IF EXISTS(
    SELECT 1 FROM inserted AS gd
    INNER JOIN GIAOVIEN AS gv ON gd.MAGV = gv.MAGV
    WHERE EXISTS(
        SELECT 1 FROM MONHOC AS mh
        WHERE mh.MAMH = gd.MAMH AND mh.MAKHOA <> gv.MAKHOA
    )
)
BEGIN
ROLLBACK TRANSACTION
RETURN
END
END
GO
