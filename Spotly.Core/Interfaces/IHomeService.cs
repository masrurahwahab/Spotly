using System;
using System.Threading.Tasks;
using Spotly.Core.DTOs;

namespace Spotly.Core.Interfaces;

public interface IHomeService
{
    Task<HomeFeedDto> GetHomeFeedAsync(Guid? requesterId);
}