// Neighbors of the ImageHandler constructor and of the whole CopyStream on a resource stream and on report layout streams
// (al-runner issues 10021 and 10389): the constructor is served for a NavApp.GetResource stream and for the streams of
// Report.RdlcLayout and Report.WordLayout of a report with an RDLCLayout and a WordLayout file and DefaultLayout = Word (corpus
// PR 1978 ImageHandlerResourceStreams.al: 1 x 1, Position 1), and a whole CopyStream of such a stream at its start leaves it
// where it was, with and without the constructor (ImageHandlerResourceStreamsEos.al: EOS No, Position 1, a second copy takes the
// whole file again). The streams of a report with a rendering section or a DefaultRenderingLayout, and the shapes no cell
// measures (an encoding argument, an image file, a copy after a read, a byte count, a shared stream), answer as on main.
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

    // Served (ImageHandlerResourceStreamsEos.al :168, 'LT IHE Text' S1_Ctor and S1_Plain): a whole copy leaves EOS No and Position 1,
    // with the constructor first and without it.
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

    [Test]
    procedure GetResource_Text_Copy_EosTwice_Position()
    var
        Holder: Record "NB10021 Holder" temporary;
        InStr: InStream;
        OutStr: OutStream;
    begin
        NavApp.GetResource('greeting.txt', InStr);
        Holder.Data.CreateOutStream(OutStr);
        CopyStream(OutStr, InStr);
        Expect('No', Format(InStr.EOS()));
        Expect('No', Format(InStr.EOS()));
        Expect('1', Format(InStr.Position()));
    end;

    [Test]
    procedure GetResource_Text_Copy_PositionThenEos()
    var
        Holder: Record "NB10021 Holder" temporary;
        InStr: InStream;
        OutStr: OutStream;
    begin
        NavApp.GetResource('greeting.txt', InStr);
        Holder.Data.CreateOutStream(OutStr);
        CopyStream(OutStr, InStr);
        Expect('1', Format(InStr.Position()));
        Expect('No', Format(InStr.EOS()));
    end;

    // Served (S4: a second whole copy takes the whole file again).
    [Test]
    procedure GetResource_Text_CopyTwice_WholeAgain()
    var
        First: Record "NB10021 Holder" temporary;
        Second: Record "NB10021 Holder" temporary;
        InStr: InStream;
        OutStr: OutStream;
    begin
        NavApp.GetResource('greeting.txt', InStr);
        First.Data.CreateOutStream(OutStr);
        CopyStream(OutStr, InStr);
        Second.Data.CreateOutStream(OutStr);
        CopyStream(OutStr, InStr);
        Expect('21', Format(First.Data.Length() + 1));
        Expect('21', Format(Second.Data.Length() + 1));
        Expect('No', Format(InStr.EOS()));
    end;

    // Served (S3): a read after the copy starts at the beginning.
    [Test]
    procedure GetResource_Text_Copy_ThenReadText()
    var
        Holder: Record "NB10021 Holder" temporary;
        InStr: InStream;
        OutStr: OutStream;
        Line: Text;
    begin
        NavApp.GetResource('greeting.txt', InStr);
        Holder.Data.CreateOutStream(OutStr);
        CopyStream(OutStr, InStr);
        InStr.ReadText(Line);
        Expect('hello resource text', Line);
    end;

    // Served on the two legacy layout streams, with the constructor (WordLayout) and without it (RdlcLayout).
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

    [Test]
    procedure LegacyRdlcLayout_Copy_Eos_Position()
    var
        Holder: Record "NB10021 Holder" temporary;
        InStr: InStream;
        OutStr: OutStream;
    begin
        Report.RdlcLayout(Report::"NB10021 Legacy Layouts", InStr);
        Holder.Data.CreateOutStream(OutStr);
        CopyStream(OutStr, InStr);
        Expect('No', Format(InStr.EOS()));
        Expect('1', Format(InStr.Position()));
    end;

    // Served (ImageHandlerResourceStreamsEos.al :234-253 S3, :436-455): ReadText takes the whole text to its end, then a Read(Byte) raises.
    [Test]
    procedure GetResource_NoLineFeed_ReadText_ThenReadByte_Error()
    var
        InStr: InStream;
        Line: Text;
        B: Byte;
    begin
        NavApp.GetResource('noeol.txt', InStr);
        InStr.ReadText(Line);
        Expect('hello', Line);
        Expect('Yes', Format(InStr.EOS()));
        asserterror InStr.Read(B);
        Expect('Invalid data encountered in stream, unable to read text.', GetLastErrorText());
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

    // Main's behavior, measured by ImageHandlerResourceStreams.al :103-104: the copy of what a read of 2 left reaches the end.
    [Test]
    procedure GetResource_Text_ReadTwo_Copy_Eos()
    var
        Holder: Record "NB10021 Holder" temporary;
        InStr: InStream;
        OutStr: OutStream;
        Two: Text[2];
    begin
        NavApp.GetResource('greeting.txt', InStr);
        InStr.Read(Two, 2);
        Holder.Data.CreateOutStream(OutStr);
        CopyStream(OutStr, InStr);
        Expect('Yes', Format(InStr.EOS()));
    end;

    // Main's behavior, not measured: a resource with an encoding argument (no cell copies one).
    [Test]
    procedure GetResource_Utf8_Copy_Eos()
    var
        Holder: Record "NB10021 Holder" temporary;
        InStr: InStream;
        OutStr: OutStream;
    begin
        NavApp.GetResource('greeting.txt', InStr, TextEncoding::UTF8);
        Holder.Data.CreateOutStream(OutStr);
        CopyStream(OutStr, InStr);
        Expect('Yes', Format(InStr.EOS()));
    end;

    // Main's behavior, not measured: an image file as a resource.
    [Test]
    procedure GetResource_Png_Copy_Eos()
    var
        Holder: Record "NB10021 Holder" temporary;
        InStr: InStream;
        OutStr: OutStream;
    begin
        NavApp.GetResource('tiny.png', InStr);
        Holder.Data.CreateOutStream(OutStr);
        CopyStream(OutStr, InStr);
        Expect('Yes', Format(InStr.EOS()));
    end;

    // Main's behavior, not measured: a copy with a byte count.
    [Test]
    procedure GetResource_Text_CopyCount_Position()
    var
        Holder: Record "NB10021 Holder" temporary;
        InStr: InStream;
        OutStr: OutStream;
    begin
        NavApp.GetResource('greeting.txt', InStr);
        Holder.Data.CreateOutStream(OutStr);
        CopyStream(OutStr, InStr, 5);
        Expect('6', Format(InStr.Position()));
    end;

    // Main's behavior, not measured: a stream another variable shares through ':='.
    [Test]
    procedure GetResource_Text_Assigned_Copy_Eos()
    var
        Holder: Record "NB10021 Holder" temporary;
        InStr: InStream;
        Other: InStream;
        OutStr: OutStream;
    begin
        NavApp.GetResource('greeting.txt', InStr);
        Other := InStr;
        Holder.Data.CreateOutStream(OutStr);
        CopyStream(OutStr, Other);
        Expect('Yes', Format(InStr.EOS()));
    end;

    // Main's behavior, not measured: a text that ends in a line feed, read whole, then a Read(Byte) (the first read at the end answers 0).
    [Test]
    procedure GetResource_LineFeedEnd_ReadText_ThenReadByte()
    var
        InStr: InStream;
        Line: Text;
        B: Byte;
    begin
        NavApp.GetResource('greeting.txt', InStr);
        InStr.ReadText(Line);
        B := 77;
        InStr.Read(B);
        Expect('0', Format(B));
    end;

    // Main's behavior, not measured: a ReadText that started after a Read(Byte), then a Read(Byte) at the end.
    [Test]
    procedure GetResource_NoLineFeed_ReadByte_ReadText_ThenReadByte()
    var
        InStr: InStream;
        Line: Text;
        B: Byte;
    begin
        NavApp.GetResource('noeol.txt', InStr);
        InStr.Read(B);
        InStr.ReadText(Line);
        B := 77;
        InStr.Read(B);
        Expect('0', Format(B));
    end;
}
