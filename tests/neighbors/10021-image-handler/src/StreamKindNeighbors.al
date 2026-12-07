// Neighbors of the ImageHandler constructor on a resource stream and on report layout streams (al-runner issue 10021, round 3
// of the review of the runner pull request): the constructor is served for a NavApp.GetResource stream and for the streams of
// Report.RdlcLayout and Report.WordLayout of a report with an RDLCLayout and a WordLayout file and DefaultLayout = Word (corpus
// PR 1978 ImageHandlerResourceStreams.al: 1 x 1, Position 1). The streams of a report with a rendering section or a
// DefaultRenderingLayout, and the use of such a stream after a copy that followed the constructor, are not served: they answer
// as on main (the constructor refuses the stream, or the stream is at its end after the copy).
report 73000 "NB10021 Legacy Layouts"
{
    UsageCategory = None;
    RDLCLayout = './src/Nb.rdl';
    WordLayout = './src/Nb.docx';
    DefaultLayout = Word;

    dataset
    {
        dataitem(Int; Integer)
        {
            column(N; Number) { }
        }
    }
}

report 73001 "NB10021 Rendering Layouts"
{
    UsageCategory = None;
    DefaultRenderingLayout = RenderedWord;

    dataset
    {
        dataitem(Int; Integer)
        {
            column(N; Number) { }
        }
    }

    rendering
    {
        layout(RenderedWord)
        {
            Type = Word;
            LayoutFile = './src/NbRendering.docx';
        }
    }
}

codeunit 73002 "NB10021 Stream Kinds"
{
    Subtype = Test;

    var
        Images: Codeunit "NB10021 Images";

    local procedure Expect(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;

    local procedure SizeOf(var InStr: InStream): Text
    var
        Mgt: Codeunit "NB10021 Mgt";
        Width: Integer;
        Height: Integer;
    begin
        if not Mgt.GetImageSize(InStr, Width, Height) then
            exit('false');
        exit(Format(Width) + 'x' + Format(Height));
    end;

    // Served (ImageHandlerResourceStreams.al GetImageSize_NavAppGetResource_Text): 1 x 1, the stream stays at Position 1.
    [Test]
    procedure GetResource_Text_Size()
    var
        InStr: InStream;
    begin
        NavApp.GetResource('greeting.txt', InStr);
        Expect('1x1', SizeOf(InStr));
        Expect('1', Format(InStr.Position()));
        Expect('No', Format(InStr.EOS()));
    end;

    // Served (ImageHandlerResourceStreams.al GetImageSize_RdlcLayoutStream and GetImageSize_WordLayoutStream): the legacy layouts.
    [Test]
    procedure LegacyRdlcLayout_Size()
    var
        InStr: InStream;
    begin
        Report.RdlcLayout(Report::"NB10021 Legacy Layouts", InStr);
        Expect('1x1', SizeOf(InStr));
        Expect('1', Format(InStr.Position()));
    end;

    [Test]
    procedure LegacyWordLayout_Size()
    var
        InStr: InStream;
    begin
        Report.WordLayout(Report::"NB10021 Legacy Layouts", InStr);
        Expect('1x1', SizeOf(InStr));
        Expect('1', Format(InStr.Position()));
    end;

    // Served: the copy after the constructor, then EOS gives No (ImageHandlerResourceStreams.al:95-96), only for that EOS as the very
    // next use. Issue 10389 probes the copy without the constructor.
    [Test]
    procedure GetResource_Text_CopyAfterSize_Eos()
    var
        Holder: Record "NB10021 Holder" temporary;
        InStr: InStream;
        OutStr: OutStream;
    begin
        NavApp.GetResource('greeting.txt', InStr);
        Expect('1x1', SizeOf(InStr));
        Holder.Data.CreateOutStream(OutStr);
        CopyStream(OutStr, InStr);
        Expect('No', Format(InStr.EOS()));
    end;

    // Served, as above, on a legacy layout stream (ImageHandlerResourceStreams.al:181-182).
    [Test]
    procedure LegacyWordLayout_CopyAfterSize_Eos()
    var
        Holder: Record "NB10021 Holder" temporary;
        InStr: InStream;
        OutStr: OutStream;
    begin
        Report.WordLayout(Report::"NB10021 Legacy Layouts", InStr);
        Expect('1x1', SizeOf(InStr));
        Holder.Data.CreateOutStream(OutStr);
        CopyStream(OutStr, InStr);
        Expect('No', Format(InStr.EOS()));
    end;

    // Not measured: a second EOS after the copy (the cells read EOS once). It answers as on main (Yes); BC's answer is not known.
    [Test]
    procedure GetResource_Text_CopyAfterSize_EosTwice()
    var
        Holder: Record "NB10021 Holder" temporary;
        InStr: InStream;
        OutStr: OutStream;
    begin
        NavApp.GetResource('greeting.txt', InStr);
        Expect('1x1', SizeOf(InStr));
        Holder.Data.CreateOutStream(OutStr);
        CopyStream(OutStr, InStr);
        Expect('No', Format(InStr.EOS()));
        Expect('No', Format(InStr.EOS()));
    end;

    // Not measured: Position right after the copy, then EOS. Both answer as on main.
    [Test]
    procedure GetResource_Text_CopyAfterSize_PositionThenEos()
    var
        Holder: Record "NB10021 Holder" temporary;
        InStr: InStream;
        OutStr: OutStream;
    begin
        NavApp.GetResource('greeting.txt', InStr);
        Expect('1x1', SizeOf(InStr));
        Holder.Data.CreateOutStream(OutStr);
        CopyStream(OutStr, InStr);
        Expect('21', Format(InStr.Position()));
        Expect('No', Format(InStr.EOS()));
    end;

    // Measured (ImageHandlerResourceStreams.al:103-104): the copy of what a read of 2 left, then EOS Yes.
    [Test]
    procedure GetResource_Text_ReadThenCopyAfterSize_Eos()
    var
        Holder: Record "NB10021 Holder" temporary;
        InStr: InStream;
        OutStr: OutStream;
        Part: Text;
    begin
        NavApp.GetResource('greeting.txt', InStr);
        InStr.ReadText(Part, 2);
        Expect('1x1', SizeOf(InStr));
        Holder.Data.CreateOutStream(OutStr);
        CopyStream(OutStr, InStr);
        Expect('Yes', Format(InStr.EOS()));
    end;
}

// The refused shapes sit in their own codeunit: a refusal marks the tests that run after it in the same codeunit.
codeunit 73003 "NB10021 Stream Kinds Refused"
{
    Subtype = Test;

    local procedure Expect(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;

    local procedure SizeOf(var InStr: InStream): Text
    var
        Mgt: Codeunit "NB10021 Mgt";
        Width: Integer;
        Height: Integer;
    begin
        if not Mgt.GetImageSize(InStr, Width, Height) then
            exit('false');
        exit(Format(Width) + 'x' + Format(Height));
    end;

    // Main's behavior, not served: the layout of a rendering section. The constructor refuses the stream.
    [Test]
    procedure RenderingWordLayout_Size_NotServed()
    var
        InStr: InStream;
    begin
        Report.WordLayout(Report::"NB10021 Rendering Layouts", InStr);
        Expect('1x1', SizeOf(InStr));
    end;

    // Main's behavior, not served: the default layout of a DefaultRenderingLayout through RdlcLayout.
    [Test]
    procedure RenderingRdlcLayout_Size_NotServed()
    var
        InStr: InStream;
    begin
        Report.RdlcLayout(Report::"NB10021 Rendering Layouts", InStr);
        Expect('1x1', SizeOf(InStr));
    end;
}

// Main's behavior, in a codeunit that refuses nothing (a refusal marks the tests that run after it in the same codeunit).
codeunit 73004 "NB10021 Stream Kinds Main"
{
    Subtype = Test;

    local procedure Expect(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;

    // Main's behavior: the copy of a resource stream without the constructor (issue 10389: not measured).
    [Test]
    procedure GetResource_Text_CopyWithoutConstructor_Position()
    var
        Holder: Record "NB10021 Holder" temporary;
        InStr: InStream;
        OutStr: OutStream;
    begin
        NavApp.GetResource('greeting.txt', InStr);
        Holder.Data.CreateOutStream(OutStr);
        CopyStream(OutStr, InStr);
        Expect('21', Format(Holder.Data.Length() + 1));
    end;
}
