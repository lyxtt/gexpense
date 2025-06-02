using QLCPN.DTOs;
using QLCPN.Models;
using System.Linq.Expressions;

namespace QLCPN.Repositories.Interfaces
{
    public interface IGenericRepository<T> where T : class
    {
        public Task<List<T>> GetAllAsync();
        public Task<T?> FindByCondition(Expression<Func<T, bool>> predicate, bool tracked = true);
        public Task AddAsync(T entity);
        public Task UpdateAsync(T entity);
        public Task DeleteAsync(T entity);

    }
}
