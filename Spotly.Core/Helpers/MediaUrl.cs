using System;

namespace Spotly.Core.Helpers;

public static class MediaUrl
{
    public static string? Resolve(string? cdnBaseUrl, string? key)
    {
        if (string.IsNullOrWhiteSpace(key) || string.IsNullOrWhiteSpace(cdnBaseUrl))
        {
            return key;
        }

        return $"{cdnBaseUrl.TrimEnd('/')}/{key}";
    }
}