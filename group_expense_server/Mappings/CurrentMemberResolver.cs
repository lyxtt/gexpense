using AutoMapper;
using QLCPN.DTOs;
using QLCPN.Models;

public class CurrentMemberResolver : IValueResolver<Group, GroupDto, GroupMemberDto>
{
  private readonly IMapper _mapper;

  public CurrentMemberResolver(IMapper mapper)
  {
    _mapper = mapper;
  }

  public GroupMemberDto Resolve(Group source, GroupDto destination, GroupMemberDto destMember, ResolutionContext context)
  {
    if (!context.Items.TryGetValue("UserId", out var userIdObj))
      return null;

    var userId = userIdObj?.ToString();
    var currentMember = source.GroupMembers.FirstOrDefault(gm => gm.UserId == userId);

    if (currentMember == null) return null;

    return _mapper.Map<GroupMemberDto>(currentMember);
  }
}
