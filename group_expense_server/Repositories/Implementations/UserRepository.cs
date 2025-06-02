using QLCPN.Data;
using QLCPN.Models;
using QLCPN.Repositories.Interfaces;

namespace QLCPN.Repositories.Implementations
{
    public class UserRepository: GenericRepository<User>, IUserRepository
    {
        public UserRepository(GroupExpenseManagementContext gemDBContext)
            : base(gemDBContext) { }
    }
}
