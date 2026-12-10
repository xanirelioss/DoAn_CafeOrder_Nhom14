using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using DoAnFlutterAPI.Entities;
using DoAnFlutterAPI.DTOs;

namespace DoAnFlutterAPI.Controllers
{
    [ApiController]
    [Route("api/[controller]")]
    public class KitchenController : ControllerBase
    {
        private readonly CafeDbContext _context;

        public KitchenController(CafeDbContext context)
        {
            _context = context;
        }

        [HttpGet("queue")]
        public async Task<ActionResult<ApiResponse<IEnumerable<KitchenQueueDto>>>> GetQueue()
        {
            var queue = await _context.KitchenQueues
                .Where(q => q.Status == "waiting")
                .OrderBy(q => q.OrderedAt)
                .Select(q => new KitchenQueueDto
                {
                    QueueId = q.QueueId,
                    OrderId = q.OrderId,
                    OrderItemId = q.OrderItemId,
                    TableCode = q.TableCode,
                    ItemName = q.ItemName,
                    Quantity = q.Quantity,
                    Note = q.Note,
                    Status = q.Status,
                    OrderedAt = q.OrderedAt,
                    DoneAt = q.DoneAt,
                    CancelStatus = q.OrderItem.CancelStatus
                })
                .ToListAsync();

            var now = DateTime.Now;
            foreach (var q in queue)
                q.WaitingMinutes = (int)Math.Max(0, (now - q.OrderedAt).TotalMinutes);

            return Ok(new ApiResponse<IEnumerable<KitchenQueueDto>>
            {
                Data = queue
            });
        }

        // status = "done" (xong) hoặc "waiting" (hoàn tác về chưa xong)
        [HttpPut("status/{queueId}")]
        public async Task<ActionResult<ApiResponse<string>>> UpdateStatus(int queueId, [FromBody] string status)
        {
            if (status != "done" && status != "waiting")
            {
                return BadRequest(new ApiResponse<string>
                {
                    Success = false,
                    Message = "Trạng thái không hợp lệ"
                });
            }

            var item = await _context.KitchenQueues
                .Include(q => q.OrderItem)
                .FirstOrDefaultAsync(q => q.QueueId == queueId);

            if (item == null)
            {
                return NotFound(new ApiResponse<string>
                {
                    Success = false,
                    Message = "Kitchen queue item not found"
                });
            }

            if (item.Status == "cancelled")
            {
                return BadRequest(new ApiResponse<string>
                {
                    Success = false,
                    Message = "Món này đã bị hủy"
                });
            }

            item.Status = status;
            item.DoneAt = status == "done" ? DateTime.Now : null;

            // Bảng OrderItems dùng 'pending' cho món chưa xong (KitchenQueue dùng 'waiting')
            if (item.OrderItem != null)
            {
                item.OrderItem.ItemStatus = status == "done" ? "done" : "pending";
            }

            await _context.SaveChangesAsync();
            await CapNhatTrangThaiDon(item.OrderId);

            return Ok(new ApiResponse<string>
            {
                Message = $"Status updated to {status}"
            });
        }

        // decision = "approve" (đồng ý hủy) hoặc "reject" (từ chối)
        [HttpPut("cancel/{queueId}")]
        public async Task<ActionResult<ApiResponse<string>>> ResolveCancel(int queueId, [FromBody] string decision)
        {
            var q = await _context.KitchenQueues
                .Include(x => x.OrderItem)
                    .ThenInclude(oi => oi.MenuItem)
                .FirstOrDefaultAsync(x => x.QueueId == queueId);

            if (q == null || q.OrderItem == null)
            {
                return NotFound(new ApiResponse<string> { Success = false, Message = "Không tìm thấy món" });
            }

            var oi = q.OrderItem;
            if (oi.CancelStatus != "requested")
            {
                return BadRequest(new ApiResponse<string> { Success = false, Message = "Món này không có yêu cầu hủy đang chờ" });
            }
            if (oi.ItemStatus != "pending")
            {
                return BadRequest(new ApiResponse<string> { Success = false, Message = "Món đã xong hoặc đã hủy" });
            }

            if (decision == "approve")
            {
                oi.CancelStatus = "approved";
                oi.ItemStatus = "cancelled";
                q.Status = "cancelled";

                // Hoàn lại số phần của món
                if (oi.MenuItem != null)
                {
                    oi.MenuItem.StockQty += oi.Quantity;
                }

                // Trừ tiền món bị hủy khỏi tổng đơn (để doanh thu đúng)
                var order = await _context.Orders.FindAsync(oi.OrderId);
                if (order != null)
                {
                    order.TotalAmount = Math.Max(0, order.TotalAmount - oi.UnitPrice * oi.Quantity);
                }
            }
            else
            {
                oi.CancelStatus = "rejected";
            }

            await _context.SaveChangesAsync();
            await CapNhatTrangThaiDon(q.OrderId);

            return Ok(new ApiResponse<string>
            {
                Message = decision == "approve" ? "Đã hủy món" : "Đã từ chối yêu cầu hủy"
            });
        }

        // Đơn 'done' khi mọi món (không tính món đã hủy) đã xong.
        // Báo cáo doanh thu chỉ tính các đơn 'done'.
        private async Task CapNhatTrangThaiDon(int orderId)
        {
            var order = await _context.Orders
                .Include(o => o.OrderItems)
                .FirstOrDefaultAsync(o => o.OrderId == orderId);
            if (order == null) return;

            var conLai = order.OrderItems.Where(oi => oi.ItemStatus != "cancelled").ToList();
            var allDone = order.OrderItems.Count > 0 && conLai.All(oi => oi.ItemStatus == "done");
            order.Status = allDone ? "done" : "preparing";
            order.CompletedAt = allDone ? DateTime.Now : null;
            await _context.SaveChangesAsync();
        }
    }
}