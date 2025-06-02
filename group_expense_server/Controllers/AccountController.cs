using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Http;
using System.Threading.Tasks;
using System.Linq;
using QLCPN.Models;
using QLCPN.Common;
using QLCPN.Services.Implementations;
using QLCPN.Services;
using QLCPN.DTOs;
using QLCPN.Services.Interfaces;
using QLCPN.Extensions;
using Microsoft.EntityFrameworkCore;
using Microsoft.AspNetCore.Authorization;
using System.Text.Json;

[ApiController]
[Route("api/accounts")]
public class AccountController : ControllerBase
{
    private readonly UserManager<User> _userManager;
    private readonly ITokenService _tokenService;
    private readonly IEmailService _emailService;
    private readonly FileUpload _fileUpload;
    private readonly IGroupMemberService _groupMemberService;

    public AccountController(UserManager<User> userManager, ITokenService tokenService, IEmailService emailService, FileUpload fileUpload, IGroupMemberService groupMemberService)
    {
        _userManager = userManager;
        _tokenService = tokenService;
        _emailService = emailService;
        _fileUpload = fileUpload;
        _groupMemberService = groupMemberService;
    }


    [HttpPost("register")]
    public async Task<IActionResult> Register([FromForm] string userName, [FromForm] string email, [FromForm] string password, [FromForm] IFormFile? avatar, [FromForm] string? deviceToken)
    {
        var userFromDb = await _userManager.FindByEmailAsync(email);
        var otp = GenerateOtp();
        if (userFromDb is not null)
        {
            if (userFromDb.Status == "active")
            {
                return BadRequest(Response<string>.Failure("User is already exist"));
            }
            else
            {
                //tao lai otp khac neu email dang ky lai
                userFromDb.VerifyCode = otp;
                userFromDb.CreatedAt = DateTime.UtcNow;
                await _userManager.UpdateAsync(userFromDb);
            }
        }
        else
        {
            string picture = "";
            if (avatar is not null)
            {
                picture = await _fileUpload.UploadAsync(avatar);
            }

            var user = new User
            {
                UserName = userName,
                Email = email,
                Avatar = picture,
                CreatedAt = DateTime.UtcNow,
                Status = "unverify",
                DeviceToken = deviceToken,
                VerifyCode = otp
            };

            var result = await _userManager.CreateAsync(user, password);

            if (!result.Succeeded)
            {
                var firstError = result.Errors.Select(e => e.Description).FirstOrDefault();
                return BadRequest(Response<string>.Failure(firstError));
            }

        }
        await _emailService.SendEmailAsync(
            email,
            "Xác thực tài khoản của bạn",
            $"Mã xác thực là: {otp}. Mã xác thực sẽ hết hạn sau 20 phút."
            );
        return Ok(Response<string>.Success("User created successfully"));
    }

    [HttpPost("login")]
    public async Task<IActionResult> Login(LoginDto loginDto)
    {
        if (loginDto is null)
        {
            return BadRequest(Response<string>.Failure("Invalid login details"));
        }
        var user = await _userManager.FindByEmailAsync(loginDto.Email);
        if (user == null)
        {
            return BadRequest(Response<string>.Failure("User not found"));
        }
        var result = await _userManager.CheckPasswordAsync(user!, loginDto.Password);
        if (!result)
        {
            return BadRequest(Response<string>.Failure("Invalid password"));
        }
        if (user.Status != "active")
        {
            return BadRequest(Response<string>.Failure("Invalid account. Please sign up if you don't have account."));
        }
        var token = _tokenService.GenerateToken(user.Id, user.UserName!);
        return Ok(Response<LoggedDto>.Success(
            new LoggedDto
            {
                Email = user.Email,
                UserName = user.UserName,
                Token = token,
                Id = user.Id
            },
             "Login successfully"
             ));
    }


    [HttpPost("verify")]
    public async Task<IActionResult> VerifyEmail([FromForm] string email, [FromForm] string otp)
    {
        var user = await _userManager.FindByEmailAsync(email);
        Console.WriteLine("not verify");
        if (user == null)
        {
            return BadRequest(Response<string>.Failure("Email not found"));
        }

        var isOtpValid = user.VerifyCode == otp;
        var isOtpExpired = user.CreatedAt < DateTime.UtcNow.AddMinutes(-20);

        if (!isOtpValid)
        {
            return BadRequest(Response<string>.Failure("Invalid OTP"));
        }

        if (isOtpExpired)
        {
            return BadRequest(Response<string>.Failure("OTP has expired"));
        }

        user.Status = "active";
        user.VerifyCode = null;
        user.UpdatedAt = DateTime.UtcNow;
        await _userManager.UpdateAsync(user);

        return Ok(Response<string>.Success("Email verified successfully"));
    }
    [HttpPost("forgot-password")]
    public async Task<IActionResult> ForgotPassword([FromForm] string email)
    {
        Console.WriteLine("forgot password");
        var user = await _userManager.FindByEmailAsync(email);
        if (user == null)
        {
            Console.WriteLine("email not found");
            return BadRequest(Response<string>.Failure("Email not found"));
        }

        var newPassword = GenerateRandomPassword(8);
        Console.WriteLine(newPassword);
        var resetToken = await _userManager.GeneratePasswordResetTokenAsync(user);
        var resetPassResult = await _userManager.ResetPasswordAsync(user, resetToken, newPassword);

        if (!resetPassResult.Succeeded)
        {

            Console.WriteLine(JsonSerializer.Serialize(resetPassResult));
            return BadRequest(Response<string>.Failure("Failed to reset password"));
        }

        var emailBody = $"Your new password is: {newPassword}. Please change it after logging in.";
        await _emailService.SendEmailAsync(email, "Your new password", emailBody);
        Console.WriteLine("email forgot password sent");
        return Ok(Response<string>.Success("New password sent to your email"));
    }


    [Authorize]
    [HttpPost("join-by-code")]
    public async Task<IActionResult> JoinGroupByCode([FromBody] string code)
    {
        Console.WriteLine("joined by code");
        var userId = User.GetUserId().ToString();
        var result = await _groupMemberService.JoinGroupByCodeAsync(code, userId);
        if (!result.IsSuccess)
            return BadRequest(result);

        return Ok(result);
    }
    [Authorize]
    [HttpPost("reset-password")]
    public async Task<IActionResult> ResetPassword([FromForm] string email, [FromForm] string newPassword)
    {
        var user = await _userManager.FindByEmailAsync(email);

        var token = await _userManager.GeneratePasswordResetTokenAsync(user);
        var result = await _userManager.ResetPasswordAsync(user, token, newPassword);

        if (!result.Succeeded)
        {
            return BadRequest(Response<string>.Failure("Failed to reset password"));
        }

        user.VerifyCode = null;
        await _userManager.UpdateAsync(user);

        return Ok(Response<string>.Success("Password reset successfully"));
    }

    [Authorize]
    [HttpDelete("{id}")]
    public async Task<IActionResult> DeleteAccount(string id)
    {
        var user = await _userManager.FindByIdAsync(id);
        if (user == null)
        {
            return NotFound(Response<string>.Failure("User not found"));
        }
        var result = await _userManager.DeleteAsync(user);

        if (!result.Succeeded)
        {
            var errors = string.Join(", ", result.Errors.Select(e => e.Description));
            return BadRequest(Response<string>.Failure($"Delete failed: {errors}"));
        }

        return Ok(Response<string>.Success("Account deleted successfully"));
    }

    [Authorize]
    [HttpPost("me")]
    public async Task<IActionResult> FetchLoggedInUser()
    {
        var currentLoggedInUserId = User.GetUserId();
        var currentLoggedInUser = await _userManager.Users.SingleOrDefaultAsync(x => x.Id == currentLoggedInUserId.ToString());
        return Ok(Response<User>.Success(currentLoggedInUser!, "User fetched successfully."));
    }
    [HttpGet]
    [Authorize]
    public async Task<IActionResult> GetAll()
    {
        var users = await _groupMemberService.GetAllUsersAsync();
        return Ok(users);
    }

    [Authorize]
    [HttpPut("me")]
    public async Task<IActionResult> UpdateAccount([FromForm] string? userName, [FromForm] IFormFile? avatar, [FromForm] string? deviceToken, [FromForm] string? status)
    {
        var userId = User.GetUserId();
        var user = await _userManager.FindByIdAsync(userId.ToString());
        if (user == null)
            return NotFound(Response<string>.Failure("User not found"));

        if (!string.IsNullOrEmpty(userName))
            user.UserName = userName;

        if (!string.IsNullOrEmpty(status))
            user.Status = status;

        if (!string.IsNullOrEmpty(deviceToken))
            user.DeviceToken = deviceToken;

        if (avatar != null)
        {
            user.Avatar = await _fileUpload.UploadAsync(avatar);
        }

        user.UpdatedAt = DateTime.UtcNow;

        var result = await _userManager.UpdateAsync(user);
        if (!result.Succeeded)
        {
            var firstError = result.Errors.Select(e => e.Description).FirstOrDefault();
            return BadRequest(Response<string>.Failure(firstError));
        }

        return Ok(Response<string>.Success("User updated successfully"));
    }
    public string GenerateOtp()
    {
        var random = new Random();
        return random.Next(100000, 999999).ToString();
    }
    private string GenerateRandomPassword(int length)
    {
        const string upper = "ABCDEFGHIJKLMNOPQRSTUVWXYZ";
        const string lower = "abcdefghijklmnopqrstuvwxyz";
        const string digits = "0123456789";
        const string special = "!@#$%^&*?";

        var random = new Random();

        var passwordChars = new List<char>
        {
            upper[random.Next(upper.Length)],
            lower[random.Next(lower.Length)],
            digits[random.Next(digits.Length)],
            special[random.Next(special.Length)]
        };

        string allChars = upper + lower + digits + special;
        for (int i = 4; i < length; i++)
        {
            passwordChars.Add(allChars[random.Next(allChars.Length)]);
        }

        return new string(passwordChars.OrderBy(x => random.Next()).ToArray());
    }

}
