// AddNamespace('xmlns', ...) in a started session of a shape no cell measured. Main declares the prefix there and the session
// goes on; that answer stays.

table 61208 "CXM Mode"
{
    fields
    {
        field(1; "Key"; Code[10]) { }
        field(2; "Mode"; Code[20]) { }
    }
    keys
    {
        key(PK; "Key") { Clustered = true; }
    }
}

table 61216 "CXM Shape Row"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
    }
    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

codeunit 61212 "CXM Shaped Session"
{
    TableNo = "CXM Shape Row";

    trigger OnRun()
    var
        Mode: Record "CXM Mode";
        Declare: Codeunit "CXM Declare";
        Inner: Integer;
        Number: BigInteger;
    begin
        Mode.Get('');
        Add('W');
        case Mode.Mode of
            'RESTART':
                NumberSequence.Restart('CXM-A', 5);
            'DELETE':
                NumberSequence.Delete('CXM-A');
            'RANGE':
                Number := NumberSequence.Range('CXM-A', 3);
            'CURRENT':
                Number := NumberSequence.Current('CXM-A');
            'EXISTS':
                if NumberSequence.Exists('CXM-A') then;
            'CHAIN':
                begin
                    Commit();
                    StartSession(Inner, Codeunit::"CXM Session Declares");
                end;
        end;
        Declare.Declare();
        Add('X');
    end;

    procedure Add(RowCode: Code[20])
    var
        Row: Record "CXM Shape Row";
    begin
        Row.Code := RowCode;
        Row.Insert();
    end;
}

codeunit 61213 "CXM Session Declares"
{
    trigger OnRun()
    var
        Declare: Codeunit "CXM Declare";
        Shaped: Codeunit "CXM Shaped Session";
    begin
        Declare.Declare();
        Shaped.Add('INNER');
    end;
}

codeunit 61214 "CXM Session Shape Tests"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    local procedure Prepare(ModeCode: Code[20])
    var
        Row: Record "CXM Shape Row";
        Mode: Record "CXM Mode";
    begin
        Row.DeleteAll();
        Mode.DeleteAll();
        Mode.Mode := ModeCode;
        Mode.Insert();
        if NumberSequence.Exists('CXM-A') then
            NumberSequence.Delete('CXM-A');
        NumberSequence.Insert('CXM-A', 1, 1);
        Commit();
    end;

    local procedure ExpectRows(Expected: Text)
    var
        Row: Record "CXM Shape Row";
        Found: Text;
    begin
        if Row.FindSet() then
            repeat
                Found += Row.Code + ';';
            until Row.Next() = 0;
        if Found <> Expected then
            Error('rows <%1>, expected <%2>', Found, Expected);
    end;

    local procedure Run(ModeCode: Code[20]; Expected: Text)
    var
        Id: Integer;
    begin
        Prepare(ModeCode);
        if not StartSession(Id, Codeunit::"CXM Shaped Session") then
            Error('StartSession answered false');
        ExpectRows(Expected);
    end;

    [Test]
    procedure RestartGoesOn()
    begin
        Run('RESTART', 'W;X;');
    end;

    [Test]
    procedure DeleteGoesOn()
    begin
        Run('DELETE', 'W;X;');
    end;

    [Test]
    procedure RangeGoesOn()
    begin
        Run('RANGE', 'W;X;');
    end;

    [Test]
    procedure CurrentGoesOn()
    begin
        Run('CURRENT', 'W;X;');
    end;

    [Test]
    procedure ExistsGoesOn()
    begin
        Run('EXISTS', 'W;X;');
    end;

    [Test]
    procedure ChainGoesOn()
    begin
        Run('CHAIN', 'INNER;W;X;');
    end;

    [Test]
    procedure TimeoutGoesOn()
    var
        Empty: Record "CXM Shape Row";
        Id: Integer;
    begin
        Prepare('');
        if not StartSession(Id, Codeunit::"CXM Shaped Session", CompanyName(), Empty, 60000) then
            Error('StartSession answered false');
        ExpectRows('W;X;');
    end;

    [Test]
    procedure FilteredRecordGoesOn()
    var
        Row: Record "CXM Shape Row";
        Id: Integer;
    begin
        Prepare('');
        Row.SetRange(Code, 'W');
        if not StartSession(Id, Codeunit::"CXM Shaped Session", CompanyName(), Row) then
            Error('StartSession answered false');
        ExpectRows('W;X;');
    end;

    [Test]
    procedure TemporaryRecordGoesOn()
    var
        TempRow: Record "CXM Shape Row" temporary;
        Id: Integer;
    begin
        Prepare('');
        TempRow.Code := 'T';
        TempRow.Insert();
        if not StartSession(Id, Codeunit::"CXM Shaped Session", CompanyName(), TempRow) then
            Error('StartSession answered false');
        ExpectRows('W;X;');
    end;
}
