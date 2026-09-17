using Microsoft.EntityFrameworkCore;
using Spotly.Core.Entities;

namespace Spotly.Infrastructure.Data;

public class AppDbContext : DbContext
{
    public AppDbContext(DbContextOptions<AppDbContext> options) : base(options) { }

    public DbSet<User> Users { get; set; } = null!;
    public DbSet<Place> Places { get; set; } = null!;
    public DbSet<RefreshToken> RefreshTokens { get; set; } = null!;
    public DbSet<MediaAsset> MediaAssets { get; set; } = null!;
    public DbSet<Review> Reviews { get; set; } = null!;
    public DbSet<ReviewMedia> ReviewMedias { get; set; } = null!;
    public DbSet<VisitedPlace> VisitedPlaces { get; set; } = null!;
    public DbSet<Collection> Collections { get; set; } = null!;
    public DbSet<CollectionPlace> CollectionPlaces { get; set; } = null!;
    public DbSet<Follow> Follows { get; set; } = null!;
    public DbSet<Moment> Moments { get; set; } = null!;
    public DbSet<PlaceHighlight> PlaceHighlights { get; set; } = null!;
    public DbSet<Notification> Notifications { get; set; } = null!;
    public DbSet<Report> Reports { get; set; } = null!;

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        base.OnModelCreating(modelBuilder);
        modelBuilder.HasPostgresExtension("postgis");
        modelBuilder.HasPostgresExtension("pg_trgm"); 

        modelBuilder.Entity<User>(entity =>
        {
            entity.HasKey(e => e.Id);
            entity.HasIndex(e => e.Email).IsUnique();
            entity.Property(e => e.Email).IsRequired();
            entity.Property(e => e.PasswordHash).IsRequired();
            entity.Property(e => e.Role).HasDefaultValue("user");
            entity.Property(e => e.PersonalityTagsJson).HasColumnType("text");
        });

        modelBuilder.Entity<Place>(entity =>
        {
            entity.HasKey(e => e.Id);
            entity.Property(e => e.Name).IsRequired().HasMaxLength(200);
            entity.Property(e => e.Category).IsRequired();
            
<<<<<<< HEAD
            
=======
           
>>>>>>> f75efdc4971c21d83d1e11fb915c235051d3bd78
            entity.Property(e => e.Location).HasColumnType("geography(Point, 4326)");
            
            
            entity.HasIndex(e => e.Location).HasMethod("gist");
            
            
            entity.HasIndex(e => e.Name).HasMethod("gin").HasOperators("gin_trgm_ops");

            
            entity.HasGeneratedTsVectorColumn(
                p => p.SearchVector!,
                "english",
                p => new { p.Name, Description = p.Description! })
                .HasIndex(p => p.SearchVector)
                .HasMethod("GIN");

            entity.HasOne(e => e.Creator)
                .WithMany()
                .HasForeignKey(e => e.CreatedBy)
                .OnDelete(DeleteBehavior.Restrict);

            
            entity.HasMany(e => e.Photos)
                .WithOne(e => e.Place)
                .HasForeignKey(e => e.PlaceId)
                .OnDelete(DeleteBehavior.SetNull);
        });

        modelBuilder.Entity<PlaceHighlight>(entity =>
        {
            entity.HasKey(e => e.Id);
            entity.HasOne(e => e.Place)
                .WithMany(e => e.Highlights)
                .HasForeignKey(e => e.PlaceId)
                .OnDelete(DeleteBehavior.Cascade);
        });

        modelBuilder.Entity<RefreshToken>(entity =>
        {
            entity.HasKey(e => e.Id);
            entity.HasIndex(e => e.TokenHash).IsUnique();

            entity.HasOne(e => e.User)
                .WithMany()
                .HasForeignKey(e => e.UserId)
                .OnDelete(DeleteBehavior.Cascade);
        });

        modelBuilder.Entity<Review>(entity =>
        {
            entity.HasKey(e => e.Id);
            entity.HasIndex(e => new { e.UserId, e.PlaceId }).IsUnique();
        });

        modelBuilder.Entity<ReviewMedia>(entity =>
        {
            entity.HasKey(e => new { e.ReviewId, e.MediaAssetId });
            entity.HasOne(e => e.Review)
                .WithMany(e => e.Media)
                .HasForeignKey(e => e.ReviewId)
                .OnDelete(DeleteBehavior.Cascade);
            entity.HasOne(e => e.MediaAsset)
                .WithMany()
                .HasForeignKey(e => e.MediaAssetId)
                .OnDelete(DeleteBehavior.Cascade);
        });

        modelBuilder.Entity<VisitedPlace>(entity =>
        {
            entity.HasKey(e => new { e.UserId, e.PlaceId });
        });

        modelBuilder.Entity<Collection>(entity =>
        {
            entity.HasKey(e => e.Id);
            entity.Property(e => e.Name).IsRequired().HasMaxLength(100);
        });

        modelBuilder.Entity<CollectionPlace>(entity =>
        {
            entity.HasKey(e => new { e.CollectionId, e.PlaceId });
        });

        modelBuilder.Entity<Follow>(entity =>
        {
            entity.HasKey(e => new { e.FollowerId, e.FolloweeId });
            entity.HasOne(e => e.Follower)
                .WithMany()
                .HasForeignKey(e => e.FollowerId)
                .OnDelete(DeleteBehavior.Restrict);
            entity.HasOne(e => e.Followee)
                .WithMany()
                .HasForeignKey(e => e.FolloweeId)
                .OnDelete(DeleteBehavior.Cascade);
            entity.ToTable(t => t.HasCheckConstraint("CK_Follow_NotSelf", "FollowerId\" <> \"FolloweeId\""));
        });

        modelBuilder.Entity<Moment>(entity =>
        {
            entity.HasKey(e => e.Id);
            entity.Property(e => e.Caption).HasMaxLength(280);
        });

        modelBuilder.Entity<Notification>(entity =>
        {
            entity.HasKey(e => e.Id);
            entity.HasOne(e => e.User).WithMany().HasForeignKey(e => e.UserId);
        });

        modelBuilder.Entity<Report>(entity =>
        {
            entity.HasKey(e => e.Id);
            entity.Property(e => e.TargetType).IsRequired();
            entity.HasOne(e => e.Reporter)
                .WithMany()
                .HasForeignKey(e => e.ReporterId)
                .OnDelete(DeleteBehavior.Restrict);
            entity.HasIndex(e => new { e.TargetType, e.Status });
        });
    }
}
