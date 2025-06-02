using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Identity.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore;
using QLCPN.Models;

namespace QLCPN.Data;

public partial class GroupExpenseManagementContext : IdentityUserContext<User>
{
    public GroupExpenseManagementContext(DbContextOptions<GroupExpenseManagementContext> options)
        : base(options)
    {
    }
    public virtual DbSet<Category> Categories { get; set; }
    public virtual DbSet<Group> Groups { get; set; }
    public virtual DbSet<GroupCategory> GroupCategories { get; set; }
    public virtual DbSet<GroupMember> GroupMembers { get; set; }
    public virtual DbSet<Funding> Fundings { get; set; }
    public virtual DbSet<FundContribution> FundContributions { get; set; }
    public virtual DbSet<IncomeExpense> IncomeExpenses { get; set; }
    public virtual DbSet<Medium> Media { get; set; }
    public virtual DbSet<Message> Messages { get; set; }
    public virtual DbSet<MessageLike> MessageLikes { get; set; }
    public virtual DbSet<MessageRead> MessageReads { get; set; }
    public virtual DbSet<Notification> Notifications { get; set; }

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<User>(entity =>
        {
            entity.ToTable("Users");
            entity.Property(e => e.Id).HasColumnName("id");
            entity.Property(e => e.UserName).HasColumnName("userName");
            entity.Property(e => e.Email).HasColumnName("email");
        });
        // GroupCategory -> Category
        modelBuilder.Entity<GroupCategory>()
            .HasOne(c => c.Category)
            .WithMany(g => g.GroupCategories)
            .HasForeignKey(c => c.CategoryId)
            .OnDelete(DeleteBehavior.Cascade);

        // GroupMember -> Group
        modelBuilder.Entity<GroupMember>()
            .HasOne(gm => gm.Group)
            .WithMany(g => g.GroupMembers)
            .HasForeignKey(gm => gm.GroupId)
            .OnDelete(DeleteBehavior.Cascade);

        // GroupMember -> User
        modelBuilder.Entity<GroupMember>()
            .HasOne(gm => gm.User)
            .WithMany(u => u.GroupMembers)
            .HasForeignKey(gm => gm.UserId)
            .OnDelete(DeleteBehavior.Cascade);

        // IncomeExpense -> GroupMember
        modelBuilder.Entity<IncomeExpense>()
            .HasOne(ie => ie.Member)
            .WithMany(gm => gm.IncomeExpenseMembers)
            .HasForeignKey(ie => ie.MemberId)
            .OnDelete(DeleteBehavior.Cascade);

        // IncomeExpense -> User
        modelBuilder.Entity<IncomeExpense>()
            .HasOne(ie => ie.User)
            .WithMany(u => u.IncomeExpenses)
            .HasForeignKey(ie => ie.UserId)
            .OnDelete(DeleteBehavior.Cascade);

        // IncomeExpense -> Group
        modelBuilder.Entity<IncomeExpense>()
            .HasOne(ie => ie.Group)
            .WithMany(g => g.IncomeExpenses)
            .HasForeignKey(ie => ie.GroupId)
            .OnDelete(DeleteBehavior.Cascade);

        // IncomeExpense -> CategoryGroup
        modelBuilder.Entity<IncomeExpense>()
            .HasOne(ie => ie.Category)
            .WithMany(c => c.IncomeExpenses)
            .HasForeignKey(ie => ie.CategoryId)
            .OnDelete(DeleteBehavior.Cascade);

        // Funding -> Group
        modelBuilder.Entity<Funding>()
            .HasOne(f => f.Group)
            .WithMany(g => g.Fundings)
            .HasForeignKey(f => f.GroupId)
            .OnDelete(DeleteBehavior.Cascade);

        // FundingContribution -> Funding
        modelBuilder.Entity<FundContribution>()
            .HasOne(fc => fc.Funding)
            .WithMany(f => f.Contributions)
            .HasForeignKey(fc => fc.FundingId)
            .OnDelete(DeleteBehavior.Cascade);


        // FundContribution -> GroupMember
        modelBuilder.Entity<FundContribution>()
            .HasOne(fc => fc.Member)
            .WithMany(c => c.FundContributions)
            .HasForeignKey(fc => fc.MemberId)
            .OnDelete(DeleteBehavior.Cascade);

        // Medium -> Message
        modelBuilder.Entity<Medium>()
            .HasOne(m => m.Message)
            .WithMany(msg => msg.Media)
            .HasForeignKey(m => m.MessageId)
            .OnDelete(DeleteBehavior.Cascade);

        // Message -> Sender (User)
        modelBuilder.Entity<Message>()
            .HasOne(m => m.Sender)
            .WithMany(u => u.Messages)
            .HasForeignKey(m => m.SenderId)
            .OnDelete(DeleteBehavior.Cascade);
        // Message -> Group
        modelBuilder.Entity<Message>()
            .HasOne(m => m.ReceiverGroup)
            .WithMany(u => u.Messages)
            .HasForeignKey(m => m.GroupId)
            .OnDelete(DeleteBehavior.Cascade);
        // Message -> ParentMessage (Self-Reference)
        modelBuilder.Entity<Message>()
            .HasOne(m => m.ParentMessage)
            .WithMany(pm => pm.InverseParentMessage)
            .HasForeignKey(m => m.ParentMessageId)
            .OnDelete(DeleteBehavior.Cascade);

        // MessageLike -> Message
        modelBuilder.Entity<MessageLike>()
            .HasOne(ml => ml.Message)
            .WithMany(m => m.MessageLikes)
            .HasForeignKey(ml => ml.MessageId)
            .OnDelete(DeleteBehavior.Cascade);

        // MessageLike -> User
        modelBuilder.Entity<MessageLike>()
            .HasOne(ml => ml.User)
            .WithMany(u => u.MessageLikes)
            .HasForeignKey(ml => ml.UserId)
            .OnDelete(DeleteBehavior.Cascade);
        modelBuilder.Entity<MessageRead>()
            .HasOne(mr => mr.Message)
            .WithMany(m => m.MessageRead)
            .HasForeignKey(mr => mr.MessageId)
            .OnDelete(DeleteBehavior.Cascade);

        modelBuilder.Entity<MessageRead>()
            .HasOne(mr => mr.User)
            .WithMany(u => u.MessageReads)
            .HasForeignKey(mr => mr.UserId)
            .OnDelete(DeleteBehavior.Cascade);


        // Notification -> User
        modelBuilder.Entity<Notification>()
            .HasOne(n => n.User)
            .WithMany(u => u.Notifications)
            .HasForeignKey(n => n.UserId)
            .OnDelete(DeleteBehavior.Cascade);
        modelBuilder.Entity<Category>().HasData(
            new Category { Id = 1, Name = "Food", Icon = "58732", IsDefault = true },
            new Category { Id = 2, Name = "Transport", Icon = "58640", IsDefault = true },
            new Category { Id = 3, Name = "Housing", Icon = "59530", IsDefault = true },
            new Category { Id = 4, Name = "Entertainment", Icon = "59952", IsDefault = true },
            new Category { Id = 5, Name = "Shopping", Icon = "59532", IsDefault = true },
            new Category { Id = 6, Name = "Health", Icon = "58696", IsDefault = true }
        );
        // modelBuilder.Entity<GroupCategory>().HasData(
        //     new GroupCategory { Id = 7, CategoryId = 7, GroupId = 25 },
        //     new GroupCategory { Id = 8, CategoryId = 8, GroupId = 27 },
        //     new GroupCategory { Id = 9, CategoryId = 9, GroupId = 29 },
        //     new GroupCategory { Id = 10, CategoryId = 10, GroupId = 37 },
        //     new GroupCategory { Id = 11, CategoryId = 11, GroupId = 37 },
        //     new GroupCategory { Id = 12, CategoryId = 12, GroupId = 37 },
        //     new GroupCategory { Id = 13, CategoryId = 13, GroupId = 34 },
        //     new GroupCategory { Id = 14, CategoryId = 14, GroupId = 34 },
        //     new GroupCategory { Id = 15, CategoryId = 15, GroupId = 25 },
        //     new GroupCategory { Id = 16, CategoryId = 16, GroupId = 34 }
        // );
        // modelBuilder.Entity<User>().HasData(
        //     new User { Id = 1, Email = "alice@example.com", Username = "alice", Status = "active", CreatedAt = DateTime.Now },
        //     new User { Id = 2, Email = "bob@example.com", Username = "bob", Status = "active", CreatedAt = DateTime.Now },
        //     new User { Id = 3, Email = "charlie@example.com", Username = "charlie", Status = "active", CreatedAt = DateTime.Now }
        // );

        // modelBuilder.Entity<Conversation>().HasData(
        //     new Conversation { Id = 1, Subject = "Group Chat A", IsGroup = true },
        //     new Conversation { Id = 2, Subject = "Group Chat B", IsGroup = true },
        //     new Conversation { Id = 3, Subject = "Private Chat", IsGroup = false }
        // );

        // modelBuilder.Entity<Group>().HasData(
        //     new Group { Id = 1, Name = "Team Alpha", Status = "active", ConversationId = 1, CreatedAt = DateTime.Now },
        //     new Group { Id = 2, Name = "Team Beta", Status = "active", ConversationId = 2, CreatedAt = DateTime.Now },
        //     new Group { Id = 3, Name = "Project Z", Status = "active", ConversationId = null, CreatedAt = DateTime.Now }
        // );

        // modelBuilder.Entity<GroupMember>().HasData(
        //     new GroupMember { Id = 1, UserId = 1, GroupId = 1, Role = "Admin", Status = "active", JoinedAt = DateTime.Now },
        //     new GroupMember { Id = 2, UserId = 2, GroupId = 1, Role = "Member", Status = "active", JoinedAt = DateTime.Now },
        //     new GroupMember { Id = 3, UserId = 3, GroupId = 2, Role = "Admin", Status = "active", JoinedAt = DateTime.Now }
        // );

        // modelBuilder.Entity<ConversationMember>().HasData(
        //     new ConversationMember { Id = 1, ConversationId = 1, UserId = 1 },
        //     new ConversationMember { Id = 2, ConversationId = 1, UserId = 2 },
        //     new ConversationMember { Id = 3, ConversationId = 2, UserId = 3 }
        // );

        // modelBuilder.Entity<Message>().HasData(
        //     new Message { Id = 1, SenderId = 1, Content = "Hi team!", ConversationId = 1, SentAt = DateTime.Now },
        //     new Message { Id = 2, SenderId = 2, Content = "Hello!", ConversationId = 1, SentAt = DateTime.Now },
        //     new Message { Id = 3, SenderId = 3, Content = "Let's start", ConversationId = 2, SentAt = DateTime.Now }
        // );

        // modelBuilder.Entity<MessageLike>().HasData(
        //     new MessageLike { Id = 1, MessageId = 1, UserId = 2, LikeAt = DateTime.Now },
        //     new MessageLike { Id = 2, MessageId = 1, UserId = 3, LikeAt = DateTime.Now },
        //     new MessageLike { Id = 3, MessageId = 2, UserId = 1, LikeAt = DateTime.Now }
        // );

        // modelBuilder.Entity<Medium>().HasData(
        //     new Medium { Id = 1, MessageId = 1, Type = "image", Url = "https://example.com/img1.png", CreatedAt = DateTime.Now },
        //     new Medium { Id = 2, MessageId = 2, Type = "file", Url = "https://example.com/file1.pdf", CreatedAt = DateTime.Now },
        //     new Medium { Id = 3, MessageId = 3, Type = "image", Url = "https://example.com/img2.png", CreatedAt = DateTime.Now }
        // );

        // modelBuilder.Entity<Category>().HasData(
        //     new Category { Id = 1, GroupId = 1, Name = "Food", Status = "active" },
        //     new Category { Id = 2, GroupId = 1, Name = "Travel", Status = "active" },
        //     new Category { Id = 3, GroupId = 2, Name = "Supplies", Status = "active" }
        // );

        // modelBuilder.Entity<IncomeExpense>().HasData(
        //     new IncomeExpense { Id = 1, MemberId = 1, CategoryId = 1, Type = "expense", Title = "Lunch", Amount = 50, Currency = "USD", CreatedAt = DateTime.Now },
        //     new IncomeExpense { Id = 2, MemberId = 2, CategoryId = 2, Type = "expense", Title = "Taxi", Amount = 20, Currency = "USD", CreatedAt = DateTime.Now },
        //     new IncomeExpense { Id = 3, MemberId = 3, CategoryId = 3, Type = "income", Title = "Donation", Amount = 100, Currency = "USD", CreatedAt = DateTime.Now }
        // );

        // modelBuilder.Entity<FundContribution>().HasData(
        //     new FundContribution { Id = 1, MemberId = 1, Title = "Initial Fund", Type = "cash", Amount = 100, Currency = "USD", Description = "Startup", ContributionDate = DateTime.Now },
        //     new FundContribution { Id = 2, MemberId = 2, Title = "Extra Fund", Type = "cash", Amount = 50, Currency = "USD", Description = "Support", ContributionDate = DateTime.Now },
        //     new FundContribution { Id = 3, MemberId = 3, Title = "Backup Fund", Type = "cash", Amount = 70, Currency = "USD", Description = "Reserve", ContributionDate = DateTime.Now }
        // );

        foreach (var entityType in modelBuilder.Model.GetEntityTypes())
        {
            var createdAtProperty = entityType.FindProperty("CreatedAt");
            if (createdAtProperty != null && createdAtProperty.ClrType == typeof(DateTime))
            {
                createdAtProperty.SetDefaultValueSql("CURRENT_TIMESTAMP");
            }
            var updatedAtProperty = entityType.FindProperty("UpdatedAt");
            if (updatedAtProperty != null && updatedAtProperty.ClrType == typeof(DateTime))
            {
                updatedAtProperty.SetDefaultValueSql("CURRENT_TIMESTAMP");
            }
        }
        base.OnModelCreating(modelBuilder);
    }

}
