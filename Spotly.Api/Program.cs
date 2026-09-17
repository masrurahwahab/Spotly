using System.Security.Claims;
using System.Text;
using Spotly.Core.Entities;
using Amazon;
using Amazon.Extensions.NETCore.Setup;
using Amazon.S3;
using FluentValidation;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.RateLimiting;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using Microsoft.IdentityModel.Tokens;
using Spotly.Api.Middleware;
using Spotly.Api.Providers;
using Spotly.Api.Settings;
using Spotly.Core.Interfaces;
using Spotly.Core.Services;
using Spotly.Core.Settings;
using Spotly.Core.Validators;
using Spotly.Infrastructure.Data;
using Spotly.Infrastructure.Repositories;
using Spotly.Infrastructure.Services;
using SharpGrip.FluentValidation.AutoValidation.Mvc.Extensions;

var builder = WebApplication.CreateBuilder(args);


builder.Services.Configure<JwtSettings>(builder.Configuration.GetSection(JwtSettings.SectionName));
builder.Services.Configure<ObjectStorageSettings>(builder.Configuration.GetSection("ObjectStorage"));


var osSettings = builder.Configuration.GetSection("ObjectStorage").Get<ObjectStorageSettings>();
var osRegion = string.IsNullOrWhiteSpace(osSettings!.Region) || osSettings.Region == "auto"
    ? "us-east-1"
    : osSettings.Region;
var s3Config = new AmazonS3Config
{
    RegionEndpoint = RegionEndpoint.GetBySystemName(osRegion)
};

if (!string.IsNullOrEmpty(osSettings.Endpoint))
{
    s3Config.ServiceURL = osSettings.Endpoint;
    s3Config.ForcePathStyle = true;
}

builder.Services.AddSingleton<IAmazonS3>(new AmazonS3Client(
    new Amazon.Runtime.BasicAWSCredentials(osSettings.AccessKey, osSettings.SecretKey),
    s3Config));


builder.Services.AddDbContext<AppDbContext>(options =>
{
    options.UseNpgsql(builder.Configuration.GetConnectionString("DefaultConnection"),
        o => o.UseNetTopologySuite());
});


builder.Services.AddScoped<IUserRepository, UserRepository>();
builder.Services.AddScoped<IPlaceRepository, PlaceRepository>();
builder.Services.AddScoped<IRefreshTokenRepository, RefreshTokenRepository>();
builder.Services.AddScoped<IMediaRepository, MediaRepository>();
builder.Services.AddScoped<IReviewRepository, ReviewRepository>();
builder.Services.AddScoped<IVisitedPlaceRepository, VisitedPlaceRepository>();
builder.Services.AddScoped<IFollowRepository, FollowRepository>();
builder.Services.AddScoped<ICollectionRepository, CollectionRepository>();
builder.Services.AddScoped<IMomentRepository, MomentRepository>();
builder.Services.AddScoped<INotificationRepository, NotificationRepository>();
builder.Services.AddScoped<IAdminRepository, AdminRepository>();
builder.Services.AddScoped<EngagementService>();
builder.Services.AddScoped<IReviewService>(sp => sp.GetRequiredService<EngagementService>());
builder.Services.AddScoped<IVisitedPlaceService>(sp => sp.GetRequiredService<EngagementService>());
builder.Services.AddScoped<ICollectionService>(sp => sp.GetRequiredService<EngagementService>());

builder.Services.AddScoped<ISocialService, SocialService>();
builder.Services.AddScoped<INotificationService, NotificationService>();
builder.Services.AddScoped<IAuthService, AuthService>();
builder.Services.AddScoped<IPlaceService, PlaceService>();
builder.Services.AddScoped<IMediaService, MediaService>();
builder.Services.AddScoped<IProfileService, ProfileService>();
builder.Services.AddScoped<IMomentService, MomentService>();
builder.Services.AddScoped<IHomeService, HomeService>();
builder.Services.AddScoped<IAdminService, AdminService>();
builder.Services.AddScoped<IObjectStorageService, ObjectStorageService>();
builder.Services.AddHostedService<MediaCleanupService>();

builder.Services.AddSingleton<IPasswordHasher, PasswordHasher>();
builder.Services.AddSingleton<IJwtProvider, JwtProvider>();

builder.Services.AddScoped<ISearchService, SearchService>();
builder.Services.AddScoped<IMapService, MapService>();
builder.Services.AddHttpClient<IGeocodingService, MapboxGeocodingService>();


builder.Services.AddRateLimiter(options =>
{
    options.AddFixedWindowLimiter("media_presign", opt =>
    {
        opt.Window = TimeSpan.FromMinutes(10);
        opt.PermitLimit = 20;
        opt.QueueLimit = 0;
    });
});


builder.Services.AddValidatorsFromAssemblyContaining<RegisterRequestValidator>();


builder.Services.AddControllers();




var redisConnectionString = builder.Configuration["Redis:ConnectionString"] ?? "localhost:6379";
var redisAvailable = TryConnectRedis(redisConnectionString);

var signalR = builder.Services.AddSignalR(options =>
{
    
    options.KeepAliveInterval = TimeSpan.FromSeconds(15);
});
if (redisAvailable)
{
    signalR.AddStackExchangeRedis(redisConnectionString, options =>
    {
        options.Configuration.ChannelPrefix = StackExchange.Redis.RedisChannel.Literal("spotly:");
    });
    Console.WriteLine($"[INFO] Redis detected at {redisConnectionString} — distributed cache + realtime backplane enabled.");

    builder.Services.AddStackExchangeRedisCache(options =>
    {
        options.Configuration = redisConnectionString;
        options.InstanceName = "spotly:";
    });
}
else
{
    Console.WriteLine("[WARN] Redis is unreachable — falling back to in-memory cache and single-instance realtime hub (non-fatal).");
    builder.Services.AddDistributedMemoryCache();
}
builder.Services.AddFluentValidationAutoValidation();

var corsOrigins = builder.Configuration.GetSection("Cors:AllowedOrigins").Get<string[]>()
    ?? Array.Empty<string>();

builder.Services.AddCors(options =>
{
    options.AddPolicy("spotlyFrontend", policy =>
    {
        if (corsOrigins.Length > 0)
        {
            policy.WithOrigins(corsOrigins)
                  .AllowAnyHeader()
                  .AllowAnyMethod()
                  .AllowCredentials();
        }
        else
        {
            
            
            policy.SetIsOriginAllowed(_ => true)
                  .AllowAnyHeader()
                  .AllowAnyMethod()
                  .AllowCredentials();
        }
    });
});


var jwtSettings = builder.Configuration.GetSection(JwtSettings.SectionName).Get<JwtSettings>();
builder.Services.AddAuthentication(options =>
{
    options.DefaultAuthenticateScheme = JwtBearerDefaults.AuthenticationScheme;
    options.DefaultChallengeScheme = JwtBearerDefaults.AuthenticationScheme;
})
.AddJwtBearer(options =>
{
    options.TokenValidationParameters = new TokenValidationParameters
    {
        ValidateIssuer = true,
        ValidateAudience = true,
        ValidateLifetime = true,
        ValidateIssuerSigningKey = true,
        ValidIssuer = jwtSettings!.Issuer,
        ValidAudience = jwtSettings.Audience,
        IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(jwtSettings.Secret)),
        ClockSkew = TimeSpan.Zero,
        RoleClaimType = "role"
    };

    options.Events = new Microsoft.AspNetCore.Authentication.JwtBearer.JwtBearerEvents
    {
        OnMessageReceived = context =>
        {
            
            
            var accessToken = context.Request.Query["access_token"];
            var path = context.HttpContext.Request.Path;
            if (!string.IsNullOrEmpty(accessToken) &&
                path.StartsWithSegments("/hubs"))
            {
                context.Token = accessToken;
            }
            return Task.CompletedTask;
        },
        OnTokenValidated = async context =>
        {
            
            var logger = context.HttpContext.RequestServices.GetRequiredService<ILogger<Program>>();
            var claims = context.Principal?.Claims?.ToList() ?? new List<Claim>();
            logger.LogDebug("[JWT Claims: {Claims}]", string.Join(",", claims.Select(c => $"{c.Type}={c.Value}")));
            
            var userIdClaim = context.Principal?.FindFirst(ClaimTypes.NameIdentifier)?.Value;
            if (Guid.TryParse(userIdClaim, out var userId))
            {
                var db = context.HttpContext.RequestServices.GetRequiredService<AppDbContext>();
                var user = await db.Users.AsNoTracking().FirstOrDefaultAsync(u => u.Id == userId);
                if (user == null || user.IsBanned)
                {
                    context.Fail("Login unavailable");
                    return;
                }
                logger.LogDebug("User {UserId} role in DB: {Role}", userId, user.Role);

                
                
                
                
                if (context.Principal?.Identity is ClaimsIdentity identity)
                {
                    identity.AddClaim(new Claim("role", user.Role));
                    logger.LogDebug("Injected role claim: {Role}", user.Role);
                }
            }
        }
    };
});

builder.Services.AddAuthorization(options =>
{
    
    options.AddPolicy("adminOnly", policy =>
        policy.RequireRole("admin", "mod"));
});
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen(c => 
{
    c.SwaggerDoc("v1", new() { Title = "Spotly API", Version = "v1" });
    c.AddSecurityDefinition("Bearer", new Microsoft.OpenApi.Models.OpenApiSecurityScheme
    {
        Description = "JWT Authorization header using the Bearer scheme. Example: \"Authorization: Bearer {token}\"",
        Name = "Authorization",
   
        In = Microsoft.OpenApi.Models.ParameterLocation.Header,
        Type = Microsoft.OpenApi.Models.SecuritySchemeType.ApiKey,
        Scheme = "Bearer"
    });
    c.AddSecurityRequirement(new Microsoft.OpenApi.Models.OpenApiSecurityRequirement
    {
        {
            new Microsoft.OpenApi.Models.OpenApiSecurityScheme
            {
                Reference = new Microsoft.OpenApi.Models.OpenApiReference
                {
                    Type = Microsoft.OpenApi.Models.ReferenceType.SecurityScheme,
                    Id = "Bearer"
                }
            },
            Array.Empty<string>()
        }
    });
});

var app = builder.Build();



if (app.Environment.IsDevelopment())
{
    using (var scope = app.Services.CreateScope())
    {
        var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
        var hasher = scope.ServiceProvider.GetRequiredService<IPasswordHasher>();
        if (!await db.Users.AnyAsync(u => u.Role == "admin"))
        {
            db.Users.Add(new User
            {
                Email = "admin@spotly.app",
                DisplayName = "Spotly Admin",
                PasswordHash = hasher.HashPassword("admin@123456"),
                Role = "admin"
            });
            await db.SaveChangesAsync();
            Console.WriteLine("Seeded default admin user: admin@spotly.app");
        }
    }
}

app.UseMiddleware<ExceptionHandlingMiddleware>();
app.UseRateLimiter();

if (app.Environment.IsDevelopment())
{
    app.UseSwagger();
    app.UseSwaggerUI();
}









app.UseCors("spotlyFrontend");

app.UseAuthentication();
app.UseAuthorization();

app.MapControllers();
app.MapHub<Spotly.Api.Hubs.RealtimeHub>("/hubs/realtime");






using (var scope = app.Services.CreateScope())
{
    try
    {
        var s3 = scope.ServiceProvider.GetRequiredService<IAmazonS3>();
        var bucketName = osSettings.BucketName;
        if (!await Amazon.S3.Util.AmazonS3Util.DoesS3BucketExistV2Async(s3, bucketName))
        {
            await s3.PutBucketAsync(new Amazon.S3.Model.PutBucketRequest { BucketName = bucketName });
            Console.WriteLine($"Object storage bucket created: {bucketName}");
        }

        
        
        try
        {
            var policy = "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Principal\":{\"AWS\":[\"*\"]},\"Action\":[\"s3:GetObject\"],\"Resource\":[\"arn:aws:s3:::" + bucketName + "/*\"]}]}";
            await s3.PutBucketPolicyAsync(new Amazon.S3.Model.PutBucketPolicyRequest
            {
                BucketName = bucketName,
                Policy = policy
            });
            Console.WriteLine($"Object storage bucket policy set to public-read: {bucketName}");
        }
        catch (Exception ex)
        {
            Console.WriteLine($"Could not set public-read bucket policy (non-fatal): {ex.Message}");
        }
    }
    catch (Exception ex)
    {
        
        
        Console.WriteLine($"[WARN] Object storage is unavailable at startup (non-fatal): {ex.Message}");
    }
}

await app.RunAsync();



static bool TryConnectRedis(string connectionString)
{
    try
    {
        var options = StackExchange.Redis.ConfigurationOptions.Parse(connectionString);
        options.AbortOnConnectFail = true;
        options.ConnectTimeout = 1500;
        options.SyncTimeout = 1500;
        using var muxer = StackExchange.Redis.ConnectionMultiplexer.Connect(options);
        return muxer.IsConnected;
    }
    catch
    {
        return false;
    }
}
