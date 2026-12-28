DotNetRsaKeyXmlError => {
    id: "dotnet-rsa-key-xml-error",
    assumed: "`FromXmlString` of System.Security.Cryptography.RSAWrapper or RSACryptoServiceProvider with a key that does not parse raises `A call to <class>.FromXmlString failed with this message: <.NET message>`, which a TryFunction and asserterror catch: any XML that .NET cannot read (measured: empty, blank, not XML, no end tag, mismatched end tag) and a key without Modulus or Exponent with code `DotNetInvoke:Cryptographic`, a part that is not Base64 with `DotNetInvoke:Format`. The text holds `FromXmlString` also when AL writes the member in another letter case. Refused: an error of the crypto library itself, and FromXmlString of any other class.",
    tests: "No Microsoft test. An outside suite gives the System Application RSA functions a broken key (al-runner issue 6924).",
    probe: "Corpus PR 2774 (merged, not in the corpus pin yet), tests/al-language/dotnet/general/RsaKeyXmlErrorsTests.al, codeunit \"NET RSA Key Xml Tests\": its CI is green on head 2c9ff92d2d3a. RSACryptoServiceProvider is measured there with the empty key, plain text, the unknown element and a Modulus that is not Base64; every other error key only through RSAWrapper. The member spelling and the mismatched end tag: corpus PR 2802 (open), codeunit \"LT Rsa FromXml Member Case\". The *_RoundTrip_* and RsaEncrypt_OtherRoot cells raise no error from FromXmlString and are not part of this assumption.",
    awaiting: Awaiting {
        issues: &[6924, 11501],
        cases: &[
            r#"corpus-pr2774:"NET RSA Key Xml Tests""#,
            r#"corpus-pr2802:"LT Rsa FromXml Member Case""#,
        ],
        since: "2026-12-25",
    },
}
