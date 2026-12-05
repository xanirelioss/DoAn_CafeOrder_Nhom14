using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using DoAnFlutterAPI.Entities;
using DoAnFlutterAPI.DTOs;

namespace DoAnFlutterAPI.Controllers
{
    [ApiController]
    [Route("api/[controller]")]
    public class IngredientsController : ControllerBase
    {
        private readonly CafeDbContext _context;

        public IngredientsController(CafeDbContext context)
        {
            _context = context;
        }

        [HttpGet]
        public async Task<ActionResult<ApiResponse<IEnumerable<IngredientDto>>>> GetIngredients()
        {
            var ingredients = await _context.Ingredients
                .Select(i => new IngredientDto
                {
                    IngredientId = i.IngredientId,
                    Name = i.Name,
                    Unit = i.Unit,
                    CurrentStock = i.CurrentStock,
                    MinStock = i.MinStock
                })
                .ToListAsync();

            return Ok(new ApiResponse<IEnumerable<IngredientDto>>
            {
                Data = ingredients
            });
        }

        [HttpPost]
        public async Task<ActionResult<ApiResponse<IngredientDto>>> CreateIngredient(IngredientCreateDto dto)
        {
            var name = dto.Name?.Trim();
            if (string.IsNullOrEmpty(name))
                return BadRequest(new ApiResponse<IngredientDto> { Success = false, Message = "Vui lòng nhập tên nguyên liệu" });
            if (dto.Unit != "gram" && dto.Unit != "ml")
                return BadRequest(new ApiResponse<IngredientDto> { Success = false, Message = "Đơn vị chỉ nhận gram hoặc ml" });
            if (dto.CurrentStock < 0 || dto.MinStock < 0)
                return BadRequest(new ApiResponse<IngredientDto> { Success = false, Message = "Số lượng không được âm" });
            if (await _context.Ingredients.AnyAsync(i => i.Name == name))
                return Conflict(new ApiResponse<IngredientDto> { Success = false, Message = "Nguyên liệu này đã có" });

            var ing = new Ingredient
            {
                Name = name,
                Unit = dto.Unit,
                CurrentStock = dto.CurrentStock,
                MinStock = dto.MinStock,
                CreatedAt = DateTime.Now
            };
            _context.Ingredients.Add(ing);
            await _context.SaveChangesAsync();

            return Ok(new ApiResponse<IngredientDto>
            {
                Data = new IngredientDto
                {
                    IngredientId = ing.IngredientId,
                    Name = ing.Name,
                    Unit = ing.Unit,
                    CurrentStock = ing.CurrentStock,
                    MinStock = ing.MinStock
                }
            });
        }

        [HttpGet("low-stock")]
        public async Task<ActionResult<ApiResponse<IEnumerable<IngredientDto>>>> GetLowStockIngredients()
        {
            var lowStock = await _context.VwLowStockIngredients
                .Select(i => new IngredientDto
                {
                    IngredientId = i.IngredientId,
                    Name = i.Name,
                    Unit = i.Unit,
                    CurrentStock = i.CurrentStock,
                    MinStock = i.MinStock
                })
                .ToListAsync();

            return Ok(new ApiResponse<IEnumerable<IngredientDto>>
            {
                Data = lowStock
            });
        }
    }
}
