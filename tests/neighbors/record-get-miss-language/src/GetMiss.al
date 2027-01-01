// The text of a failed Record.Get under another GlobalLanguage. Served_* expect what BC 28.5 writes (corpus PR 2924,
// StartedSessionHostValuesTests.al). Main_* are shapes nobody measured: they keep the English text.
table 50100 "NB GM Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; PK; Code[20]) { }
        field(2; Txt; Text[500]) { }
    }
    keys { key(PK; PK) { Clustered = true; } }
}

table 50101 "NB GM Captioned"
{
    Caption = 'Other words';
    DataClassification = SystemMetadata;
    fields { field(1; PK; Code[20]) { } }
    keys { key(PK; PK) { Clustered = true; } }
}

table 50102 "NB GM Field Captioned"
{
    DataClassification = SystemMetadata;
    fields { field(1; PK; Code[20]) { Caption = 'Key words'; } }
    keys { key(PK; PK) { Clustered = true; } }
}

table 50103 "NB GM Two"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; A; Code[20]) { }
        field(2; B; Code[20]) { }
    }
    keys { key(PK; A, B) { Clustered = true; } }
}

table 50104 "NB GM Number"
{
    DataClassification = SystemMetadata;
    fields { field(1; No; Integer) { } }
    keys { key(PK; No) { Clustered = true; } }
}

codeunit 50105 "NB GM Started"
{
    trigger OnRun()
    var
        Row: Record "NB GM Row";
        Lib: Codeunit "NB GM Lib";
        Txt: Text;
    begin
        Txt := Lib.Miss();
        Row.PK := 'LOG';
        Row.Txt := CopyStr(Txt, 1, MaxStrLen(Row.Txt));
        Row.Insert();
    end;
}

codeunit 50106 "NB GM Lib"
{
    procedure Miss(): Text
    begin
        if TryMiss() then;
        exit(GetLastErrorText());
    end;

    [TryFunction]
    local procedure TryMiss()
    var
        Row: Record "NB GM Row";
    begin
        Row.Get('NOPE');
    end;

    procedure SetLanguage(Language: Integer)
    begin
        GlobalLanguage(Language);
    end;

    procedure Expect(Expected: Text)
    begin
        ExpectText(GetLastErrorText(), Expected);
    end;

    procedure ExpectText(Actual: Text; Expected: Text)
    begin
        GlobalLanguage(1033);
        if Actual <> Expected then
            Error('expected [%1] but was [%2]', Expected, Actual);
    end;
}

codeunit 50110 "NB GM Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        Lib: Codeunit "NB GM Lib";

    [Test]
    procedure Served_German()
    begin
        GlobalLanguage(1031);
        Lib.ExpectText(Lib.Miss(), '''NB GM Row'' ist nicht vorhanden. Identifizierende Felder und Werte: PK=''NOPE''');
    end;

    [Test]
    procedure Served_Danish()
    begin
        GlobalLanguage(1030);
        Lib.ExpectText(Lib.Miss(), 'NB GM Row findes ikke. Id-felter og -værdier: PK=''NOPE''');
    end;

    [Test]
    procedure Main_French()
    begin
        GlobalLanguage(1036);
        Lib.ExpectText(Lib.Miss(), 'The NB GM Row does not exist. Identification fields and values: PK=''NOPE''');
    end;

    [Test]
    procedure Main_SetInAReturnedCall()
    begin
        Lib.SetLanguage(1031);
        Lib.ExpectText(Lib.Miss(), 'The NB GM Row does not exist. Identification fields and values: PK=''NOPE''');
    end;

    [Test]
    procedure Main_Temporary()
    var
        Row: Record "NB GM Row" temporary;
    begin
        GlobalLanguage(1031);
        asserterror Row.Get('NOPE');
        Lib.Expect('The NB GM Row does not exist. Identification fields and values: PK=''NOPE''');
    end;

    [Test]
    procedure Main_TableCaption()
    var
        Row: Record "NB GM Captioned";
    begin
        GlobalLanguage(1031);
        asserterror Row.Get('NOPE');
        Lib.Expect('The Other words does not exist. Identification fields and values: PK=''NOPE''');
    end;

    [Test]
    procedure Main_FieldCaption()
    var
        Row: Record "NB GM Field Captioned";
    begin
        GlobalLanguage(1031);
        asserterror Row.Get('NOPE');
        Lib.Expect('The NB GM Field Captioned does not exist. Identification fields and values: Key words=''NOPE''');
    end;

    [Test]
    procedure Main_TwoKeyFields()
    var
        Row: Record "NB GM Two";
    begin
        GlobalLanguage(1031);
        asserterror Row.Get('X', 'Y');
        Lib.Expect('The NB GM Two does not exist. Identification fields and values: A=''X'',B=''Y''');
    end;

    [Test]
    procedure Main_IntegerKey()
    var
        Row: Record "NB GM Number";
    begin
        GlobalLanguage(1031);
        asserterror Row.Get(7);
        Lib.Expect('The NB GM Number does not exist. Identification fields and values: No=''7''');
    end;

    [Test]
    procedure Main_ByRecordId()
    var
        Row: Record "NB GM Row";
    begin
        GlobalLanguage(1031);
        Row.PK := 'NOPE';
        asserterror Row.Get(Row.RecordId());
        Lib.Expect('The NB GM Row does not exist. Identification fields and values: PK=''NOPE''');
    end;

    [Test]
    procedure Main_ModifyWithoutRow()
    var
        Row: Record "NB GM Row";
    begin
        GlobalLanguage(1031);
        Row.PK := 'NOPE';
        asserterror Row.Modify();
        Lib.Expect('The NB GM Row does not exist. Identification fields and values: PK=''NOPE''');
    end;
}

codeunit 50112 "NB GM Codeunit Isolation Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Codeunit;

    [Test]
    procedure Main_OtherIsolation()
    var
        Lib: Codeunit "NB GM Lib";
    begin
        GlobalLanguage(1031);
        Lib.ExpectText(Lib.Miss(), 'The NB GM Row does not exist. Identification fields and values: PK=''NOPE''');
    end;
}

codeunit 50111 "NB GM Started Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Served_StartedSession()
    var
        Row: Record "NB GM Row";
        Lib: Codeunit "NB GM Lib";
        Id: Integer;
    begin
        Row.DeleteAll();
        Commit();
        GlobalLanguage(1031);
        StartSession(Id, Codeunit::"NB GM Started");
        Sleep(2000);
        SelectLatestVersion();
        Row.Get('LOG');
        Lib.ExpectText(Row.Txt, '''NB GM Row'' ist nicht vorhanden. Identifizierende Felder und Werte: PK=''NOPE''');
    end;
}
