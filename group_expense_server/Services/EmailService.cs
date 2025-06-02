using System;
using System.Net;
using System.Net.Mail;
using QLCPN.Services.Interfaces;

namespace QLCPN.Services;

public class EmailService : IEmailService
{
  public Task SendEmailAsync(string email, string subject, string message)
  {
    var mail = "tranthixuanly03@gmail.com";
    var pw = "wvdl bobi ccqq euud";
    var client = new SmtpClient("smtp.gmail.com", 587)
    {
      EnableSsl = true,
      Credentials = new NetworkCredential(mail, pw)
    };
    return client.SendMailAsync(new MailMessage(from: mail, to: email, subject, message));
  }
}
