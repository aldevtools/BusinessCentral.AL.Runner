// Objects of the neighbor app of xrec-one-per-operation: the table of the probe app of corpus PR 2109 (XRecOwnWritesObjects.al,
// table 'LT XW Row' with its extension, log, helper and subscribers), with the two writers Mark and SetView added to OnInsert.
// local object: the table, table extension and subscriber layout and the xRec writers at each site are what the tests measure.
// Objects of the xRec own-write probe (al-runner issue 10170; the shapes al-runner pull request 10173 serves: code that WRITES xRec
// in a trigger). Table "LT XW Row" (K Code[10]; FldA, FldC Code[10]; FldB Integer; Txt, Dec, Date, Time, DateTime, Boolean,
// Option, Enum, Guid, BigInteger, Blob and Media fields), its table extension "LT XW Row Ext", the log "LT XW Log" and the
// subscribers "LT XW Subs". Every read site logs Rec and xRec into the log. The table's OnInsert, OnDelete and OnRename and
// every Before/On/After trigger of the extension and every Insert/Delete/Rename event subscriber can run one writer, chosen by
// Log.SetWrite(site) and Log.SetAction(name). Writers: one field of each type, several fields, the key field, xRec := Rec,
// TransferFields, Copy, Init, Clear, Validate, SetRange/SetCurrentKey/Reset on xRec, xRec passed by var to a codeunit that
// does the same, and table procedures that write their own xRec.
// Fixtures used: own objects 50458-50464 (this file and XRecOwnWritesTests.al), Probe Observer (codeunit 69160).
enum 50463 "LT XW Color"
{
    Extensible = true;

    value(0; " ") { }
    value(1; Green) { }
    value(2; Red) { }
}

table 50458 "LT XW Row"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; K; Code[10]) { }
        field(2; FldA; Code[10]) { }
        field(3; FldB; Integer) { }
        field(4; FldC; Code[10]) { }
        field(5; TxtF; Text[30]) { }
        field(6; DecF; Decimal) { }
        field(7; DateF; Date) { }
        field(8; TimeF; Time) { }
        field(9; DtmF; DateTime) { }
        field(10; BoolF; Boolean) { }
        field(11; OptF; Option) { OptionMembers = " ",One,Two; }
        field(12; EnumF; Enum "LT XW Color") { }
        field(13; GuidF; Guid) { }
        field(14; BigF; BigInteger) { }
        field(15; BlobF; Blob) { }
        field(16; MediaF; Media) { }
    }

    keys
    {
        key(PK; K) { Clustered = true; }
        key(Sec; FldA) { }
    }

    var
        Log: Codeunit "LT XW Log";
        Helper: Codeunit "LT XW Helper";
    trigger OnInsert()
    var
        OutS: OutStream;
        InS: InStream;
    begin
        Log.Site('T.I', Rec, xRec);
        if Log.GetWrite() = 'T.I' then begin
            case Log.GetAction() of
                'C':
                    xRec.FldC := 'TW';
                'Txt':
                    xRec.TxtF := 'TXT';
                'Dec':
                    xRec.DecF := 12.5;
                'Int':
                    xRec.FldB := 77;
                'Date':
                    xRec.DateF := 20200605D;
                'Time':
                    xRec.TimeF := 123456T;
                'Dtm':
                    xRec.DtmF := CreateDateTime(20200605D, 123456T);
                'Bool':
                    xRec.BoolF := true;
                'Opt':
                    xRec.OptF := xRec.OptF::Two;
                'Enum':
                    xRec.EnumF := xRec.EnumF::Green;
                'Guid':
                    Evaluate(xRec.GuidF, '{11111111-2222-3333-4444-555555555555}');
                'Big':
                    xRec.BigF := 123456789012L;
                'Blob':
                    begin xRec.BlobF.CreateOutStream(OutS); OutS.WriteText('BLOBX'); end;
                'Media':
                    begin Helper.Stream(InS); xRec.MediaF.ImportStream(InS, 'xr'); end;
                'Two':
                    begin xRec.FldA := 'TA'; xRec.FldC := 'TC'; end;
                'Mixed':
                    begin xRec.FldC := 'TC'; xRec.DecF := 12.5; xRec.BoolF := true; end;
                'Key':
                    xRec.K := 'ZZ';
                'KeyC':
                    begin xRec.K := 'ZZ'; xRec.FldC := 'TC'; end;
                'Assign':
                    begin Rec.FldB := 99; xRec := Rec; end;
                'Init':
                    xRec.Init();
                'Transfer':
                    begin Rec.FldB := 99; xRec.TransferFields(Rec); end;
                'Copy':
                    begin Rec.FldB := 99; xRec.Copy(Rec); end;
                'Clear':
                    Clear(xRec);
                'Filter':
                    begin xRec.SetRange(FldA, 'FA'); xRec.FldC := 'TW'; end;
                'CurKey':
                    begin xRec.SetCurrentKey(FldA); xRec.FldC := 'TW'; end;
                'Reset':
                    begin xRec.Reset(); xRec.FldC := 'TW'; end;
                'Mark':
                    begin xRec.Mark(true); xRec.FldC := 'TW'; end;
                'SetView':
                    begin xRec.SetView('WHERE(FldA=CONST(FA))'); xRec.FldC := 'TW'; end;
                'Validate':
                    xRec.Validate(FldA, 'VA');
                'Var':
                    Helper.VarC(xRec);
                'VarDec':
                    Helper.VarDec(xRec);
                'VarTwo':
                    Helper.VarTwo(xRec);
                'VarAssign':
                    begin Rec.FldB := 99; Helper.VarAssign(xRec, Rec); end;
                'VarInit':
                    Helper.VarInit(xRec);
                'VarClear':
                    Helper.VarClear(xRec);
                'VarKey':
                    Helper.VarKey(xRec);
                'Proc':
                    Rec.WProcC();
                'ProcDec':
                    Rec.WProcDec();
                'ProcTwo':
                    Rec.WProcTwo();
                'ProcAssign':
                    Rec.WProcAssign();
                'ProcInit':
                    Rec.WProcInit();
                'ProcKey':
                    Rec.WProcKey();
                'ProcVar':
                    Rec.WProcVar();
                'ProcFilter':
                    Rec.WProcFilter();
            end;
            Log.Site('T.I+', Rec, xRec);
        end;
    end;

    trigger OnDelete()
    var
        OutS: OutStream;
        InS: InStream;
    begin
        Log.Site('T.D', Rec, xRec);
        if Log.GetWrite() = 'T.D' then begin
            case Log.GetAction() of
                'C':
                    xRec.FldC := 'TW';
                'Txt':
                    xRec.TxtF := 'TXT';
                'Dec':
                    xRec.DecF := 12.5;
                'Int':
                    xRec.FldB := 77;
                'Date':
                    xRec.DateF := 20200605D;
                'Time':
                    xRec.TimeF := 123456T;
                'Dtm':
                    xRec.DtmF := CreateDateTime(20200605D, 123456T);
                'Bool':
                    xRec.BoolF := true;
                'Opt':
                    xRec.OptF := xRec.OptF::Two;
                'Enum':
                    xRec.EnumF := xRec.EnumF::Green;
                'Guid':
                    Evaluate(xRec.GuidF, '{11111111-2222-3333-4444-555555555555}');
                'Big':
                    xRec.BigF := 123456789012L;
                'Blob':
                    begin xRec.BlobF.CreateOutStream(OutS); OutS.WriteText('BLOBX'); end;
                'Media':
                    begin Helper.Stream(InS); xRec.MediaF.ImportStream(InS, 'xr'); end;
                'Two':
                    begin xRec.FldA := 'TA'; xRec.FldC := 'TC'; end;
                'Mixed':
                    begin xRec.FldC := 'TC'; xRec.DecF := 12.5; xRec.BoolF := true; end;
                'Key':
                    xRec.K := 'ZZ';
                'KeyC':
                    begin xRec.K := 'ZZ'; xRec.FldC := 'TC'; end;
                'Assign':
                    begin Rec.FldB := 99; xRec := Rec; end;
                'Init':
                    xRec.Init();
                'Transfer':
                    begin Rec.FldB := 99; xRec.TransferFields(Rec); end;
                'Copy':
                    begin Rec.FldB := 99; xRec.Copy(Rec); end;
                'Clear':
                    Clear(xRec);
                'Filter':
                    begin xRec.SetRange(FldA, 'FA'); xRec.FldC := 'TW'; end;
                'CurKey':
                    begin xRec.SetCurrentKey(FldA); xRec.FldC := 'TW'; end;
                'Reset':
                    begin xRec.Reset(); xRec.FldC := 'TW'; end;
                'Validate':
                    xRec.Validate(FldA, 'VA');
                'Var':
                    Helper.VarC(xRec);
                'VarDec':
                    Helper.VarDec(xRec);
                'VarTwo':
                    Helper.VarTwo(xRec);
                'VarAssign':
                    begin Rec.FldB := 99; Helper.VarAssign(xRec, Rec); end;
                'VarInit':
                    Helper.VarInit(xRec);
                'VarClear':
                    Helper.VarClear(xRec);
                'VarKey':
                    Helper.VarKey(xRec);
                'Proc':
                    Rec.WProcC();
                'ProcDec':
                    Rec.WProcDec();
                'ProcTwo':
                    Rec.WProcTwo();
                'ProcAssign':
                    Rec.WProcAssign();
                'ProcInit':
                    Rec.WProcInit();
                'ProcKey':
                    Rec.WProcKey();
                'ProcVar':
                    Rec.WProcVar();
                'ProcFilter':
                    Rec.WProcFilter();
            end;
            Log.Site('T.D+', Rec, xRec);
        end;
    end;

    trigger OnRename()
    var
        OutS: OutStream;
        InS: InStream;
    begin
        Log.Site('T.R', Rec, xRec);
        if Log.GetWrite() = 'T.R' then begin
            case Log.GetAction() of
                'C':
                    xRec.FldC := 'TW';
                'Txt':
                    xRec.TxtF := 'TXT';
                'Dec':
                    xRec.DecF := 12.5;
                'Int':
                    xRec.FldB := 77;
                'Date':
                    xRec.DateF := 20200605D;
                'Time':
                    xRec.TimeF := 123456T;
                'Dtm':
                    xRec.DtmF := CreateDateTime(20200605D, 123456T);
                'Bool':
                    xRec.BoolF := true;
                'Opt':
                    xRec.OptF := xRec.OptF::Two;
                'Enum':
                    xRec.EnumF := xRec.EnumF::Green;
                'Guid':
                    Evaluate(xRec.GuidF, '{11111111-2222-3333-4444-555555555555}');
                'Big':
                    xRec.BigF := 123456789012L;
                'Blob':
                    begin xRec.BlobF.CreateOutStream(OutS); OutS.WriteText('BLOBX'); end;
                'Media':
                    begin Helper.Stream(InS); xRec.MediaF.ImportStream(InS, 'xr'); end;
                'Two':
                    begin xRec.FldA := 'TA'; xRec.FldC := 'TC'; end;
                'Mixed':
                    begin xRec.FldC := 'TC'; xRec.DecF := 12.5; xRec.BoolF := true; end;
                'Key':
                    xRec.K := 'ZZ';
                'KeyC':
                    begin xRec.K := 'ZZ'; xRec.FldC := 'TC'; end;
                'Assign':
                    begin Rec.FldB := 99; xRec := Rec; end;
                'Init':
                    xRec.Init();
                'Transfer':
                    begin Rec.FldB := 99; xRec.TransferFields(Rec); end;
                'Copy':
                    begin Rec.FldB := 99; xRec.Copy(Rec); end;
                'Clear':
                    Clear(xRec);
                'Filter':
                    begin xRec.SetRange(FldA, 'FA'); xRec.FldC := 'TW'; end;
                'CurKey':
                    begin xRec.SetCurrentKey(FldA); xRec.FldC := 'TW'; end;
                'Reset':
                    begin xRec.Reset(); xRec.FldC := 'TW'; end;
                'Validate':
                    xRec.Validate(FldA, 'VA');
                'Var':
                    Helper.VarC(xRec);
                'VarDec':
                    Helper.VarDec(xRec);
                'VarTwo':
                    Helper.VarTwo(xRec);
                'VarAssign':
                    begin Rec.FldB := 99; Helper.VarAssign(xRec, Rec); end;
                'VarInit':
                    Helper.VarInit(xRec);
                'VarClear':
                    Helper.VarClear(xRec);
                'VarKey':
                    Helper.VarKey(xRec);
                'Proc':
                    Rec.WProcC();
                'ProcDec':
                    Rec.WProcDec();
                'ProcTwo':
                    Rec.WProcTwo();
                'ProcAssign':
                    Rec.WProcAssign();
                'ProcInit':
                    Rec.WProcInit();
                'ProcKey':
                    Rec.WProcKey();
                'ProcVar':
                    Rec.WProcVar();
                'ProcFilter':
                    Rec.WProcFilter();
            end;
            Log.Site('T.R+', Rec, xRec);
        end;
    end;

    procedure ReadX()
    begin
        Log.Site('P.X', Rec, xRec);
    end;

    procedure WProcC()
    begin
        xRec.FldC := 'PMUT';
    end;

    procedure WProcDec()
    begin
        xRec.DecF := 12.5;
    end;

    procedure WProcTwo()
    begin
        xRec.FldA := 'PA';
        xRec.FldC := 'PC';
    end;

    procedure WProcAssign()
    begin
        FldB := 99;
        xRec := Rec;
    end;

    procedure WProcInit()
    begin
        xRec.Init();
    end;

    procedure WProcKey()
    begin
        xRec.K := 'ZZ';
    end;

    procedure WProcVar()
    begin
        Helper.VarC(xRec);
    end;

    procedure WProcFilter()
    begin
        xRec.SetRange(FldA, 'FA');
        xRec.FldC := 'PC';
    end;
}

tableextension 50459 "LT XW Row Ext" extends "LT XW Row"
{
    var
        Log: Codeunit "LT XW Log";
        Helper: Codeunit "LT XW Helper";

    trigger OnBeforeInsert()
    var
        OutS: OutStream;
        InS: InStream;
    begin
        Log.Site('E.BI', Rec, xRec);
        if Log.GetWrite() = 'E.BI' then begin
            case Log.GetAction() of
                'C':
                    xRec.FldC := 'TW';
                'Txt':
                    xRec.TxtF := 'TXT';
                'Dec':
                    xRec.DecF := 12.5;
                'Int':
                    xRec.FldB := 77;
                'Date':
                    xRec.DateF := 20200605D;
                'Time':
                    xRec.TimeF := 123456T;
                'Dtm':
                    xRec.DtmF := CreateDateTime(20200605D, 123456T);
                'Bool':
                    xRec.BoolF := true;
                'Opt':
                    xRec.OptF := xRec.OptF::Two;
                'Enum':
                    xRec.EnumF := xRec.EnumF::Green;
                'Guid':
                    Evaluate(xRec.GuidF, '{11111111-2222-3333-4444-555555555555}');
                'Big':
                    xRec.BigF := 123456789012L;
                'Blob':
                    begin xRec.BlobF.CreateOutStream(OutS); OutS.WriteText('BLOBX'); end;
                'Media':
                    begin Helper.Stream(InS); xRec.MediaF.ImportStream(InS, 'xr'); end;
                'Two':
                    begin xRec.FldA := 'TA'; xRec.FldC := 'TC'; end;
                'Mixed':
                    begin xRec.FldC := 'TC'; xRec.DecF := 12.5; xRec.BoolF := true; end;
                'Key':
                    xRec.K := 'ZZ';
                'KeyC':
                    begin xRec.K := 'ZZ'; xRec.FldC := 'TC'; end;
                'Assign':
                    begin Rec.FldB := 99; xRec := Rec; end;
                'Init':
                    xRec.Init();
                'Transfer':
                    begin Rec.FldB := 99; xRec.TransferFields(Rec); end;
                'Copy':
                    begin Rec.FldB := 99; xRec.Copy(Rec); end;
                'Clear':
                    Clear(xRec);
                'Filter':
                    begin xRec.SetRange(FldA, 'FA'); xRec.FldC := 'TW'; end;
                'CurKey':
                    begin xRec.SetCurrentKey(FldA); xRec.FldC := 'TW'; end;
                'Reset':
                    begin xRec.Reset(); xRec.FldC := 'TW'; end;
                'Validate':
                    xRec.Validate(FldA, 'VA');
                'Var':
                    Helper.VarC(xRec);
                'VarDec':
                    Helper.VarDec(xRec);
                'VarTwo':
                    Helper.VarTwo(xRec);
                'VarAssign':
                    begin Rec.FldB := 99; Helper.VarAssign(xRec, Rec); end;
                'VarInit':
                    Helper.VarInit(xRec);
                'VarClear':
                    Helper.VarClear(xRec);
                'VarKey':
                    Helper.VarKey(xRec);
                'Proc':
                    Rec.WProcC();
                'ProcDec':
                    Rec.WProcDec();
                'ProcTwo':
                    Rec.WProcTwo();
                'ProcAssign':
                    Rec.WProcAssign();
                'ProcInit':
                    Rec.WProcInit();
                'ProcKey':
                    Rec.WProcKey();
                'ProcVar':
                    Rec.WProcVar();
                'ProcFilter':
                    Rec.WProcFilter();
            end;
            Log.Site('E.BI+', Rec, xRec);
        end;
    end;

    trigger OnInsert()
    var
        OutS: OutStream;
        InS: InStream;
    begin
        Log.Site('E.I', Rec, xRec);
        if Log.GetWrite() = 'E.I' then begin
            case Log.GetAction() of
                'C':
                    xRec.FldC := 'TW';
                'Txt':
                    xRec.TxtF := 'TXT';
                'Dec':
                    xRec.DecF := 12.5;
                'Int':
                    xRec.FldB := 77;
                'Date':
                    xRec.DateF := 20200605D;
                'Time':
                    xRec.TimeF := 123456T;
                'Dtm':
                    xRec.DtmF := CreateDateTime(20200605D, 123456T);
                'Bool':
                    xRec.BoolF := true;
                'Opt':
                    xRec.OptF := xRec.OptF::Two;
                'Enum':
                    xRec.EnumF := xRec.EnumF::Green;
                'Guid':
                    Evaluate(xRec.GuidF, '{11111111-2222-3333-4444-555555555555}');
                'Big':
                    xRec.BigF := 123456789012L;
                'Blob':
                    begin xRec.BlobF.CreateOutStream(OutS); OutS.WriteText('BLOBX'); end;
                'Media':
                    begin Helper.Stream(InS); xRec.MediaF.ImportStream(InS, 'xr'); end;
                'Two':
                    begin xRec.FldA := 'TA'; xRec.FldC := 'TC'; end;
                'Mixed':
                    begin xRec.FldC := 'TC'; xRec.DecF := 12.5; xRec.BoolF := true; end;
                'Key':
                    xRec.K := 'ZZ';
                'KeyC':
                    begin xRec.K := 'ZZ'; xRec.FldC := 'TC'; end;
                'Assign':
                    begin Rec.FldB := 99; xRec := Rec; end;
                'Init':
                    xRec.Init();
                'Transfer':
                    begin Rec.FldB := 99; xRec.TransferFields(Rec); end;
                'Copy':
                    begin Rec.FldB := 99; xRec.Copy(Rec); end;
                'Clear':
                    Clear(xRec);
                'Filter':
                    begin xRec.SetRange(FldA, 'FA'); xRec.FldC := 'TW'; end;
                'CurKey':
                    begin xRec.SetCurrentKey(FldA); xRec.FldC := 'TW'; end;
                'Reset':
                    begin xRec.Reset(); xRec.FldC := 'TW'; end;
                'Validate':
                    xRec.Validate(FldA, 'VA');
                'Var':
                    Helper.VarC(xRec);
                'VarDec':
                    Helper.VarDec(xRec);
                'VarTwo':
                    Helper.VarTwo(xRec);
                'VarAssign':
                    begin Rec.FldB := 99; Helper.VarAssign(xRec, Rec); end;
                'VarInit':
                    Helper.VarInit(xRec);
                'VarClear':
                    Helper.VarClear(xRec);
                'VarKey':
                    Helper.VarKey(xRec);
                'Proc':
                    Rec.WProcC();
                'ProcDec':
                    Rec.WProcDec();
                'ProcTwo':
                    Rec.WProcTwo();
                'ProcAssign':
                    Rec.WProcAssign();
                'ProcInit':
                    Rec.WProcInit();
                'ProcKey':
                    Rec.WProcKey();
                'ProcVar':
                    Rec.WProcVar();
                'ProcFilter':
                    Rec.WProcFilter();
            end;
            Log.Site('E.I+', Rec, xRec);
        end;
    end;

    trigger OnAfterInsert()
    var
        OutS: OutStream;
        InS: InStream;
    begin
        Log.Site('E.AI', Rec, xRec);
        if Log.GetWrite() = 'E.AI' then begin
            case Log.GetAction() of
                'C':
                    xRec.FldC := 'TW';
                'Txt':
                    xRec.TxtF := 'TXT';
                'Dec':
                    xRec.DecF := 12.5;
                'Int':
                    xRec.FldB := 77;
                'Date':
                    xRec.DateF := 20200605D;
                'Time':
                    xRec.TimeF := 123456T;
                'Dtm':
                    xRec.DtmF := CreateDateTime(20200605D, 123456T);
                'Bool':
                    xRec.BoolF := true;
                'Opt':
                    xRec.OptF := xRec.OptF::Two;
                'Enum':
                    xRec.EnumF := xRec.EnumF::Green;
                'Guid':
                    Evaluate(xRec.GuidF, '{11111111-2222-3333-4444-555555555555}');
                'Big':
                    xRec.BigF := 123456789012L;
                'Blob':
                    begin xRec.BlobF.CreateOutStream(OutS); OutS.WriteText('BLOBX'); end;
                'Media':
                    begin Helper.Stream(InS); xRec.MediaF.ImportStream(InS, 'xr'); end;
                'Two':
                    begin xRec.FldA := 'TA'; xRec.FldC := 'TC'; end;
                'Mixed':
                    begin xRec.FldC := 'TC'; xRec.DecF := 12.5; xRec.BoolF := true; end;
                'Key':
                    xRec.K := 'ZZ';
                'KeyC':
                    begin xRec.K := 'ZZ'; xRec.FldC := 'TC'; end;
                'Assign':
                    begin Rec.FldB := 99; xRec := Rec; end;
                'Init':
                    xRec.Init();
                'Transfer':
                    begin Rec.FldB := 99; xRec.TransferFields(Rec); end;
                'Copy':
                    begin Rec.FldB := 99; xRec.Copy(Rec); end;
                'Clear':
                    Clear(xRec);
                'Filter':
                    begin xRec.SetRange(FldA, 'FA'); xRec.FldC := 'TW'; end;
                'CurKey':
                    begin xRec.SetCurrentKey(FldA); xRec.FldC := 'TW'; end;
                'Reset':
                    begin xRec.Reset(); xRec.FldC := 'TW'; end;
                'Validate':
                    xRec.Validate(FldA, 'VA');
                'Var':
                    Helper.VarC(xRec);
                'VarDec':
                    Helper.VarDec(xRec);
                'VarTwo':
                    Helper.VarTwo(xRec);
                'VarAssign':
                    begin Rec.FldB := 99; Helper.VarAssign(xRec, Rec); end;
                'VarInit':
                    Helper.VarInit(xRec);
                'VarClear':
                    Helper.VarClear(xRec);
                'VarKey':
                    Helper.VarKey(xRec);
                'Proc':
                    Rec.WProcC();
                'ProcDec':
                    Rec.WProcDec();
                'ProcTwo':
                    Rec.WProcTwo();
                'ProcAssign':
                    Rec.WProcAssign();
                'ProcInit':
                    Rec.WProcInit();
                'ProcKey':
                    Rec.WProcKey();
                'ProcVar':
                    Rec.WProcVar();
                'ProcFilter':
                    Rec.WProcFilter();
            end;
            Log.Site('E.AI+', Rec, xRec);
        end;
    end;

    trigger OnBeforeDelete()
    var
        OutS: OutStream;
        InS: InStream;
    begin
        Log.Site('E.BD', Rec, xRec);
        if Log.GetWrite() = 'E.BD' then begin
            case Log.GetAction() of
                'C':
                    xRec.FldC := 'TW';
                'Txt':
                    xRec.TxtF := 'TXT';
                'Dec':
                    xRec.DecF := 12.5;
                'Int':
                    xRec.FldB := 77;
                'Date':
                    xRec.DateF := 20200605D;
                'Time':
                    xRec.TimeF := 123456T;
                'Dtm':
                    xRec.DtmF := CreateDateTime(20200605D, 123456T);
                'Bool':
                    xRec.BoolF := true;
                'Opt':
                    xRec.OptF := xRec.OptF::Two;
                'Enum':
                    xRec.EnumF := xRec.EnumF::Green;
                'Guid':
                    Evaluate(xRec.GuidF, '{11111111-2222-3333-4444-555555555555}');
                'Big':
                    xRec.BigF := 123456789012L;
                'Blob':
                    begin xRec.BlobF.CreateOutStream(OutS); OutS.WriteText('BLOBX'); end;
                'Media':
                    begin Helper.Stream(InS); xRec.MediaF.ImportStream(InS, 'xr'); end;
                'Two':
                    begin xRec.FldA := 'TA'; xRec.FldC := 'TC'; end;
                'Mixed':
                    begin xRec.FldC := 'TC'; xRec.DecF := 12.5; xRec.BoolF := true; end;
                'Key':
                    xRec.K := 'ZZ';
                'KeyC':
                    begin xRec.K := 'ZZ'; xRec.FldC := 'TC'; end;
                'Assign':
                    begin Rec.FldB := 99; xRec := Rec; end;
                'Init':
                    xRec.Init();
                'Transfer':
                    begin Rec.FldB := 99; xRec.TransferFields(Rec); end;
                'Copy':
                    begin Rec.FldB := 99; xRec.Copy(Rec); end;
                'Clear':
                    Clear(xRec);
                'Filter':
                    begin xRec.SetRange(FldA, 'FA'); xRec.FldC := 'TW'; end;
                'CurKey':
                    begin xRec.SetCurrentKey(FldA); xRec.FldC := 'TW'; end;
                'Reset':
                    begin xRec.Reset(); xRec.FldC := 'TW'; end;
                'Validate':
                    xRec.Validate(FldA, 'VA');
                'Var':
                    Helper.VarC(xRec);
                'VarDec':
                    Helper.VarDec(xRec);
                'VarTwo':
                    Helper.VarTwo(xRec);
                'VarAssign':
                    begin Rec.FldB := 99; Helper.VarAssign(xRec, Rec); end;
                'VarInit':
                    Helper.VarInit(xRec);
                'VarClear':
                    Helper.VarClear(xRec);
                'VarKey':
                    Helper.VarKey(xRec);
                'Proc':
                    Rec.WProcC();
                'ProcDec':
                    Rec.WProcDec();
                'ProcTwo':
                    Rec.WProcTwo();
                'ProcAssign':
                    Rec.WProcAssign();
                'ProcInit':
                    Rec.WProcInit();
                'ProcKey':
                    Rec.WProcKey();
                'ProcVar':
                    Rec.WProcVar();
                'ProcFilter':
                    Rec.WProcFilter();
            end;
            Log.Site('E.BD+', Rec, xRec);
        end;
    end;

    trigger OnDelete()
    var
        OutS: OutStream;
        InS: InStream;
    begin
        Log.Site('E.D', Rec, xRec);
        if Log.GetWrite() = 'E.D' then begin
            case Log.GetAction() of
                'C':
                    xRec.FldC := 'TW';
                'Txt':
                    xRec.TxtF := 'TXT';
                'Dec':
                    xRec.DecF := 12.5;
                'Int':
                    xRec.FldB := 77;
                'Date':
                    xRec.DateF := 20200605D;
                'Time':
                    xRec.TimeF := 123456T;
                'Dtm':
                    xRec.DtmF := CreateDateTime(20200605D, 123456T);
                'Bool':
                    xRec.BoolF := true;
                'Opt':
                    xRec.OptF := xRec.OptF::Two;
                'Enum':
                    xRec.EnumF := xRec.EnumF::Green;
                'Guid':
                    Evaluate(xRec.GuidF, '{11111111-2222-3333-4444-555555555555}');
                'Big':
                    xRec.BigF := 123456789012L;
                'Blob':
                    begin xRec.BlobF.CreateOutStream(OutS); OutS.WriteText('BLOBX'); end;
                'Media':
                    begin Helper.Stream(InS); xRec.MediaF.ImportStream(InS, 'xr'); end;
                'Two':
                    begin xRec.FldA := 'TA'; xRec.FldC := 'TC'; end;
                'Mixed':
                    begin xRec.FldC := 'TC'; xRec.DecF := 12.5; xRec.BoolF := true; end;
                'Key':
                    xRec.K := 'ZZ';
                'KeyC':
                    begin xRec.K := 'ZZ'; xRec.FldC := 'TC'; end;
                'Assign':
                    begin Rec.FldB := 99; xRec := Rec; end;
                'Init':
                    xRec.Init();
                'Transfer':
                    begin Rec.FldB := 99; xRec.TransferFields(Rec); end;
                'Copy':
                    begin Rec.FldB := 99; xRec.Copy(Rec); end;
                'Clear':
                    Clear(xRec);
                'Filter':
                    begin xRec.SetRange(FldA, 'FA'); xRec.FldC := 'TW'; end;
                'CurKey':
                    begin xRec.SetCurrentKey(FldA); xRec.FldC := 'TW'; end;
                'Reset':
                    begin xRec.Reset(); xRec.FldC := 'TW'; end;
                'Validate':
                    xRec.Validate(FldA, 'VA');
                'Var':
                    Helper.VarC(xRec);
                'VarDec':
                    Helper.VarDec(xRec);
                'VarTwo':
                    Helper.VarTwo(xRec);
                'VarAssign':
                    begin Rec.FldB := 99; Helper.VarAssign(xRec, Rec); end;
                'VarInit':
                    Helper.VarInit(xRec);
                'VarClear':
                    Helper.VarClear(xRec);
                'VarKey':
                    Helper.VarKey(xRec);
                'Proc':
                    Rec.WProcC();
                'ProcDec':
                    Rec.WProcDec();
                'ProcTwo':
                    Rec.WProcTwo();
                'ProcAssign':
                    Rec.WProcAssign();
                'ProcInit':
                    Rec.WProcInit();
                'ProcKey':
                    Rec.WProcKey();
                'ProcVar':
                    Rec.WProcVar();
                'ProcFilter':
                    Rec.WProcFilter();
            end;
            Log.Site('E.D+', Rec, xRec);
        end;
    end;

    trigger OnAfterDelete()
    var
        OutS: OutStream;
        InS: InStream;
    begin
        Log.Site('E.AD', Rec, xRec);
        if Log.GetWrite() = 'E.AD' then begin
            case Log.GetAction() of
                'C':
                    xRec.FldC := 'TW';
                'Txt':
                    xRec.TxtF := 'TXT';
                'Dec':
                    xRec.DecF := 12.5;
                'Int':
                    xRec.FldB := 77;
                'Date':
                    xRec.DateF := 20200605D;
                'Time':
                    xRec.TimeF := 123456T;
                'Dtm':
                    xRec.DtmF := CreateDateTime(20200605D, 123456T);
                'Bool':
                    xRec.BoolF := true;
                'Opt':
                    xRec.OptF := xRec.OptF::Two;
                'Enum':
                    xRec.EnumF := xRec.EnumF::Green;
                'Guid':
                    Evaluate(xRec.GuidF, '{11111111-2222-3333-4444-555555555555}');
                'Big':
                    xRec.BigF := 123456789012L;
                'Blob':
                    begin xRec.BlobF.CreateOutStream(OutS); OutS.WriteText('BLOBX'); end;
                'Media':
                    begin Helper.Stream(InS); xRec.MediaF.ImportStream(InS, 'xr'); end;
                'Two':
                    begin xRec.FldA := 'TA'; xRec.FldC := 'TC'; end;
                'Mixed':
                    begin xRec.FldC := 'TC'; xRec.DecF := 12.5; xRec.BoolF := true; end;
                'Key':
                    xRec.K := 'ZZ';
                'KeyC':
                    begin xRec.K := 'ZZ'; xRec.FldC := 'TC'; end;
                'Assign':
                    begin Rec.FldB := 99; xRec := Rec; end;
                'Init':
                    xRec.Init();
                'Transfer':
                    begin Rec.FldB := 99; xRec.TransferFields(Rec); end;
                'Copy':
                    begin Rec.FldB := 99; xRec.Copy(Rec); end;
                'Clear':
                    Clear(xRec);
                'Filter':
                    begin xRec.SetRange(FldA, 'FA'); xRec.FldC := 'TW'; end;
                'CurKey':
                    begin xRec.SetCurrentKey(FldA); xRec.FldC := 'TW'; end;
                'Reset':
                    begin xRec.Reset(); xRec.FldC := 'TW'; end;
                'Validate':
                    xRec.Validate(FldA, 'VA');
                'Var':
                    Helper.VarC(xRec);
                'VarDec':
                    Helper.VarDec(xRec);
                'VarTwo':
                    Helper.VarTwo(xRec);
                'VarAssign':
                    begin Rec.FldB := 99; Helper.VarAssign(xRec, Rec); end;
                'VarInit':
                    Helper.VarInit(xRec);
                'VarClear':
                    Helper.VarClear(xRec);
                'VarKey':
                    Helper.VarKey(xRec);
                'Proc':
                    Rec.WProcC();
                'ProcDec':
                    Rec.WProcDec();
                'ProcTwo':
                    Rec.WProcTwo();
                'ProcAssign':
                    Rec.WProcAssign();
                'ProcInit':
                    Rec.WProcInit();
                'ProcKey':
                    Rec.WProcKey();
                'ProcVar':
                    Rec.WProcVar();
                'ProcFilter':
                    Rec.WProcFilter();
            end;
            Log.Site('E.AD+', Rec, xRec);
        end;
    end;

    trigger OnBeforeRename()
    var
        OutS: OutStream;
        InS: InStream;
    begin
        Log.Site('E.BR', Rec, xRec);
        if Log.GetWrite() = 'E.BR' then begin
            case Log.GetAction() of
                'C':
                    xRec.FldC := 'TW';
                'Txt':
                    xRec.TxtF := 'TXT';
                'Dec':
                    xRec.DecF := 12.5;
                'Int':
                    xRec.FldB := 77;
                'Date':
                    xRec.DateF := 20200605D;
                'Time':
                    xRec.TimeF := 123456T;
                'Dtm':
                    xRec.DtmF := CreateDateTime(20200605D, 123456T);
                'Bool':
                    xRec.BoolF := true;
                'Opt':
                    xRec.OptF := xRec.OptF::Two;
                'Enum':
                    xRec.EnumF := xRec.EnumF::Green;
                'Guid':
                    Evaluate(xRec.GuidF, '{11111111-2222-3333-4444-555555555555}');
                'Big':
                    xRec.BigF := 123456789012L;
                'Blob':
                    begin xRec.BlobF.CreateOutStream(OutS); OutS.WriteText('BLOBX'); end;
                'Media':
                    begin Helper.Stream(InS); xRec.MediaF.ImportStream(InS, 'xr'); end;
                'Two':
                    begin xRec.FldA := 'TA'; xRec.FldC := 'TC'; end;
                'Mixed':
                    begin xRec.FldC := 'TC'; xRec.DecF := 12.5; xRec.BoolF := true; end;
                'Key':
                    xRec.K := 'ZZ';
                'KeyC':
                    begin xRec.K := 'ZZ'; xRec.FldC := 'TC'; end;
                'Assign':
                    begin Rec.FldB := 99; xRec := Rec; end;
                'Init':
                    xRec.Init();
                'Transfer':
                    begin Rec.FldB := 99; xRec.TransferFields(Rec); end;
                'Copy':
                    begin Rec.FldB := 99; xRec.Copy(Rec); end;
                'Clear':
                    Clear(xRec);
                'Filter':
                    begin xRec.SetRange(FldA, 'FA'); xRec.FldC := 'TW'; end;
                'CurKey':
                    begin xRec.SetCurrentKey(FldA); xRec.FldC := 'TW'; end;
                'Reset':
                    begin xRec.Reset(); xRec.FldC := 'TW'; end;
                'Validate':
                    xRec.Validate(FldA, 'VA');
                'Var':
                    Helper.VarC(xRec);
                'VarDec':
                    Helper.VarDec(xRec);
                'VarTwo':
                    Helper.VarTwo(xRec);
                'VarAssign':
                    begin Rec.FldB := 99; Helper.VarAssign(xRec, Rec); end;
                'VarInit':
                    Helper.VarInit(xRec);
                'VarClear':
                    Helper.VarClear(xRec);
                'VarKey':
                    Helper.VarKey(xRec);
                'Proc':
                    Rec.WProcC();
                'ProcDec':
                    Rec.WProcDec();
                'ProcTwo':
                    Rec.WProcTwo();
                'ProcAssign':
                    Rec.WProcAssign();
                'ProcInit':
                    Rec.WProcInit();
                'ProcKey':
                    Rec.WProcKey();
                'ProcVar':
                    Rec.WProcVar();
                'ProcFilter':
                    Rec.WProcFilter();
            end;
            Log.Site('E.BR+', Rec, xRec);
        end;
    end;

    trigger OnRename()
    var
        OutS: OutStream;
        InS: InStream;
    begin
        Log.Site('E.R', Rec, xRec);
        if Log.GetWrite() = 'E.R' then begin
            case Log.GetAction() of
                'C':
                    xRec.FldC := 'TW';
                'Txt':
                    xRec.TxtF := 'TXT';
                'Dec':
                    xRec.DecF := 12.5;
                'Int':
                    xRec.FldB := 77;
                'Date':
                    xRec.DateF := 20200605D;
                'Time':
                    xRec.TimeF := 123456T;
                'Dtm':
                    xRec.DtmF := CreateDateTime(20200605D, 123456T);
                'Bool':
                    xRec.BoolF := true;
                'Opt':
                    xRec.OptF := xRec.OptF::Two;
                'Enum':
                    xRec.EnumF := xRec.EnumF::Green;
                'Guid':
                    Evaluate(xRec.GuidF, '{11111111-2222-3333-4444-555555555555}');
                'Big':
                    xRec.BigF := 123456789012L;
                'Blob':
                    begin xRec.BlobF.CreateOutStream(OutS); OutS.WriteText('BLOBX'); end;
                'Media':
                    begin Helper.Stream(InS); xRec.MediaF.ImportStream(InS, 'xr'); end;
                'Two':
                    begin xRec.FldA := 'TA'; xRec.FldC := 'TC'; end;
                'Mixed':
                    begin xRec.FldC := 'TC'; xRec.DecF := 12.5; xRec.BoolF := true; end;
                'Key':
                    xRec.K := 'ZZ';
                'KeyC':
                    begin xRec.K := 'ZZ'; xRec.FldC := 'TC'; end;
                'Assign':
                    begin Rec.FldB := 99; xRec := Rec; end;
                'Init':
                    xRec.Init();
                'Transfer':
                    begin Rec.FldB := 99; xRec.TransferFields(Rec); end;
                'Copy':
                    begin Rec.FldB := 99; xRec.Copy(Rec); end;
                'Clear':
                    Clear(xRec);
                'Filter':
                    begin xRec.SetRange(FldA, 'FA'); xRec.FldC := 'TW'; end;
                'CurKey':
                    begin xRec.SetCurrentKey(FldA); xRec.FldC := 'TW'; end;
                'Reset':
                    begin xRec.Reset(); xRec.FldC := 'TW'; end;
                'Validate':
                    xRec.Validate(FldA, 'VA');
                'Var':
                    Helper.VarC(xRec);
                'VarDec':
                    Helper.VarDec(xRec);
                'VarTwo':
                    Helper.VarTwo(xRec);
                'VarAssign':
                    begin Rec.FldB := 99; Helper.VarAssign(xRec, Rec); end;
                'VarInit':
                    Helper.VarInit(xRec);
                'VarClear':
                    Helper.VarClear(xRec);
                'VarKey':
                    Helper.VarKey(xRec);
                'Proc':
                    Rec.WProcC();
                'ProcDec':
                    Rec.WProcDec();
                'ProcTwo':
                    Rec.WProcTwo();
                'ProcAssign':
                    Rec.WProcAssign();
                'ProcInit':
                    Rec.WProcInit();
                'ProcKey':
                    Rec.WProcKey();
                'ProcVar':
                    Rec.WProcVar();
                'ProcFilter':
                    Rec.WProcFilter();
            end;
            Log.Site('E.R+', Rec, xRec);
        end;
    end;

    trigger OnAfterRename()
    var
        OutS: OutStream;
        InS: InStream;
    begin
        Log.Site('E.AR', Rec, xRec);
        if Log.GetWrite() = 'E.AR' then begin
            case Log.GetAction() of
                'C':
                    xRec.FldC := 'TW';
                'Txt':
                    xRec.TxtF := 'TXT';
                'Dec':
                    xRec.DecF := 12.5;
                'Int':
                    xRec.FldB := 77;
                'Date':
                    xRec.DateF := 20200605D;
                'Time':
                    xRec.TimeF := 123456T;
                'Dtm':
                    xRec.DtmF := CreateDateTime(20200605D, 123456T);
                'Bool':
                    xRec.BoolF := true;
                'Opt':
                    xRec.OptF := xRec.OptF::Two;
                'Enum':
                    xRec.EnumF := xRec.EnumF::Green;
                'Guid':
                    Evaluate(xRec.GuidF, '{11111111-2222-3333-4444-555555555555}');
                'Big':
                    xRec.BigF := 123456789012L;
                'Blob':
                    begin xRec.BlobF.CreateOutStream(OutS); OutS.WriteText('BLOBX'); end;
                'Media':
                    begin Helper.Stream(InS); xRec.MediaF.ImportStream(InS, 'xr'); end;
                'Two':
                    begin xRec.FldA := 'TA'; xRec.FldC := 'TC'; end;
                'Mixed':
                    begin xRec.FldC := 'TC'; xRec.DecF := 12.5; xRec.BoolF := true; end;
                'Key':
                    xRec.K := 'ZZ';
                'KeyC':
                    begin xRec.K := 'ZZ'; xRec.FldC := 'TC'; end;
                'Assign':
                    begin Rec.FldB := 99; xRec := Rec; end;
                'Init':
                    xRec.Init();
                'Transfer':
                    begin Rec.FldB := 99; xRec.TransferFields(Rec); end;
                'Copy':
                    begin Rec.FldB := 99; xRec.Copy(Rec); end;
                'Clear':
                    Clear(xRec);
                'Filter':
                    begin xRec.SetRange(FldA, 'FA'); xRec.FldC := 'TW'; end;
                'CurKey':
                    begin xRec.SetCurrentKey(FldA); xRec.FldC := 'TW'; end;
                'Reset':
                    begin xRec.Reset(); xRec.FldC := 'TW'; end;
                'Validate':
                    xRec.Validate(FldA, 'VA');
                'Var':
                    Helper.VarC(xRec);
                'VarDec':
                    Helper.VarDec(xRec);
                'VarTwo':
                    Helper.VarTwo(xRec);
                'VarAssign':
                    begin Rec.FldB := 99; Helper.VarAssign(xRec, Rec); end;
                'VarInit':
                    Helper.VarInit(xRec);
                'VarClear':
                    Helper.VarClear(xRec);
                'VarKey':
                    Helper.VarKey(xRec);
                'Proc':
                    Rec.WProcC();
                'ProcDec':
                    Rec.WProcDec();
                'ProcTwo':
                    Rec.WProcTwo();
                'ProcAssign':
                    Rec.WProcAssign();
                'ProcInit':
                    Rec.WProcInit();
                'ProcKey':
                    Rec.WProcKey();
                'ProcVar':
                    Rec.WProcVar();
                'ProcFilter':
                    Rec.WProcFilter();
            end;
            Log.Site('E.AR+', Rec, xRec);
        end;
    end;

}

codeunit 50460 "LT XW Log"
{
    SingleInstance = true;

    var
        Lines: List of [Text];
        WriteAt: Text;
        ActionName: Text;

    procedure Reset()
    begin
        Clear(Lines);
        WriteAt := '';
        ActionName := '';
    end;

    procedure SetWrite(Site: Text)
    begin
        WriteAt := Site;
    end;

    procedure SetAction(Name: Text)
    begin
        ActionName := Name;
    end;

    procedure GetWrite(): Text
    begin
        exit(WriteAt);
    end;

    procedure GetAction(): Text
    begin
        exit(ActionName);
    end;

    procedure Site(SiteName: Text; var R: Record "LT XW Row"; var X: Record "LT XW Row")
    begin
        Lines.Add(SiteName + ' r=' + Fmt(R) + ' x=' + Fmt(X));
    end;

    procedure SiteRec(SiteName: Text; var R: Record "LT XW Row")
    begin
        Lines.Add(SiteName + ' r=' + Fmt(R));
    end;

    procedure AddText(Value: Text)
    begin
        Lines.Add(Value);
    end;

    procedure Count(): Integer
    begin
        exit(Lines.Count());
    end;

    procedure Line(Index: Integer): Text
    begin
        exit(Lines.Get(Index));
    end;

    // K|FldA|FldB|FldC, then the other fields that are not at their default, then filters and current key.
    procedure FmtV(var X: Record "LT XW Row") Result: Text
    var
        RecRef: RecordRef;
    begin
        Result := X.GetFilters();
        RecRef.GetTable(X);
        Result += ' ck=' + Format(RecRef.CurrentKeyIndex());
    end;

    procedure Fmt(var X: Record "LT XW Row") Result: Text
    var
        InS: InStream;
        Blob: Text;
    begin
        Result := X.K + '|' + X.FldA + '|' + Format(X.FldB) + '|' + X.FldC;
        if X.TxtF <> '' then
            Result += ' Txt=' + X.TxtF;
        if X.DecF <> 0 then
            Result += ' Dec=' + Format(X.DecF);
        if X.DateF <> 0D then
            Result += ' Date=' + Format(X.DateF, 0, 9);
        if X.TimeF <> 0T then
            Result += ' Time=' + Format(X.TimeF, 0, 9);
        if X.DtmF <> 0DT then
            Result += ' Dtm=' + Format(X.DtmF, 0, 9);
        if X.BoolF then
            Result += ' Bool';
        if X.OptF <> X.OptF::" " then
            Result += ' Opt=' + Format(X.OptF);
        if X.EnumF <> X.EnumF::" " then
            Result += ' Enum=' + Format(X.EnumF);
        if not IsNullGuid(X.GuidF) then
            Result += ' Guid=' + Format(X.GuidF);
        if X.BigF <> 0 then
            Result += ' Big=' + Format(X.BigF);
        if X.BlobF.HasValue() then begin
            X.BlobF.CreateInStream(InS);
            InS.ReadText(Blob);
            Result += ' Blob=' + Blob;
        end;
        if X.MediaF.HasValue() then
            Result += ' Media';
        if X.GetFilters() <> '' then
            Result += ' f=' + X.GetFilters();
        if X.CurrentKey() <> 'K' then
            Result += ' ck=' + X.CurrentKey();
    end;
}

codeunit 50462 "LT XW Helper"
{
    var
        Tmp: Record "LT XW Row" temporary;

    procedure Stream(var InS: InStream)
    var
        OutS: OutStream;
    begin
        Tmp.DeleteAll(false);
        Tmp.Init();
        Tmp.K := 'T';
        Tmp.BlobF.CreateOutStream(OutS);
        OutS.WriteText('MEDIA');
        Tmp.Insert(false);
        Tmp.CalcFields(BlobF);
        Tmp.BlobF.CreateInStream(InS);
    end;

    procedure VarC(var X: Record "LT XW Row")
    begin
        X.FldC := 'HW';
    end;

    procedure VarDec(var X: Record "LT XW Row")
    begin
        X.DecF := 12.5;
    end;

    procedure VarTwo(var X: Record "LT XW Row")
    begin
        X.FldA := 'HA';
        X.FldC := 'HC';
    end;

    procedure VarAssign(var X: Record "LT XW Row"; R: Record "LT XW Row")
    begin
        X := R;
    end;

    procedure VarInit(var X: Record "LT XW Row")
    begin
        X.Init();
    end;

    procedure VarClear(var X: Record "LT XW Row")
    begin
        Clear(X);
    end;

    procedure VarKey(var X: Record "LT XW Row")
    begin
        X.K := 'ZZ';
    end;
}

codeunit 50461 "LT XW Subs"
{
    EventSubscriberInstance = Manual;

    var
        Log: Codeunit "LT XW Log";
        Helper: Codeunit "LT XW Helper";

    [EventSubscriber(ObjectType::Table, Database::"LT XW Row", 'OnBeforeInsertEvent', '', false, false)]
    local procedure OnBeforeInsert(var Rec: Record "LT XW Row"; RunTrigger: Boolean)
    begin
        Log.SiteRec('S.BI ' + Format(RunTrigger), Rec);
    end;

    [EventSubscriber(ObjectType::Table, Database::"LT XW Row", 'OnAfterInsertEvent', '', false, false)]
    local procedure OnAfterInsert(var Rec: Record "LT XW Row"; RunTrigger: Boolean)
    begin
        Log.SiteRec('S.AI ' + Format(RunTrigger), Rec);
    end;

    [EventSubscriber(ObjectType::Table, Database::"LT XW Row", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure OnBeforeDelete(var Rec: Record "LT XW Row"; RunTrigger: Boolean)
    begin
        Log.SiteRec('S.BD ' + Format(RunTrigger), Rec);
    end;

    [EventSubscriber(ObjectType::Table, Database::"LT XW Row", 'OnAfterDeleteEvent', '', false, false)]
    local procedure OnAfterDelete(var Rec: Record "LT XW Row"; RunTrigger: Boolean)
    begin
        Log.SiteRec('S.AD ' + Format(RunTrigger), Rec);
    end;

    [EventSubscriber(ObjectType::Table, Database::"LT XW Row", 'OnBeforeRenameEvent', '', false, false)]
    local procedure OnBeforeRename(var Rec: Record "LT XW Row"; var xRec: Record "LT XW Row"; RunTrigger: Boolean)
    var
        OutS: OutStream;
        InS: InStream;
    begin
        Log.Site('S.BR ' + Format(RunTrigger), Rec, xRec);
        if Log.GetWrite() = 'S.BR' then begin
            case Log.GetAction() of
                'C':
                    xRec.FldC := 'TW';
                'Txt':
                    xRec.TxtF := 'TXT';
                'Dec':
                    xRec.DecF := 12.5;
                'Int':
                    xRec.FldB := 77;
                'Date':
                    xRec.DateF := 20200605D;
                'Time':
                    xRec.TimeF := 123456T;
                'Dtm':
                    xRec.DtmF := CreateDateTime(20200605D, 123456T);
                'Bool':
                    xRec.BoolF := true;
                'Opt':
                    xRec.OptF := xRec.OptF::Two;
                'Enum':
                    xRec.EnumF := xRec.EnumF::Green;
                'Guid':
                    Evaluate(xRec.GuidF, '{11111111-2222-3333-4444-555555555555}');
                'Big':
                    xRec.BigF := 123456789012L;
                'Blob':
                    begin xRec.BlobF.CreateOutStream(OutS); OutS.WriteText('BLOBX'); end;
                'Media':
                    begin Helper.Stream(InS); xRec.MediaF.ImportStream(InS, 'xr'); end;
                'Two':
                    begin xRec.FldA := 'TA'; xRec.FldC := 'TC'; end;
                'Mixed':
                    begin xRec.FldC := 'TC'; xRec.DecF := 12.5; xRec.BoolF := true; end;
                'Key':
                    xRec.K := 'ZZ';
                'KeyC':
                    begin xRec.K := 'ZZ'; xRec.FldC := 'TC'; end;
                'Assign':
                    begin Rec.FldB := 99; xRec := Rec; end;
                'Init':
                    xRec.Init();
                'Transfer':
                    begin Rec.FldB := 99; xRec.TransferFields(Rec); end;
                'Copy':
                    begin Rec.FldB := 99; xRec.Copy(Rec); end;
                'Clear':
                    Clear(xRec);
                'Filter':
                    begin xRec.SetRange(FldA, 'FA'); xRec.FldC := 'TW'; end;
                'CurKey':
                    begin xRec.SetCurrentKey(FldA); xRec.FldC := 'TW'; end;
                'Reset':
                    begin xRec.Reset(); xRec.FldC := 'TW'; end;
                'Validate':
                    xRec.Validate(FldA, 'VA');
                'Var':
                    Helper.VarC(xRec);
                'VarDec':
                    Helper.VarDec(xRec);
                'VarTwo':
                    Helper.VarTwo(xRec);
                'VarAssign':
                    begin Rec.FldB := 99; Helper.VarAssign(xRec, Rec); end;
                'VarInit':
                    Helper.VarInit(xRec);
                'VarClear':
                    Helper.VarClear(xRec);
                'VarKey':
                    Helper.VarKey(xRec);
                'Proc':
                    Rec.WProcC();
                'ProcDec':
                    Rec.WProcDec();
                'ProcTwo':
                    Rec.WProcTwo();
                'ProcAssign':
                    Rec.WProcAssign();
                'ProcInit':
                    Rec.WProcInit();
                'ProcKey':
                    Rec.WProcKey();
                'ProcVar':
                    Rec.WProcVar();
                'ProcFilter':
                    Rec.WProcFilter();
            end;
            Log.Site('S.BR+', Rec, xRec);
        end;
    end;

    [EventSubscriber(ObjectType::Table, Database::"LT XW Row", 'OnAfterRenameEvent', '', false, false)]
    local procedure OnAfterRename(var Rec: Record "LT XW Row"; var xRec: Record "LT XW Row"; RunTrigger: Boolean)
    var
        OutS: OutStream;
        InS: InStream;
    begin
        Log.Site('S.AR ' + Format(RunTrigger), Rec, xRec);
        if Log.GetWrite() = 'S.AR' then begin
            case Log.GetAction() of
                'C':
                    xRec.FldC := 'TW';
                'Txt':
                    xRec.TxtF := 'TXT';
                'Dec':
                    xRec.DecF := 12.5;
                'Int':
                    xRec.FldB := 77;
                'Date':
                    xRec.DateF := 20200605D;
                'Time':
                    xRec.TimeF := 123456T;
                'Dtm':
                    xRec.DtmF := CreateDateTime(20200605D, 123456T);
                'Bool':
                    xRec.BoolF := true;
                'Opt':
                    xRec.OptF := xRec.OptF::Two;
                'Enum':
                    xRec.EnumF := xRec.EnumF::Green;
                'Guid':
                    Evaluate(xRec.GuidF, '{11111111-2222-3333-4444-555555555555}');
                'Big':
                    xRec.BigF := 123456789012L;
                'Blob':
                    begin xRec.BlobF.CreateOutStream(OutS); OutS.WriteText('BLOBX'); end;
                'Media':
                    begin Helper.Stream(InS); xRec.MediaF.ImportStream(InS, 'xr'); end;
                'Two':
                    begin xRec.FldA := 'TA'; xRec.FldC := 'TC'; end;
                'Mixed':
                    begin xRec.FldC := 'TC'; xRec.DecF := 12.5; xRec.BoolF := true; end;
                'Key':
                    xRec.K := 'ZZ';
                'KeyC':
                    begin xRec.K := 'ZZ'; xRec.FldC := 'TC'; end;
                'Assign':
                    begin Rec.FldB := 99; xRec := Rec; end;
                'Init':
                    xRec.Init();
                'Transfer':
                    begin Rec.FldB := 99; xRec.TransferFields(Rec); end;
                'Copy':
                    begin Rec.FldB := 99; xRec.Copy(Rec); end;
                'Clear':
                    Clear(xRec);
                'Filter':
                    begin xRec.SetRange(FldA, 'FA'); xRec.FldC := 'TW'; end;
                'CurKey':
                    begin xRec.SetCurrentKey(FldA); xRec.FldC := 'TW'; end;
                'Reset':
                    begin xRec.Reset(); xRec.FldC := 'TW'; end;
                'Validate':
                    xRec.Validate(FldA, 'VA');
                'Var':
                    Helper.VarC(xRec);
                'VarDec':
                    Helper.VarDec(xRec);
                'VarTwo':
                    Helper.VarTwo(xRec);
                'VarAssign':
                    begin Rec.FldB := 99; Helper.VarAssign(xRec, Rec); end;
                'VarInit':
                    Helper.VarInit(xRec);
                'VarClear':
                    Helper.VarClear(xRec);
                'VarKey':
                    Helper.VarKey(xRec);
                'Proc':
                    Rec.WProcC();
                'ProcDec':
                    Rec.WProcDec();
                'ProcTwo':
                    Rec.WProcTwo();
                'ProcAssign':
                    Rec.WProcAssign();
                'ProcInit':
                    Rec.WProcInit();
                'ProcKey':
                    Rec.WProcKey();
                'ProcVar':
                    Rec.WProcVar();
                'ProcFilter':
                    Rec.WProcFilter();
            end;
            Log.Site('S.AR+', Rec, xRec);
        end;
    end;

}
