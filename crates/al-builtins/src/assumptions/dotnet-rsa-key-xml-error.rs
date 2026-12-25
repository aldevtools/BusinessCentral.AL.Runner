DotNetRsaKeyXmlError => {
    id: "dotnet-rsa-key-xml-error",
    assumed: "`FromXmlString` of System.Security.Cryptography.RSAWrapper or RSACryptoServiceProvider with a key that does not parse raises `A call to <class>.FromXmlString failed with this message: <.NET message>`, which a TryFunction and asserterror catch: XML that cannot be read (empty, blank, not XML, no end tag) and a key without Modulus or Exponent with code `DotNetInvoke:Cryptographic`, a part that is not Base64 with `DotNetInvoke:Format`. Refused: an error of the crypto library itself, and FromXmlString of any other class.",
    tests: "No Microsoft test. An outside suite gives the System Application RSA functions a broken key (al-runner issue 6924).",
    probe: "Corpus PR 2774 (open), tests/al-language/dotnet/general/RsaKeyXmlErrorsTests.al, codeunit \"NET RSA Key Xml Tests\": its author reports the same values on the three current BC majors; the corpus CI of its head 2c9ff92d2d3a is green. The *_RoundTrip_* and RsaEncrypt_OtherRoot cells raise no error from FromXmlString and are not part of this assumption. The missing Exponent is measured through RSAWrapper only.",
    awaiting: Awaiting {
        issues: &[6924, 11501],
        cases: &[r#"corpus-pr2774:"NET RSA Key Xml Tests""#],
        since: "2026-12-25",
    },
}
