using Microsoft.EntityFrameworkCore;
using QLCPN.Data;
using QLCPN.Repositories.Interfaces;
using System.Linq.Expressions;

namespace QLCPN.Repositories.Implementations
{
    public class GenericRepository<T> : IGenericRepository<T> where T : class
    {
        private readonly GroupExpenseManagementContext _gemDBcontext;
        public GenericRepository(GroupExpenseManagementContext gemDBcontext)
        {
            _gemDBcontext = gemDBcontext;
        }

        public async Task AddAsync(T entity)
        {
            await _gemDBcontext.Set<T>().AddAsync(entity);
            await _gemDBcontext.SaveChangesAsync();
        }
        public async Task DeleteAsync(T entity)
        {
            _gemDBcontext.Set<T>().Remove(entity);
            await _gemDBcontext.SaveChangesAsync();

        }

        public async Task<T?> FindByCondition(Expression<Func<T, bool>> predicate, bool tracked = true)
        {
            IQueryable<T> query = _gemDBcontext.Set<T>();
            if (!tracked)
            {
                query.AsNoTracking();
            }
            return await query.FirstOrDefaultAsync(predicate);
        }

        public async Task<List<T>> GetAllAsync()
        {
            return await _gemDBcontext.Set<T>().AsNoTracking().ToListAsync();
        }

        public async Task UpdateAsync(T entity)
        {
            _gemDBcontext.Set<T>().Update(entity);
            await _gemDBcontext.SaveChangesAsync();
        }
    }
}
