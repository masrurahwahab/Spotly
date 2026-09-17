using System;
using System.IO;
using System.Threading.Tasks;

namespace Spotly.Core.Interfaces;

public interface IObjectStorageService
{
    Task<string> GeneratePresignedUploadUrlAsync(string fileKey, string mimeType, int expiryMinutes = 10);
    Task DeleteObjectAsync(string fileKey);
    Task PutObjectAsync(string fileKey, byte[] data, string mimeType);
    Task<Stream?> GetObjectStreamAsync(string fileKey);
}
