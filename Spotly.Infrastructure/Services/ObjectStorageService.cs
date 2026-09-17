using System;
using System.Threading.Tasks;
using Amazon.S3;
using Amazon.S3.Model;
using Microsoft.Extensions.Options;
using Spotly.Core.Interfaces;
using Spotly.Core.Settings;

namespace Spotly.Infrastructure.Services;

public class 
    ObjectStorageService : IObjectStorageService
{
    private readonly IAmazonS3 _s3Client;
    private readonly ObjectStorageSettings _settings;

    public ObjectStorageService(IAmazonS3 s3Client, IOptions<ObjectStorageSettings> settings)
    {
        _s3Client = s3Client;
        _settings = settings.Value;
    }

    public async Task<string> GeneratePresignedUploadUrlAsync(string fileKey, string mimeType, int expiryMinutes = 10)
    {
        var request = new GetPreSignedUrlRequest
        {
            BucketName = _settings.BucketName,
            Key = fileKey,
            Verb = HttpVerb.PUT,
            ContentType = mimeType,
            Expires = DateTime.UtcNow.AddMinutes(expiryMinutes)
        };

        return await _s3Client.GetPreSignedURLAsync(request);
    }

    public async Task DeleteObjectAsync(string fileKey)
    {
        var request = new DeleteObjectRequest
        {
            BucketName = _settings.BucketName,
            Key = fileKey
        };

        await _s3Client.DeleteObjectAsync(request);
    }

    public async Task PutObjectAsync(string fileKey, byte[] data, string mimeType)
    {
        using var stream = new MemoryStream(data);
        var request = new PutObjectRequest
        {
            BucketName = _settings.BucketName,
            Key = fileKey,
            InputStream = stream,
            ContentType = mimeType,
            DisablePayloadSigning = false
        };
        await _s3Client.PutObjectAsync(request);
    }

    public async Task<Stream?> GetObjectStreamAsync(string fileKey)
    {
        try
        {
            var response = await _s3Client.GetObjectAsync(new GetObjectRequest
            {
                BucketName = _settings.BucketName,
                Key = fileKey
            });
            return response.ResponseStream;
        }
        catch (Amazon.S3.AmazonS3Exception ex) when (ex.StatusCode == System.Net.HttpStatusCode.NotFound)
        {
            return null;
        }
    }
}
