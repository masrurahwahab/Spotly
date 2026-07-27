using FluentValidation;
using Spotly.Core.DTOs.Auth;

namespace Spotly.Core.Validators;

public class RefreshRequestValidator : AbstractValidator<RefreshRequest>
{
    public RefreshRequestValidator()
    {
        RuleFor(x => x.RefreshToken).NotEmpty();
    }
}
