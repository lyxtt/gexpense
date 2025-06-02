using System;

namespace QLCPN.Common;

public class Response<T>
{
  public bool IsSuccess { get; }
  public T Data { get; }
  public string? Error { get; }
  public string? Message { get; set; }
  public Response(bool isSuccess, T data, string? error, string? message)
  {
    this.IsSuccess = isSuccess;
    this.Data = data;
    this.Error = error;
    this.Message = message;
  }
  public static Response<T> Success(T data, string? message = "") => new(true, data, null, message);
  public static Response<T> Failure(string? error = "") => new(false, default!, error, null);
}
