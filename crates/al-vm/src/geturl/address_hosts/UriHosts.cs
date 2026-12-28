// Writes hosts.tsv: what .NET's Uri makes of `https://<host>:443/BC/` for every host of gen.py. `!` = UriFormatException.
// Run on .NET 8 (the service tier's runtime), from this folder:
//   python3 gen.py > hosts.txt
//   dotnet new console -f net8.0 -o /tmp/urihosts && cp UriHosts.cs /tmp/urihosts/Program.cs
//   dotnet run --project /tmp/urihosts -- hosts.txt > hosts.tsv && rm hosts.txt
using System;
using System.IO;
using System.Text.RegularExpressions;

foreach (var line in File.ReadAllLines(args[0]))
{
    var host = Regex.Replace(line, @"\{(.)\*(\d+)\}", m => new string(m.Groups[1].Value[0], int.Parse(m.Groups[2].Value)));
    string result;
    try { result = new Uri("https://" + host + ":443/BC/").Host; }
    catch (UriFormatException) { result = "!"; }
    // runs of 20 or more equal characters are written as {c*n}
    Console.WriteLine(line + "\t" + Regex.Replace(result, @"(.)\1{19,}", m => "{" + m.Groups[1].Value + "*" + m.Length + "}"));
}
