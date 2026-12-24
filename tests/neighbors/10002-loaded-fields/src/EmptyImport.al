codeunit 50140 "OVN R5 Empty Import Tests"
{
    Subtype = Test;

    [Test]
    procedure MediaStmtErrors2_NF()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
    begin
        TB.CreateInStream(IStr);
        asserterror Item.Pic.ImportStream(IStr, 'a');
        Check(GetLastErrorText(), 'Media object cannot be imported because the InStream object is empty.');
        Check(Format(Item.Pic.HasValue()), Format(false));
        Check(Format(Item.AreFieldsLoaded(Item.Pic)), Format(false));
    end;

    [Test]
    procedure MediaUsedNull2_NF()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
    begin
        TB.CreateInStream(IStr);
        Check(Format(IsNullGuid(Item.Pic.ImportStream(IStr, 'a'))), Format(true));
        Check(Format(Item.Pic.HasValue()), Format(false));
        Check(Format(Item.AreFieldsLoaded(Item.Pic)), Format(false));
    end;

    [Test]
    procedure MediaStmtErrors2_FC()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        TB.CreateInStream(IStr);
        asserterror Item.Pic.ImportStream(IStr, 'a');
        Check(GetLastErrorText(), 'Media object cannot be imported because the InStream object is empty.');
        Check(Format(Item.Pic.HasValue()), Format(false));
        Check(Format(Item.AreFieldsLoaded(Item.Pic)), Format(false));
    end;

    [Test]
    procedure MediaUsedNull2_FC()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        TB.CreateInStream(IStr);
        Check(Format(IsNullGuid(Item.Pic.ImportStream(IStr, 'a'))), Format(true));
        Check(Format(Item.Pic.HasValue()), Format(false));
        Check(Format(Item.AreFieldsLoaded(Item.Pic)), Format(false));
    end;

    [Test]
    procedure MediaStmtFilled2()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
        TB2: Codeunit "Temp Blob";
        EmptyStr: InStream;
        Before: Guid;
    begin
        Src(TB, IStr);
        Item.Pic.ImportStream(IStr, 'seed');
        Before := Item.Pic.MediaId();
        TB2.CreateInStream(EmptyStr);
        asserterror Item.Pic.ImportStream(EmptyStr, 'a');
        Check(GetLastErrorText(), 'Media object cannot be imported because the InStream object is empty.');
    end;

    [Test]
    procedure MediaUsedFilled2()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
        TB2: Codeunit "Temp Blob";
        EmptyStr: InStream;
        Before: Guid;
    begin
        Src(TB, IStr);
        Item.Pic.ImportStream(IStr, 'seed');
        Before := Item.Pic.MediaId();
        TB2.CreateInStream(EmptyStr);
        Check(Format(IsNullGuid(Item.Pic.ImportStream(EmptyStr, 'a'))), Format(true));
        Check(Format(Item.Pic.MediaId() = Before), Format(true));
        Check(Format(Item.Pic.HasValue()), Format(true));
    end;

    [Test]
    procedure MediaStmtErrors3_NF()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
    begin
        TB.CreateInStream(IStr);
        asserterror Item.Pic.ImportStream(IStr, 'a', 'text/plain');
        Check(GetLastErrorText(), 'Media object cannot be imported because the InStream object is empty.');
        Check(Format(Item.Pic.HasValue()), Format(false));
        Check(Format(Item.AreFieldsLoaded(Item.Pic)), Format(false));
    end;

    [Test]
    procedure MediaUsedNull3_NF()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
    begin
        TB.CreateInStream(IStr);
        Check(Format(IsNullGuid(Item.Pic.ImportStream(IStr, 'a', 'text/plain'))), Format(true));
        Check(Format(Item.Pic.HasValue()), Format(false));
        Check(Format(Item.AreFieldsLoaded(Item.Pic)), Format(false));
    end;

    [Test]
    procedure MediaStmtErrors3_FC()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        TB.CreateInStream(IStr);
        asserterror Item.Pic.ImportStream(IStr, 'a', 'text/plain');
        Check(GetLastErrorText(), 'Media object cannot be imported because the InStream object is empty.');
        Check(Format(Item.Pic.HasValue()), Format(false));
        Check(Format(Item.AreFieldsLoaded(Item.Pic)), Format(false));
    end;

    [Test]
    procedure MediaUsedNull3_FC()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        TB.CreateInStream(IStr);
        Check(Format(IsNullGuid(Item.Pic.ImportStream(IStr, 'a', 'text/plain'))), Format(true));
        Check(Format(Item.Pic.HasValue()), Format(false));
        Check(Format(Item.AreFieldsLoaded(Item.Pic)), Format(false));
    end;

    [Test]
    procedure MediaStmtFilled3()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
        TB2: Codeunit "Temp Blob";
        EmptyStr: InStream;
        Before: Guid;
    begin
        Src(TB, IStr);
        Item.Pic.ImportStream(IStr, 'seed');
        Before := Item.Pic.MediaId();
        TB2.CreateInStream(EmptyStr);
        asserterror Item.Pic.ImportStream(EmptyStr, 'a', 'text/plain');
        Check(GetLastErrorText(), 'Media object cannot be imported because the InStream object is empty.');
    end;

    [Test]
    procedure MediaUsedFilled3()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
        TB2: Codeunit "Temp Blob";
        EmptyStr: InStream;
        Before: Guid;
    begin
        Src(TB, IStr);
        Item.Pic.ImportStream(IStr, 'seed');
        Before := Item.Pic.MediaId();
        TB2.CreateInStream(EmptyStr);
        Check(Format(IsNullGuid(Item.Pic.ImportStream(EmptyStr, 'a', 'text/plain'))), Format(true));
        Check(Format(Item.Pic.MediaId() = Before), Format(true));
        Check(Format(Item.Pic.HasValue()), Format(true));
    end;

    [Test]
    procedure MediaStmtErrors4_NF()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
    begin
        TB.CreateInStream(IStr);
        asserterror Item.Pic.ImportStream(IStr, 'a', 'text/plain', 'x.txt');
        Check(GetLastErrorText(), 'Media object cannot be imported because the InStream object is empty.');
        Check(Format(Item.Pic.HasValue()), Format(false));
        Check(Format(Item.AreFieldsLoaded(Item.Pic)), Format(false));
    end;

    [Test]
    procedure MediaUsedNull4_NF()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
    begin
        TB.CreateInStream(IStr);
        Check(Format(IsNullGuid(Item.Pic.ImportStream(IStr, 'a', 'text/plain', 'x.txt'))), Format(true));
        Check(Format(Item.Pic.HasValue()), Format(false));
        Check(Format(Item.AreFieldsLoaded(Item.Pic)), Format(false));
    end;

    [Test]
    procedure MediaStmtErrors4_FC()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        TB.CreateInStream(IStr);
        asserterror Item.Pic.ImportStream(IStr, 'a', 'text/plain', 'x.txt');
        Check(GetLastErrorText(), 'Media object cannot be imported because the InStream object is empty.');
        Check(Format(Item.Pic.HasValue()), Format(false));
        Check(Format(Item.AreFieldsLoaded(Item.Pic)), Format(false));
    end;

    [Test]
    procedure MediaUsedNull4_FC()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        TB.CreateInStream(IStr);
        Check(Format(IsNullGuid(Item.Pic.ImportStream(IStr, 'a', 'text/plain', 'x.txt'))), Format(true));
        Check(Format(Item.Pic.HasValue()), Format(false));
        Check(Format(Item.AreFieldsLoaded(Item.Pic)), Format(false));
    end;

    [Test]
    procedure MediaStmtFilled4()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
        TB2: Codeunit "Temp Blob";
        EmptyStr: InStream;
        Before: Guid;
    begin
        Src(TB, IStr);
        Item.Pic.ImportStream(IStr, 'seed');
        Before := Item.Pic.MediaId();
        TB2.CreateInStream(EmptyStr);
        asserterror Item.Pic.ImportStream(EmptyStr, 'a', 'text/plain', 'x.txt');
        Check(GetLastErrorText(), 'Media object cannot be imported because the InStream object is empty.');
    end;

    [Test]
    procedure MediaUsedFilled4()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
        TB2: Codeunit "Temp Blob";
        EmptyStr: InStream;
        Before: Guid;
    begin
        Src(TB, IStr);
        Item.Pic.ImportStream(IStr, 'seed');
        Before := Item.Pic.MediaId();
        TB2.CreateInStream(EmptyStr);
        Check(Format(IsNullGuid(Item.Pic.ImportStream(EmptyStr, 'a', 'text/plain', 'x.txt'))), Format(true));
        Check(Format(Item.Pic.MediaId() = Before), Format(true));
        Check(Format(Item.Pic.HasValue()), Format(true));
    end;

    [Test]
    procedure MediaTryFunctionError()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
    begin
        TB.CreateInStream(IStr);
        Check(Format(TryMedia(Item, IStr)), Format(false));
        Check(GetLastErrorText(), 'Media object cannot be imported because the InStream object is empty.');
        Check(Format(Item.AreFieldsLoaded(Item.Pic)), Format(false));
    end;

    [Test]
    procedure MSetStmtErrors2_NF()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
    begin
        TB.CreateInStream(IStr);
        asserterror Item.Pics.ImportStream(IStr, 'a');
        Check(GetLastErrorText(), 'Media object cannot be imported because the InStream object is empty.');
        Check(Format(Item.Pics.Count()), Format(0));
        Check(Format(Item.AreFieldsLoaded(Item.Pics)), Format(false));
    end;

    [Test]
    procedure MSetUsedNull2_NF()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
    begin
        TB.CreateInStream(IStr);
        Check(Format(IsNullGuid(Item.Pics.ImportStream(IStr, 'a'))), Format(true));
        Check(Format(Item.Pics.Count()), Format(0));
        Check(Format(Item.AreFieldsLoaded(Item.Pics)), Format(false));
    end;

    [Test]
    procedure MSetStmtErrors2_FC()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        TB.CreateInStream(IStr);
        asserterror Item.Pics.ImportStream(IStr, 'a');
        Check(GetLastErrorText(), 'Media object cannot be imported because the InStream object is empty.');
        Check(Format(Item.Pics.Count()), Format(0));
        Check(Format(Item.AreFieldsLoaded(Item.Pics)), Format(false));
    end;

    [Test]
    procedure MSetUsedNull2_FC()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        TB.CreateInStream(IStr);
        Check(Format(IsNullGuid(Item.Pics.ImportStream(IStr, 'a'))), Format(true));
        Check(Format(Item.Pics.Count()), Format(0));
        Check(Format(Item.AreFieldsLoaded(Item.Pics)), Format(false));
    end;

    [Test]
    procedure MSetStmtFilled2()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
        TB2: Codeunit "Temp Blob";
        EmptyStr: InStream;
        Before: Guid;
    begin
        Src(TB, IStr);
        Item.Pics.ImportStream(IStr, 'seed');
        Before := Item.Pics.MediaId();
        TB2.CreateInStream(EmptyStr);
        asserterror Item.Pics.ImportStream(EmptyStr, 'a');
        Check(GetLastErrorText(), 'Media object cannot be imported because the InStream object is empty.');
    end;

    [Test]
    procedure MSetUsedFilled2()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
        TB2: Codeunit "Temp Blob";
        EmptyStr: InStream;
        Before: Guid;
    begin
        Src(TB, IStr);
        Item.Pics.ImportStream(IStr, 'seed');
        Before := Item.Pics.MediaId();
        TB2.CreateInStream(EmptyStr);
        Check(Format(IsNullGuid(Item.Pics.ImportStream(EmptyStr, 'a'))), Format(true));
        Check(Format(Item.Pics.MediaId() = Before), Format(true));
        Check(Format(Item.Pics.Count()), Format(1));
    end;

    [Test]
    procedure MSetStmtErrors3_NF()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
    begin
        TB.CreateInStream(IStr);
        asserterror Item.Pics.ImportStream(IStr, 'a', 'text/plain');
        Check(GetLastErrorText(), 'Media object cannot be imported because the InStream object is empty.');
        Check(Format(Item.Pics.Count()), Format(0));
        Check(Format(Item.AreFieldsLoaded(Item.Pics)), Format(false));
    end;

    [Test]
    procedure MSetUsedNull3_NF()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
    begin
        TB.CreateInStream(IStr);
        Check(Format(IsNullGuid(Item.Pics.ImportStream(IStr, 'a', 'text/plain'))), Format(true));
        Check(Format(Item.Pics.Count()), Format(0));
        Check(Format(Item.AreFieldsLoaded(Item.Pics)), Format(false));
    end;

    [Test]
    procedure MSetStmtErrors3_FC()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        TB.CreateInStream(IStr);
        asserterror Item.Pics.ImportStream(IStr, 'a', 'text/plain');
        Check(GetLastErrorText(), 'Media object cannot be imported because the InStream object is empty.');
        Check(Format(Item.Pics.Count()), Format(0));
        Check(Format(Item.AreFieldsLoaded(Item.Pics)), Format(false));
    end;

    [Test]
    procedure MSetUsedNull3_FC()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
        TB.CreateInStream(IStr);
        Check(Format(IsNullGuid(Item.Pics.ImportStream(IStr, 'a', 'text/plain'))), Format(true));
        Check(Format(Item.Pics.Count()), Format(0));
        Check(Format(Item.AreFieldsLoaded(Item.Pics)), Format(false));
    end;

    [Test]
    procedure MSetStmtFilled3()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
        TB2: Codeunit "Temp Blob";
        EmptyStr: InStream;
        Before: Guid;
    begin
        Src(TB, IStr);
        Item.Pics.ImportStream(IStr, 'seed');
        Before := Item.Pics.MediaId();
        TB2.CreateInStream(EmptyStr);
        asserterror Item.Pics.ImportStream(EmptyStr, 'a', 'text/plain');
        Check(GetLastErrorText(), 'Media object cannot be imported because the InStream object is empty.');
    end;

    [Test]
    procedure MSetUsedFilled3()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
        TB2: Codeunit "Temp Blob";
        EmptyStr: InStream;
        Before: Guid;
    begin
        Src(TB, IStr);
        Item.Pics.ImportStream(IStr, 'seed');
        Before := Item.Pics.MediaId();
        TB2.CreateInStream(EmptyStr);
        Check(Format(IsNullGuid(Item.Pics.ImportStream(EmptyStr, 'a', 'text/plain'))), Format(true));
        Check(Format(Item.Pics.MediaId() = Before), Format(true));
        Check(Format(Item.Pics.Count()), Format(1));
    end;

    [Test]
    procedure MSetTryFunctionError()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
    begin
        TB.CreateInStream(IStr);
        Check(Format(TryMSet(Item, IStr)), Format(false));
        Check(GetLastErrorText(), 'Media object cannot be imported because the InStream object is empty.');
        Check(Format(Item.AreFieldsLoaded(Item.Pics)), Format(false));
    end;

    [Test]
    procedure MediaErrorCodeAndSafeText()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
    begin
        TB.CreateInStream(IStr);
        asserterror Item.Pic.ImportStream(IStr, 'a');
        Check(GetLastErrorCode(), 'EmptyMediaStream');
        Check(GetLastErrorText(true), 'Media object cannot be imported because the InStream object is empty.');
    end;

    [Test]
    procedure MSetErrorCodeAndSafeText()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
    begin
        TB.CreateInStream(IStr);
        asserterror Item.Pics.ImportStream(IStr, 'a');
        Check(GetLastErrorCode(), 'EmptyMediaStream');
        Check(GetLastErrorText(true), 'Media object cannot be imported because the InStream object is empty.');
    end;

    [Test]
    procedure MediaUsedLastError2()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
        Id: Guid;
    begin
        TB.CreateInStream(IStr);
        ClearLastError();
        Id := Item.Pic.ImportStream(IStr, 'a');
        Check(Format(IsNullGuid(Id)), Format(true));
        Check(GetLastErrorText(), 'Media object cannot be imported because the InStream object is empty.');
        Check(GetLastErrorCode(), 'EmptyMediaStream');
        Check(GetLastErrorText(true), 'Media object cannot be imported because the InStream object is empty.');
    end;

    [Test]
    procedure MediaUsedLastErrorDocx()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
        Id: Guid;
    begin
        TB.CreateInStream(IStr);
        ClearLastError();
        Id := Item.Pic.ImportStream(IStr, 'a', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document');
        Check(Format(IsNullGuid(Id)), Format(true));
        Check(GetLastErrorText(), 'Media object cannot be imported because the InStream object is empty.');
        Check(GetLastErrorCode(), 'EmptyMediaStream');
        Check(GetLastErrorText(true), 'Media object cannot be imported because the InStream object is empty.');
    end;

    [Test]
    procedure MediaUsedLastErrorPng()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
        Id: Guid;
    begin
        TB.CreateInStream(IStr);
        ClearLastError();
        Id := Item.Pic.ImportStream(IStr, 'a', 'image/png');
        Check(Format(IsNullGuid(Id)), Format(true));
        Check(GetLastErrorText(), 'Media object cannot be imported because the InStream object is empty.');
        Check(GetLastErrorCode(), 'EmptyMediaStream');
        Check(GetLastErrorText(true), 'Media object cannot be imported because the InStream object is empty.');
    end;

    [Test]
    procedure MediaUsedLastErrorText()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
        Id: Guid;
    begin
        TB.CreateInStream(IStr);
        ClearLastError();
        Id := Item.Pic.ImportStream(IStr, 'a', 'text/plain');
        Check(Format(IsNullGuid(Id)), Format(true));
        Check(GetLastErrorText(), 'Media object cannot be imported because the InStream object is empty.');
        Check(GetLastErrorCode(), 'EmptyMediaStream');
        Check(GetLastErrorText(true), 'Media object cannot be imported because the InStream object is empty.');
    end;

    [Test]
    procedure MediaUsedLastErrorBlank()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
        Id: Guid;
    begin
        TB.CreateInStream(IStr);
        ClearLastError();
        Id := Item.Pic.ImportStream(IStr, 'a', '');
        Check(Format(IsNullGuid(Id)), Format(true));
        Check(GetLastErrorText(), 'Media object cannot be imported because the InStream object is empty.');
        Check(GetLastErrorCode(), 'EmptyMediaStream');
        Check(GetLastErrorText(true), 'Media object cannot be imported because the InStream object is empty.');
    end;

    [Test]
    procedure MediaUsedLastError2Filled()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
        Seeded: Codeunit "Temp Blob";
        SeededStr: InStream;
        Id: Guid;
    begin
        Src(Seeded, SeededStr);
        Item.Pic.ImportStream(SeededStr, 'seed');
        TB.CreateInStream(IStr);
        ClearLastError();
        Id := Item.Pic.ImportStream(IStr, 'a');
        Check(Format(IsNullGuid(Id)), Format(true));
        Check(GetLastErrorText(), 'Media object cannot be imported because the InStream object is empty.');
        Check(GetLastErrorCode(), 'EmptyMediaStream');
        Check(GetLastErrorText(true), 'Media object cannot be imported because the InStream object is empty.');
    end;

    [Test]
    procedure MediaUsedLastErrorDocxFilled()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
        Seeded: Codeunit "Temp Blob";
        SeededStr: InStream;
        Id: Guid;
    begin
        Src(Seeded, SeededStr);
        Item.Pic.ImportStream(SeededStr, 'seed');
        TB.CreateInStream(IStr);
        ClearLastError();
        Id := Item.Pic.ImportStream(IStr, 'a', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document');
        Check(Format(IsNullGuid(Id)), Format(true));
        Check(GetLastErrorText(), 'Media object cannot be imported because the InStream object is empty.');
        Check(GetLastErrorCode(), 'EmptyMediaStream');
        Check(GetLastErrorText(true), 'Media object cannot be imported because the InStream object is empty.');
    end;

    [Test]
    procedure MediaUsedLastErrorOverEarlier()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
        Id: Guid;
    begin
        TB.CreateInStream(IStr);
        asserterror Error('earlier');
        Id := Item.Pic.ImportStream(IStr, 'a');
        Check(Format(IsNullGuid(Id)), Format(true));
        Check(GetLastErrorText(), 'Media object cannot be imported because the InStream object is empty.');
        Check(GetLastErrorCode(), 'EmptyMediaStream');
        Check(GetLastErrorText(true), 'Media object cannot be imported because the InStream object is empty.');
    end;

    [Test]
    procedure MSetUsedLastError2()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
        Id: Guid;
    begin
        TB.CreateInStream(IStr);
        ClearLastError();
        Id := Item.Pics.ImportStream(IStr, 'a');
        Check(Format(IsNullGuid(Id)), Format(true));
        Check(GetLastErrorText(), 'Media object cannot be imported because the InStream object is empty.');
        Check(GetLastErrorCode(), 'EmptyMediaStream');
        Check(GetLastErrorText(true), 'Media object cannot be imported because the InStream object is empty.');
    end;

    [Test]
    procedure MSetUsedLastErrorDocx()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
        Id: Guid;
    begin
        TB.CreateInStream(IStr);
        ClearLastError();
        Id := Item.Pics.ImportStream(IStr, 'a', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document');
        Check(Format(IsNullGuid(Id)), Format(true));
        Check(GetLastErrorText(), 'Media object cannot be imported because the InStream object is empty.');
        Check(GetLastErrorCode(), 'EmptyMediaStream');
        Check(GetLastErrorText(true), 'Media object cannot be imported because the InStream object is empty.');
    end;

    [Test]
    procedure MSetUsedLastErrorPng()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
        Id: Guid;
    begin
        TB.CreateInStream(IStr);
        ClearLastError();
        Id := Item.Pics.ImportStream(IStr, 'a', 'image/png');
        Check(Format(IsNullGuid(Id)), Format(true));
        Check(GetLastErrorText(), 'Media object cannot be imported because the InStream object is empty.');
        Check(GetLastErrorCode(), 'EmptyMediaStream');
        Check(GetLastErrorText(true), 'Media object cannot be imported because the InStream object is empty.');
    end;

    [Test]
    procedure MSetUsedLastErrorText()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
        Id: Guid;
    begin
        TB.CreateInStream(IStr);
        ClearLastError();
        Id := Item.Pics.ImportStream(IStr, 'a', 'text/plain');
        Check(Format(IsNullGuid(Id)), Format(true));
        Check(GetLastErrorText(), 'Media object cannot be imported because the InStream object is empty.');
        Check(GetLastErrorCode(), 'EmptyMediaStream');
        Check(GetLastErrorText(true), 'Media object cannot be imported because the InStream object is empty.');
    end;

    [Test]
    procedure MSetUsedLastErrorBlank()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
        Id: Guid;
    begin
        TB.CreateInStream(IStr);
        ClearLastError();
        Id := Item.Pics.ImportStream(IStr, 'a', '');
        Check(Format(IsNullGuid(Id)), Format(true));
        Check(GetLastErrorText(), 'Media object cannot be imported because the InStream object is empty.');
        Check(GetLastErrorCode(), 'EmptyMediaStream');
        Check(GetLastErrorText(true), 'Media object cannot be imported because the InStream object is empty.');
    end;

    [Test]
    procedure MSetUsedLastError2Filled()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
        Seeded: Codeunit "Temp Blob";
        SeededStr: InStream;
        Id: Guid;
    begin
        Src(Seeded, SeededStr);
        Item.Pics.ImportStream(SeededStr, 'seed');
        TB.CreateInStream(IStr);
        ClearLastError();
        Id := Item.Pics.ImportStream(IStr, 'a');
        Check(Format(IsNullGuid(Id)), Format(true));
        Check(GetLastErrorText(), 'Media object cannot be imported because the InStream object is empty.');
        Check(GetLastErrorCode(), 'EmptyMediaStream');
        Check(GetLastErrorText(true), 'Media object cannot be imported because the InStream object is empty.');
    end;

    [Test]
    procedure MSetUsedLastErrorDocxFilled()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
        Seeded: Codeunit "Temp Blob";
        SeededStr: InStream;
        Id: Guid;
    begin
        Src(Seeded, SeededStr);
        Item.Pics.ImportStream(SeededStr, 'seed');
        TB.CreateInStream(IStr);
        ClearLastError();
        Id := Item.Pics.ImportStream(IStr, 'a', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document');
        Check(Format(IsNullGuid(Id)), Format(true));
        Check(GetLastErrorText(), 'Media object cannot be imported because the InStream object is empty.');
        Check(GetLastErrorCode(), 'EmptyMediaStream');
        Check(GetLastErrorText(true), 'Media object cannot be imported because the InStream object is empty.');
    end;

    [Test]
    procedure MSetUsedLastErrorOverEarlier()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
        Id: Guid;
    begin
        TB.CreateInStream(IStr);
        asserterror Error('earlier');
        Id := Item.Pics.ImportStream(IStr, 'a');
        Check(Format(IsNullGuid(Id)), Format(true));
        Check(GetLastErrorText(), 'Media object cannot be imported because the InStream object is empty.');
        Check(GetLastErrorCode(), 'EmptyMediaStream');
        Check(GetLastErrorText(true), 'Media object cannot be imported because the InStream object is empty.');
    end;

    [Test]
    procedure MediaUsedLastErrorFourArgs()
    var
        Item: Record "OVN R4 Item";
        TB: Codeunit "Temp Blob";
        IStr: InStream;
        Id: Guid;
    begin
        TB.CreateInStream(IStr);
        ClearLastError();
        Id := Item.Pic.ImportStream(IStr, 'a', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document', 'a.docx');
        Check(Format(IsNullGuid(Id)), Format(true));
        Check(GetLastErrorText(), 'Media object cannot be imported because the InStream object is empty.');
        Check(GetLastErrorCode(), 'EmptyMediaStream');
        Check(GetLastErrorText(true), 'Media object cannot be imported because the InStream object is empty.');
    end;

    [TryFunction]
    local procedure TryMedia(var Item: Record "OVN R4 Item"; var IStr: InStream)
    begin
        Item.Pic.ImportStream(IStr, 'a');
    end;

    [TryFunction]
    local procedure TryMSet(var Item: Record "OVN R4 Item"; var IStr: InStream)
    begin
        Item.Pics.ImportStream(IStr, 'a');
    end;

    local procedure Src(var TB: Codeunit "Temp Blob"; var IStr: InStream)
    var
        OStr: OutStream;
    begin
        TB.CreateOutStream(OStr);
        OStr.WriteText('abc');
        TB.CreateInStream(IStr);
    end;

    local procedure Seed()
    var
        Item: Record "OVN R4 Item";
    begin
        Item.DeleteAll();
        Item."No." := 'A';
        Item.Insert();
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('expected <%1> got <%2>', Expected, Actual);
    end;
}
