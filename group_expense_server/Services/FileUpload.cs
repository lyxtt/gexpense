using System;
using Amazon.S3;
using Amazon.S3.Model;

namespace QLCPN.Services.Implementations;

public class FileUpload
{
  private readonly IAmazonS3 _s3Client;
  private readonly string _bucketName;

  public FileUpload(IAmazonS3 s3Client, IConfiguration config)
  {
    _s3Client = s3Client;
    _bucketName = config["AWS:BucketName"]!;
  }

  public async Task<string> UploadAsync(IFormFile file, string? oldFileUrl = null)
  {

    Console.WriteLine(oldFileUrl);
    //xoa avatar cu
    if (!string.IsNullOrEmpty(oldFileUrl))
    {
      var key = GetKeyFromUrl(oldFileUrl); // hàm tách key từ URL
      await _s3Client.DeleteObjectAsync(_bucketName, key);
    }

    var fileName = Guid.NewGuid().ToString() + Path.GetExtension(file.FileName);

    using var stream = file.OpenReadStream();
    Console.WriteLine(file.ContentType);
    var request = new PutObjectRequest
    {
      BucketName = _bucketName,
      Key = "uploads/" + fileName,
      InputStream = stream,
      ContentType = file.ContentType
    };

    await _s3Client.PutObjectAsync(request);


    string url = $"https://{_bucketName}.s3.ap-southeast-1.amazonaws.com/uploads/{fileName}";
    return url;
  }

  public async Task DeleteAsync(string url)
  {
    var key = GetKeyFromUrl(url);
    await _s3Client.DeleteObjectAsync(_bucketName, key);
    Console.WriteLine($"Delete {key}");
  }
  private string GetKeyFromUrl(string url)
  {
    var uri = new Uri(url);
    return uri.AbsolutePath.TrimStart('/');
  }
}
