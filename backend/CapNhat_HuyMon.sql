-- =====================================================================
-- Nâng cấp CSDL đã có sẵn để dùng chức năng "yêu cầu hủy món".
-- Chạy MỘT LẦN trên CSDL cũ (CafeDB). Máy tạo mới từ CafeDB_LocalDB.sql thì không cần.
--   sqlcmd -S "(localdb)\MSSQLLocalDB" -d CafeDB -f 65001 -i backend\CapNhat_HuyMon.sql
-- Chạy lại nhiều lần cũng không sao (có kiểm tra trước khi thêm).
-- =====================================================================

-- 1. Cột CancelStatus cho OrderItems
IF COL_LENGTH('OrderItems', 'CancelStatus') IS NULL
    ALTER TABLE OrderItems ADD CancelStatus NVARCHAR(20) NULL;
GO

IF OBJECT_ID('CK_OrderItems_Cancel', 'C') IS NULL
    ALTER TABLE OrderItems ADD CONSTRAINT CK_OrderItems_Cancel
        CHECK (CancelStatus IN (N'requested', N'approved', N'rejected'));
GO

-- 2. Cho phép trạng thái 'cancelled' của món
IF OBJECT_ID('CK_OrderItems_Status', 'C') IS NOT NULL
    ALTER TABLE OrderItems DROP CONSTRAINT CK_OrderItems_Status;
GO
ALTER TABLE OrderItems ADD CONSTRAINT CK_OrderItems_Status
    CHECK (ItemStatus IN (N'pending', N'done', N'cancelled'));
GO

-- 3. Cho phép trạng thái 'cancelled' trong hàng đợi bếp
IF OBJECT_ID('CK_KitchenQueue_Status', 'C') IS NOT NULL
    ALTER TABLE KitchenQueue DROP CONSTRAINT CK_KitchenQueue_Status;
GO
ALTER TABLE KitchenQueue ADD CONSTRAINT CK_KitchenQueue_Status
    CHECK (Status IN (N'waiting', N'done', N'cancelled'));
GO

PRINT N'Đã nâng cấp CSDL cho chức năng hủy món.';
GO
