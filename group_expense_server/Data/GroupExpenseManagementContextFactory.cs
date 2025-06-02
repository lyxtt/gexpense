using System;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Design;

namespace QLCPN.Data;

public class GroupExpenseManagementContextFactory : IDesignTimeDbContextFactory<GroupExpenseManagementContext>
{
  public GroupExpenseManagementContext CreateDbContext(string[] args)
  {
    var configuration = new ConfigurationBuilder()
        .SetBasePath(Directory.GetCurrentDirectory())
        .AddJsonFile("appsettings.json") // hoặc "appsettings.Development.json"
        .Build();

    var optionsBuilder = new DbContextOptionsBuilder<GroupExpenseManagementContext>();
    var connectionString = configuration.GetConnectionString("DefaultConnection");

    optionsBuilder.UseNpgsql(connectionString);

    return new GroupExpenseManagementContext(optionsBuilder.Options);
  }
}
