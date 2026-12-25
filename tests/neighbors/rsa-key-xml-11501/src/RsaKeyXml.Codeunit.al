dotnet
{
    assembly("mscorlib")
    {
        type("System.Security.Cryptography.RSA"; RkxRsa) { }
    }
}

// Neighbors of the pinned RSA.FromXmlString errors (al-runner issue 11501, assumption dotnet-rsa-key-xml-error).
codeunit 78640 "RKX Tests"
{
    Subtype = Test;

    [Test]
    procedure CspEmptyKeyRaises()
    begin
        asserterror SignCsp('');
        ExpectCode('DotNetInvoke:Cryptographic');
    end;

    [Test]
    procedure CspNoExponentRaises()
    begin
        asserterror SignCsp('<RSAKeyValue><Modulus>AQAB</Modulus></RSAKeyValue>');
        ExpectCode('DotNetInvoke:Cryptographic');
        ExpectText('A call to System.Security.Cryptography.RSACryptoServiceProvider.FromXmlString failed with this message: Input string does not contain a valid encoding of the ''RSA'' ''Exponent'' parameter.');
    end;

    [Test]
    procedure WrapperNotBase64Raises()
    begin
        asserterror EncryptRsa('<RSAKeyValue><Modulus>!!!</Modulus><Exponent>AQAB</Exponent></RSAKeyValue>');
        ExpectCode('DotNetInvoke:Format');
    end;

    [Test]
    procedure DotNetLowerCaseMemberRaises()
    var
        Rsa: DotNet RkxRsa;
    begin
        Rsa := Rsa.Create();
        asserterror Rsa.fromxmlstring('');
        ExpectText(NotReadText());
    end;

    [Test]
    procedure DotNetUpperCaseMemberRaises()
    var
        Rsa: DotNet RkxRsa;
    begin
        Rsa := Rsa.Create();
        asserterror Rsa.FROMXMLSTRING('<RSAKeyValue></Other>');
        ExpectText(NotReadText());
    end;

    local procedure NotReadText(): Text
    begin
        exit('A call to System.Security.Cryptography.RSAWrapper.FromXmlString failed with this message: The provided XML could not be read.');
    end;

    [Test]
    procedure WrapperEmptyModulus()
    begin
        EncryptRsa('<RSAKeyValue><Modulus></Modulus><Exponent>AQAB</Exponent></RSAKeyValue>');
    end;

    [Test]
    procedure WrapperThreeByteModulus()
    begin
        EncryptRsa('<RSAKeyValue><Modulus>AQID</Modulus><Exponent>AQAB</Exponent></RSAKeyValue>');
    end;

    [Test]
    procedure WrapperPrivatePartWithoutPrimes()
    var
        Csp: Codeunit RSACryptoServiceProvider;
        PublicKey: Text;
        PrivateKey: SecretText;
    begin
        Csp.CreateRSAKeyPair(PublicKey, PrivateKey);
        EncryptRsa(PublicKey.Replace('</RSAKeyValue>', '<D>AQAB</D></RSAKeyValue>'));
    end;

    local procedure SignCsp(KeyText: Text)
    var
        Csp: Codeunit RSACryptoServiceProvider;
        Blob: Codeunit "Temp Blob";
        InStr: InStream;
        OutStr: OutStream;
        KeyXml: SecretText;
    begin
        KeyXml := KeyText;
        Blob.CreateInStream(InStr);
        Blob.CreateOutStream(OutStr);
        Csp.SignData(KeyXml, InStr, Enum::"Hash Algorithm"::SHA256, OutStr);
    end;

    local procedure EncryptRsa(KeyText: Text)
    var
        RSA: Codeunit RSA;
        Blob: Codeunit "Temp Blob";
        OutBlob: Codeunit "Temp Blob";
        InStr: InStream;
        OutStr: OutStream;
        KeyXml: SecretText;
    begin
        KeyXml := KeyText;
        Blob.CreateInStream(InStr);
        OutBlob.CreateOutStream(OutStr);
        RSA.Encrypt(KeyXml, InStr, true, OutStr);
    end;

    local procedure ExpectText(Expected: Text)
    begin
        if GetLastErrorText() <> Expected then
            Error('text: %1', GetLastErrorText());
    end;

    local procedure ExpectCode(Expected: Text)
    begin
        if GetLastErrorCode() <> Expected then
            Error('code %1: %2', GetLastErrorCode(), GetLastErrorText());
    end;
}
