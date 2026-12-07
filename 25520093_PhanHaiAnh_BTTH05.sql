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
        AND kh.NGDK > hd.NGHD 
    )
)
BEGIN
ROLLBACK TRANSACTION;
THROW 50000, 'Ngày mua hàng (NGHD) của một khách hàng thành viên sẽ lớn hơn hoặc bằng ngày khách hàng đó
-- đăng ký thành viên (NGDK)',1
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
    WHERE nv.NGVL IS NULL OR hd.NGHD IS NULL
    OR nv.NGVL < hd.NGHD
)
BEGIN
ROLLBACK TRANSACTION;
THROW 500001, 'Ngày bán hàng (NGHD) của một nhân viên phải lớn hơn hoặc bằng ngày nhân viên đó vào làm.',1
END
END
GO

-- Câu 3. Trị giá của một hóa đơn là tổng thành tiền (số lượng*đơn giá) của các chi tiết thuộc hóa đơn đó.


-- Câu 4. Doanh số của một khách hàng là tổng trị giá các hóa đơn mà khách hàng
-- thành viên đó đã mua.
CREATE TRIGGER dso_trigia_khachhang
ON KHACHHANG
AFTER INSERT,UPDATE,DELETE
AS BEGIN
IF NOT EXISTS(
    SELECT 1 FROM inserted AS kh
    INNER JOIN HOADON AS hd ON kh.MAKH = hd.MAKH
    GROUP BY kh.MAKH
    HAVING SUM(DISTINCT hd.TRIGIA) = kh.DOANHSO
)
BEGIN
ROLLBACK TRANSACTION
RETURN
END
END
GO

CREATE TRIGGER dso_trigia_hoadon
ON HOADON
AFTER INSERT, UPDATE, DELETE
AS BEGIN
IF EXISTS(
    SELECT 1 FROM KHACHHANG AS kh
    INNER JOIN inserted AS hd ON kh.MAKH = hd.MAKH
    GROUP BY kh.MAKH
    HAVING SUM(DISTINCT hd.SOHD) = kh.DOANHSO
)
BEGIN
ROLLBACK TRANSACTION
RETURN
END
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
    WHERE EXISTS(
        SELECT 1 FROM HOCVIEN AS hv
        WHERE hv.MAHV = l.TRGLOP AND hv.MALOP <> l.MALOP
    ) OR l.TRGLOP IS NULL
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
    WHERE hv.MALOP <> l.MALOP OR l.MALOP IS NULL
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
AND NOT EXISTS(
    SELECT 1 FROM KHOA AS k
    INNER JOIN inserted AS gv ON k.TRGKHOA = gv.MAGV
    WHERE gv.HOCVI IN ('TS','PTS') OR k.MAKHOA <> gv.MAKHOA
    OR gv.HOCVI IS NULL OR gv.MAKHOA IS NULL
)
BEGIN
ROLLBACK TRANSACTION;
THROW 50002,'Trưởng khoa phải là giáo viên thuộc khoa và có học vị “TS” hoặc “PTS"',2
END
END
GO

-- Câu 3. Học viên chỉ được thi một môn học nào đó khi lớp của học viên đã học xong môn học này.


-- Câu 4. Mỗi học kỳ của một năm học, một lớp chỉ được học tối đa 3 môn.
CREATE TRIGGER hocky_namhoc_gd
ON GIANGDAY
AFTER INSERT,UPDATE
AS BEGIN
IF(UPDATE(MALOP) OR UPDATE (MAMH) OR UPDATE(HOCKY)) AND EXISTS(
    SELECT 1 FROM inserted AS gd
    GROUP BY gd.HOCKY, gd.NAM, gd.MALOP
    HAVING COUNT(DISTINCT gd.MAMH) > 3
)
BEGIN
ROLLBACK TRANSACTION
RETURN
END
END
GO


-- Câu 5. Sỉ số của một lớp bằng với số lượng học viên thuộc lớp đó.
CREATE TRIGGER lop_siso
ON LOP
AFTER INSERT, UPDATE, DELETE
AS BEGIN
IF EXISTS(
    SELECT 1 FROM inserted AS l
    INNER JOIN HOCVIEN AS hv ON l.MALOP = hv.MALOP
    GROUP BY hv.MALOP
    HAVING COUNT(DISTINCT hv.MAHV) <> l.SISO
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

-- Câu 7. Các giáo viên có cùng học vị, học hàm, hệ số lương thì mức lương bằng nhau.
CREATE TRIGGER gvien_cung_mucluong
ON GIAOVIEN
AFTER UPDATE, INSERT
AS BEGIN
IF EXISTS(
    SELECT 1 FROM inserted AS gv
    WHERE EXISTS(
        SELECT 1 FROM GIAOVIEN AS gv1
        WHERE gv1.HOCVI = gv.HOCVI AND gv1.HOCHAM = gv.HOCHAM AND gv1.HESO = gv1.HESO
        AND gv1.MAGV <> gv.MAGV AND gv1.MUCLUONG <> gv.MUCLUONG
    )
)
BEGIN
ROLLBACK TRANSACTION;
THROW 500001,'Các giáo viên có cùng học vị, học hàm, hệ số lương thì mức lương bằng nhau.',1
END
END
GO


-- Câu 8. Học viên chỉ được thi lại (lần thi >1) khi điểm của lần thi trước đó dưới 5.


-- Câu 9. Ngày thi của lần thi sau phải lớn hơn ngày thi của lần thi trước (cùng học viên, cùng môn học).
-- Câu 10. Học viên chỉ được thi những môn mà lớp của học viên đó đã học xong.

-- Câu 11. Khi phân công giảng dạy một môn học, phải xét đến thứ tự trước sau giữa các môn học (sau khi học
-- xong những môn học phải học trước mới được học những môn liền sau).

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
