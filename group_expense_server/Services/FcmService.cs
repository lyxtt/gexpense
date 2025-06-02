using System;
using FirebaseAdmin;
using FirebaseAdmin.Messaging;
using Google.Apis.Auth.OAuth2;
using QLCPN.DTOs;

namespace QLCPN.Services;

public class FcmService
{
  public FcmService(IConfiguration config)
  {
    if (FirebaseApp.DefaultInstance == null)
    {
      FirebaseApp.Create(new AppOptions()
      {
        Credential = GoogleCredential.FromFile(config["Firebase:CredentialsPath"])
      });
    }
  }

  public async Task<string> SendNotificationAsync(string deviceToken, string title, string body, Dictionary<string, string> data)
  {
    var message = new Message()
    {
      Token = deviceToken,
      Notification = new Notification
      {
        Title = title,
        Body = body
      },
      Data = data
    };
    try
    {
      var result = await FirebaseMessaging.DefaultInstance.SendAsync(message);
      Console.WriteLine("Successfully sent message: " + result);
      return "Successfully sent message:" + result;
    }
    catch (FirebaseMessagingException ex) when (ex.Message.Contains("Requested entity was not found"))
    {
      Console.WriteLine($"Invalid token: {deviceToken}. Removing it from database.");

      return "Invalid token: {deviceToken}. Removing it from database.";
    }
    catch (Exception ex)
    {
      Console.WriteLine($"Error sending notification: {ex}");
      return $"Error sending notification: {ex}";
    }
  }

  public async Task SendMulticastNotificationAsync(NotificationRequest request)
  {

    if (request.Tokens == null || !request.Tokens.Any())
      throw new ArgumentException("Token list is empty.");
    var message = new MulticastMessage
    {
      Tokens = request.Tokens,
      Notification = new Notification
      {
        Title = request.Title,
        Body = request.Body
      },
      Data = request.Data
    };

    try
    {
      await FirebaseMessaging.DefaultInstance.SendEachForMulticastAsync(message);
    }
    catch (FirebaseMessagingException ex) when (ex.Message.Contains("Requested entity was not found"))
    {

      Console.WriteLine("One or more tokens are invalid or not found. Please check tokens.");
    }
    catch (Exception ex)
    {
      Console.WriteLine($"Error sending multicast notification: {ex}");
    }
  }

}
