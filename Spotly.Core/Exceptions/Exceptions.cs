using System;
using System.Net;

namespace Spotly.Core.Exceptions;

public class SpotlyException : Exception
{
    public HttpStatusCode StatusCode { get; }
    public string Code { get; }
    
    public SpotlyException(string message, string code, HttpStatusCode statusCode = HttpStatusCode.BadRequest) 
        : base(message)
    {
        Code = code;
        StatusCode = statusCode;
    }
}

public class NotFoundException : SpotlyException
{
    public NotFoundException(string message) : base(message, "not_found", HttpStatusCode.NotFound) { }
}

public class ConflictException : SpotlyException
{
    public object? ExistingId { get; }
    public ConflictException(string message, object? existingId = null) : base(message, "conflict", HttpStatusCode.Conflict) 
    {
        ExistingId = existingId;
    }
}

public class UnauthorizedException : SpotlyException
{
    public UnauthorizedException(string message) : base(message, "unauthorized", HttpStatusCode.Unauthorized) { }
}

public class BadRequestException : SpotlyException
{
    public BadRequestException(string message) : base(message, "bad_request", HttpStatusCode.BadRequest) { }
}

public class ForbiddenException : SpotlyException
{
    public ForbiddenException(string message) : base(message, "forbidden", HttpStatusCode.Forbidden) { }
}
