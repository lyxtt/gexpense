using System;
using System.Net;
using Microsoft.EntityFrameworkCore;
using QLCPN.Data;
using QLCPN.Hubs;
using QLCPN.Models;
using QLCPN.Services;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.IdentityModel.Tokens;
using System.Text;
using QLCPN.Services.Interfaces;
using QLCPN.Mappings;
using QLCPN.Services.Implementations;
using Amazon.S3;
using Amazon.Runtime;
using Amazon;
using Hangfire;
using Hangfire.PostgreSql;


var builder = WebApplication.CreateBuilder(args);
builder.Services.AddCors(options => options.AddPolicy("CorsPolicy", policy =>
{
    policy.WithOrigins("http://localhost:5021", "https://14.225.254.125:5021", "http://192.168.1.10:5021")
          .AllowAnyHeader()
          .AllowAnyMethod()
        .AllowCredentials();
}));
var JwtSetting = builder.Configuration.GetSection("JWTSetting");

builder.Services.AddDbContext<GroupExpenseManagementContext>(options =>
    options.UseNpgsql(builder.Configuration.GetConnectionString("DefaultConnection")));
// Add services to the container.
builder.Services.AddControllers();
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen();
builder.Services.AddSingleton<IAmazonS3>(sp =>
{
    var config = builder.Configuration.GetSection("AWS");
    var credentials = new BasicAWSCredentials(config["AccessKey"], config["SecretKey"]);
    var region = RegionEndpoint.GetBySystemName(config["Region"]);

    return new AmazonS3Client(credentials, region);
});
builder.Services.AddAutoMapper(typeof(MappingProfile));
builder.Services.AddSingleton<FileUpload>();
builder.Services.AddTransient<IEmailService, EmailService>();
builder.Services.AddScoped<FcmService>();
builder.Services.AddScoped<INotificationService, NotificationService>();
builder.Services.AddScoped<IGroupMemberService, GroupMemberService>();
builder.Services.AddScoped<IGroupService, GroupService>();
builder.Services.AddScoped<IFundingService, FundingService>();
builder.Services.AddScoped<IExpenseService, ExpenseService>();
builder.Services.AddScoped<IChatService, ChatService>();
builder.Services.AddScoped<AlertService>();

builder.Services.AddIdentityCore<User>()
.AddEntityFrameworkStores<GroupExpenseManagementContext>()
.AddDefaultTokenProviders();

builder.Services.AddScoped<ITokenService, TokenService>();

builder.Services.AddAuthentication(opt =>
{
    opt.DefaultAuthenticateScheme = JwtBearerDefaults.AuthenticationScheme;
    opt.DefaultChallengeScheme = JwtBearerDefaults.AuthenticationScheme;
    opt.DefaultScheme = JwtBearerDefaults.AuthenticationScheme;
}).AddJwtBearer((option) =>
{
    option.SaveToken = true;
    option.RequireHttpsMetadata = false;
    option.TokenValidationParameters = new TokenValidationParameters
    {
        ValidateIssuerSigningKey = true,
        IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(JwtSetting["SecurityKey"]!)),
        ValidateIssuer = false,
        ValidateAudience = false,
    };
    option.Authority = "Authority URL";
    option.Events = new JwtBearerEvents
    {
        OnMessageReceived = context =>
        {
            var accessToken = context.Request.Query["access_token"];
            var path = context.HttpContext.Request.Path;
            if (!string.IsNullOrEmpty(accessToken) && path.StartsWithSegments("/hubs/main"))
            {
                context.Token = accessToken;
            }
            return Task.CompletedTask;
        }
    };
});

builder.Services.AddHangfire(config =>
{
    config.UsePostgreSqlStorage(options =>
    {
        options.UseNpgsqlConnection(builder.Configuration.GetConnectionString("DefaultConnection"));
    });
});
builder.Services.AddHangfireServer();
builder.WebHost.ConfigureKestrel(options =>
{
    options.Listen(IPAddress.Any, 5021);
});

// Cấu hình SignalR
builder.Services.AddSignalR();

var app = builder.Build();

// Swagger (hiển thị khi phát triển)
if (app.Environment.IsDevelopment())
{
    app.UseSwagger();
    app.UseSwaggerUI();
}

app.UseHttpsRedirection();

app.UseStaticFiles();

app.UseRouting();

app.UseCors("CorsPolicy");

app.UseAuthentication();
app.UseAuthorization();
app.UseHangfireDashboard("/dashboard");
app.MapHub<MainHub>("/hubs/main");
RecurringJob.AddOrUpdate<AlertService>(
    "check-fund-deadlines",
    service => service.CheckAndSendRemindersAsync(),
    Cron.Daily // chạy mỗi ngày 0h
);
RecurringJob.AddOrUpdate<IChatService>(
    "clean-old-messages",
    service => service.CleanupOldMessagesAsync(),
    Cron.Daily // chạy mỗi ngày 0h
);
// API Controllers
app.MapControllers();

// Run app
app.Run();
