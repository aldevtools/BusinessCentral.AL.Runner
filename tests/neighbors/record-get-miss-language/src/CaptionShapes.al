// Tables and key fields with a caption property that does not change the English words, and other readers of the error.
// Nobody measured these shapes: every test keeps the English text.
table 50110 "NB GM Own Name"
{
    Caption = 'NB GM Own Name';
    DataClassification = SystemMetadata;
    fields { field(1; PK; Code[20]) { } }
    keys { key(PK; PK) { Clustered = true; } }
}

table 50111 "NB GM Table ML"
{
    CaptionML = ENU = 'NB GM Table ML', DEU = 'Deutsche Tabelle';
    DataClassification = SystemMetadata;
    fields { field(1; PK; Code[20]) { } }
    keys { key(PK; PK) { Clustered = true; } }
}

table 50112 "NB GM Field Own Name"
{
    DataClassification = SystemMetadata;
    fields { field(1; PK; Code[20]) { Caption = 'PK'; } }
    keys { key(PK; PK) { Clustered = true; } }
}

table 50113 "NB GM Field ML"
{
    DataClassification = SystemMetadata;
    fields { field(1; PK; Code[20]) { CaptionML = ENU = 'PK', DEU = 'Schluessel'; } }
    keys { key(PK; PK) { Clustered = true; } }
}

table 50114 "NB GM Plain"
{
    DataClassification = SystemMetadata;
    fields { field(1; PK; Code[20]) { } }
    keys { key(PK; PK) { Clustered = true; } }
}

codeunit 50112 "NB GM Caption Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        Lib: Codeunit "NB GM Lib";

    [Test]
    procedure Main_TableCaptionIsItsName()
    var
        Row: Record "NB GM Own Name";
    begin
        GlobalLanguage(1031);
        asserterror Row.Get('NOPE');
        Lib.Expect('The NB GM Own Name does not exist. Identification fields and values: PK=''NOPE''');
    end;

    [Test]
    procedure Main_TableCaptionML()
    var
        Row: Record "NB GM Table ML";
    begin
        GlobalLanguage(1031);
        asserterror Row.Get('NOPE');
        Lib.Expect('The NB GM Table ML does not exist. Identification fields and values: PK=''NOPE''');
    end;

    [Test]
    procedure Main_FieldCaptionIsItsName()
    var
        Row: Record "NB GM Field Own Name";
    begin
        GlobalLanguage(1031);
        asserterror Row.Get('NOPE');
        Lib.Expect('The NB GM Field Own Name does not exist. Identification fields and values: PK=''NOPE''');
    end;

    [Test]
    procedure Main_FieldCaptionML()
    var
        Row: Record "NB GM Field ML";
    begin
        GlobalLanguage(1031);
        asserterror Row.Get('NOPE');
        Lib.Expect('The NB GM Field ML does not exist. Identification fields and values: PK=''NOPE''');
    end;

    [Test]
    procedure Main_TextWithoutCustomerData()
    var
        Row: Record "NB GM Plain";
        Txt: Text;
    begin
        GlobalLanguage(1031);
        asserterror Row.Get('NOPE');
        Txt := GetLastErrorText(true);
        GlobalLanguage(1033);
        if StrPos(Txt, 'The NB GM Plain does not exist.') <> 1 then
            Error('expected the English text, but got [%1]', Txt);
    end;
}
