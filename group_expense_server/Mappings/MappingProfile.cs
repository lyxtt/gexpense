using System;
using AutoMapper;
using QLCPN.DTOs;
using QLCPN.Models;

namespace QLCPN.Mappings;

public class MappingProfile : Profile
{
    public MappingProfile()
    {
        CreateMap<GroupMember, GroupMemberDto>()
            .ForMember(dest => dest.UserName, opt => opt.MapFrom(src => src.User.UserName));
        CreateMap<Group, GroupDto>()
            .ForMember(dest => dest.CurrentMember, opt => opt.MapFrom<CurrentMemberResolver>());
        // CreateMap<Group, GroupDto>()
        //     .ForMember(dest => dest.CurrentMember, opt => opt.MapFrom((src, dest, destMember, context) =>
        //     {
        //         var userId = context.Items["UserId"] as Guid?;
        //         return src.GroupMembers.FirstOrDefault(gm => gm.UserId == userId.ToString());
        //     }));

        CreateMap<GroupMemberDto, GroupMember>();
        CreateMap<GroupDto, Group>();
        CreateMap<FundContribution, FundContributionDto>().ReverseMap();
        CreateMap<Funding, FundingDto>().ReverseMap();
        CreateMap<IncomeExpense, ExpenseDto>()
            .ForMember(dest => dest.Avatar, opt => opt.MapFrom(src => src.Member.User.Avatar))
            .ForMember(dest => dest.CategoryName, opt => opt.MapFrom(src => src.Category.Name));
        CreateMap<ExpenseDto, IncomeExpense>();
        CreateMap<User, UserDto>().ReverseMap();
        CreateMap<Category, CategoryDto>().ReverseMap();
        CreateMap<Message, MessageDto>();

        CreateMap<Medium, MediaDto>();

        CreateMap<MessageLike, MessagelikeDto>()
            .ForMember(dest => dest.Message, opt => opt.MapFrom(src => src.MessageId));

        CreateMap<MessageDto, Message>()
        .ForMember(dest => dest.MessageLikes, opt => opt.Ignore()) // ignore likes when sending
        .ForMember(dest => dest.Id, opt => opt.Ignore())           // ignore Id so EF can generate it
        .ForMember(dest => dest.CreatedAt, opt => opt.Ignore());   // set manually

        CreateMap<MediaDto, Medium>();


    }
}