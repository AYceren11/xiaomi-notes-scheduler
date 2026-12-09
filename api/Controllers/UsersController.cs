using Api.Data;
using Api.DTOs;
using Api.Models;
using Api.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace Api.Controllers;

[ApiController]
[Authorize]
[Route("api/[controller]")]
public class UsersController : BaseApiController
{
    private readonly AppDbContext _context;
    private readonly AuditService _audit;

    public UsersController(AppDbContext context, AuditService audit)
    {
        _context = context;
        _audit = audit;
    }

    [Authorize(Roles = "Admin")]
    [HttpGet]
    public async Task<IActionResult> GetAll()
    {
        var users = await _context.Users
            .OrderByDescending(u => u.CreatedAt)
            .Select(u => new
            {
                u.Id,
                u.FullName,
                u.Email,
                u.Role,
                u.IsActive,
                u.CreatedAt,
                NotesCount = u.Notes.Count,
                TasksCount = u.Tasks.Count,
                SchedulesCount = u.Schedules.Count
            })
            .ToListAsync();

        return Ok(users);
    }

    [HttpGet("{id}")]
    public async Task<IActionResult> GetById(int id)
    {
        if (!IsAdmin && id != CurrentUserId)
            return Forbid();

        var user = await _context.Users
            .Where(u => u.Id == id)
            .Select(u => new
            {
                u.Id,
                u.FullName,
                u.Email,
                u.Role,
                u.IsActive,
                u.CreatedAt,
                NotesCount = u.Notes.Count,
                TasksCount = u.Tasks.Count,
                SchedulesCount = u.Schedules.Count
            })
            .FirstOrDefaultAsync();

        if (user == null)
            return NotFound(new { message = "Kullanıcı bulunamadı." });

        return Ok(user);
    }

    [Authorize(Roles = "Admin")]
    [HttpPost]
    public async Task<IActionResult> Create([FromBody] CreateUserDto dto)
    {
        if (!ModelState.IsValid) return BadRequest(ModelState);

        var normalizedEmail = dto.Email.Trim().ToLowerInvariant();
        if (await _context.Users.AnyAsync(u => u.Email.ToLower() == normalizedEmail))
            return BadRequest(new { message = "Bu e-posta adresi zaten kullanılıyor." });

        var user = new User
        {
            FullName = dto.FullName.Trim(),
            Email = normalizedEmail,
            PasswordHash = DbInitializer.BCryptOrSimpleHash(dto.Password),
            Role = string.Equals(dto.Role, "Admin", StringComparison.OrdinalIgnoreCase) ? "Admin" : "User",
            IsActive = dto.IsActive,
            CreatedAt = DateTime.UtcNow
        };

        _context.Users.Add(user);
        await _context.SaveChangesAsync();
        await _audit.LogAsync(CurrentUserId, "ADMIN_USER_CREATED", "Users", user.Id, ClientIp);

        return CreatedAtAction(nameof(GetById), new { id = user.Id }, new
        {
            user.Id,
            user.FullName,
            user.Email,
            user.Role,
            user.IsActive,
            user.CreatedAt
        });
    }

    [HttpPut("{id}")]
    public async Task<IActionResult> Update(int id, [FromBody] UpdateUserDto dto)
    {
        if (!ModelState.IsValid) return BadRequest(ModelState);
        if (!IsAdmin && id != CurrentUserId) return Forbid();

        var user = await _context.Users.FindAsync(id);
        if (user == null)
            return NotFound(new { message = "Kullanıcı bulunamadı." });

        var normalizedEmail = dto.Email.Trim().ToLowerInvariant();
        if (await _context.Users.AnyAsync(u => u.Id != id && u.Email.ToLower() == normalizedEmail))
            return BadRequest(new { message = "Bu e-posta adresi başka bir kullanıcıda kayıtlı." });

        user.FullName = dto.FullName.Trim();
        user.Email = normalizedEmail;

        if (IsAdmin)
        {
            if (!string.IsNullOrWhiteSpace(dto.Role))
                user.Role = string.Equals(dto.Role, "Admin", StringComparison.OrdinalIgnoreCase) ? "Admin" : "User";
            if (dto.IsActive.HasValue)
                user.IsActive = dto.IsActive.Value;
        }

        if (!string.IsNullOrWhiteSpace(dto.NewPassword) && dto.NewPassword.Length >= 6)
        {
            user.PasswordHash = DbInitializer.BCryptOrSimpleHash(dto.NewPassword);
        }

        await _context.SaveChangesAsync();
        await _audit.LogAsync(CurrentUserId, "USER_UPDATED", "Users", user.Id, ClientIp);

        return Ok(new
        {
            user.Id,
            user.FullName,
            user.Email,
            user.Role,
            user.IsActive,
            user.CreatedAt
        });
    }

    [Authorize(Roles = "Admin")]
    [HttpDelete("{id}")]
    public async Task<IActionResult> Delete(int id)
    {
        if (id == CurrentUserId)
            return BadRequest(new { message = "Kendi yönetici hesabınızı silemezsiniz." });

        var user = await _context.Users.FindAsync(id);
        if (user == null)
            return NotFound(new { message = "Kullanıcı bulunamadı." });

        _context.Users.Remove(user);
        await _context.SaveChangesAsync();
        await _audit.LogAsync(CurrentUserId, "ADMIN_USER_DELETED", "Users", id, ClientIp);

        return Ok(new { message = "Kullanıcı başarıyla silindi." });
    }
}
