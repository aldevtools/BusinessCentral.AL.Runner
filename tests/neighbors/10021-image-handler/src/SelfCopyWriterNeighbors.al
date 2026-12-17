// Writers whose effect on the shared position of a Blob's streams is not measured (al-runner issue 10021, corpus probe
// ImageHandlerSelfCopy.al measures WriteText(Text), a same-Blob copy, a JSON WriteTo and an XML document WriteTo). Each keeps
// main's result and reports the length and content it sees as its error text.
codeunit 72993 "NB10021 Self Copy Writers"
{
    Subtype = Test;

    local procedure Fill(var Holder: Record "NB10021 Holder" temporary; Content: Text)
    var
        OutStr: OutStream;
    begin
        Holder.Data.CreateOutStream(OutStr);
        OutStr.WriteText(Content);
    end;

    local procedure Report(var Holder: Record "NB10021 Holder" temporary)
    var
        InStr: InStream;
        Content: Text;
    begin
        Holder.Data.CreateInStream(InStr);
        InStr.ReadText(Content);
        Error('length %1: %2', Holder.Data.Length(), Content);
    end;

    local procedure Ch(Code: Integer): Text
    var
        C: Text[1];
    begin
        C[1] := Code;
        exit(C);
    end;

    // Main's result, unmeasured (follow-up issue: the shared position after XmlElement WriteTo, partial writes and other
    // writers): an XmlElement WriteTo before the copy.
    [Test]
    procedure XmlElementWriteTo_ThenCopy()
    var
        Holder: Record "NB10021 Holder" temporary;
        Doc: XmlDocument;
        Root: XmlElement;
        InStr: InStream;
        OutStr: OutStream;
    begin
        Fill(Holder, 'abcdef');
        Holder.Data.CreateInStream(InStr);
        Holder.Data.CreateOutStream(OutStr);
        XmlDocument.ReadFrom('<a/>', Doc);
        Doc.GetRoot(Root);
        Root.WriteTo(OutStr);
        CopyStream(OutStr, InStr);
        Report(Holder);
    end;

    // Main's result, unmeasured (follow-up issue: the shared position after XmlElement WriteTo, partial writes and other
    // writers): a document with its own declaration.
    [Test]
    procedure XmlDocOwnDeclarationWriteTo_ThenCopy()
    var
        Holder: Record "NB10021 Holder" temporary;
        Doc: XmlDocument;
        InStr: InStream;
        OutStr: OutStream;
    begin
        Fill(Holder, 'abcdef');
        Holder.Data.CreateInStream(InStr);
        Holder.Data.CreateOutStream(OutStr);
        XmlDocument.ReadFrom('<?xml version="1.0" encoding="utf-8"?><a/>', Doc);
        Doc.WriteTo(OutStr);
        CopyStream(OutStr, InStr);
        Report(Holder);
    end;

    // Main's result, unmeasured (follow-up issue: the shared position after XmlElement WriteTo, partial writes and other
    // writers): a document WriteTo with XmlWriteOptions.
    [Test]
    procedure XmlDocWriteToWithOptions_ThenCopy()
    var
        Holder: Record "NB10021 Holder" temporary;
        Doc: XmlDocument;
        Options: XmlWriteOptions;
        InStr: InStream;
        OutStr: OutStream;
    begin
        Fill(Holder, 'abcdef');
        Holder.Data.CreateInStream(InStr);
        Holder.Data.CreateOutStream(OutStr);
        XmlDocument.ReadFrom('<a/>', Doc);
        Options.PreserveWhitespace(true);
        Doc.WriteTo(Options, OutStr);
        CopyStream(OutStr, InStr);
        Report(Holder);
    end;

    // Main's result, unmeasured (follow-up issue: the shared position after XmlElement WriteTo, partial writes and other
    // writers): a document WriteTo after a WriteText.
    [Test]
    procedure XmlDocWriteToAfterWrite_ThenCopy()
    var
        Holder: Record "NB10021 Holder" temporary;
        Doc: XmlDocument;
        InStr: InStream;
        OutStr: OutStream;
    begin
        Fill(Holder, 'abcdef');
        Holder.Data.CreateInStream(InStr);
        Holder.Data.CreateOutStream(OutStr);
        OutStr.WriteText('X');
        XmlDocument.ReadFrom('<a/>', Doc);
        Doc.WriteTo(OutStr);
        CopyStream(OutStr, InStr);
        Report(Holder);
    end;

    // Main's result, unmeasured (follow-up issue: the shared position after XmlElement WriteTo, partial writes and other
    // writers): OutStream.Write of a Text before the copy.
    [Test]
    procedure WriteValue_ThenCopy()
    var
        Holder: Record "NB10021 Holder" temporary;
        InStr: InStream;
        OutStr: OutStream;
    begin
        Fill(Holder, 'abcdef');
        Holder.Data.CreateInStream(InStr);
        Holder.Data.CreateOutStream(OutStr);
        OutStr.Write('X');
        CopyStream(OutStr, InStr);
        Report(Holder);
    end;

    // Main's result, unmeasured (follow-up issue: the shared position after XmlElement WriteTo, partial writes and other
    // writers): WriteText with a length before the copy.
    [Test]
    procedure WriteTextWithLength_ThenCopy()
    var
        Holder: Record "NB10021 Holder" temporary;
        InStr: InStream;
        OutStr: OutStream;
    begin
        Fill(Holder, 'abcdef');
        Holder.Data.CreateInStream(InStr);
        Holder.Data.CreateOutStream(OutStr);
        OutStr.WriteText('XY', 1);
        CopyStream(OutStr, InStr);
        Report(Holder);
    end;

    // Main's result, unmeasured (follow-up issue: the shared position after XmlElement WriteTo, partial writes and other
    // writers): WriteText without a text (CR LF) before the copy.
    [Test]
    procedure WriteTextNoArgument_ThenCopy()
    var
        Holder: Record "NB10021 Holder" temporary;
        InStr: InStream;
        OutStr: OutStream;
    begin
        Fill(Holder, 'abcdef');
        Holder.Data.CreateInStream(InStr);
        Holder.Data.CreateOutStream(OutStr);
        OutStr.WriteText();
        CopyStream(OutStr, InStr);
        Report(Holder);
    end;

    // Main's result, unmeasured (follow-up issue: the shared position after XmlElement WriteTo, partial writes and other
    // writers): a partial XML write (the stream corpus PR 1856 measured: one WriteText of 3 bytes into an empty Blob, then an
    // element whose text holds a character XML does not allow).
    [Test]
    procedure XmlPartialWriteTo_ThenCopy()
    var
        Holder: Record "NB10021 Holder" temporary;
        Root: XmlElement;
        InStr: InStream;
        OutStr: OutStream;
    begin
        Holder.Data.CreateInStream(InStr);
        Holder.Data.CreateOutStream(OutStr);
        OutStr.WriteText('abc');
        Root := XmlElement.Create('a');
        Root.Add(XmlText.Create('x' + Ch(1) + 'y'));
        asserterror Root.WriteTo(OutStr);
        CopyStream(OutStr, InStr);
        Report(Holder);
    end;
}
