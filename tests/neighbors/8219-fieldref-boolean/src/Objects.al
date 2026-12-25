enum 50100 "FRB Kind"
{
    value(0; First) { }
    value(1; Second) { }
}

table 50100 "FRB Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Big; BigInteger) { }
        field(3; Int; Integer) { }
        field(4; Dec; Decimal) { }
        field(5; Opt; Option) { OptionMembers = A,B,C; }
        field(6; G; Guid) { }
        field(7; D; Date) { }
        field(8; T; Time) { }
        field(9; DT; DateTime) { }
        field(10; Dur; Duration) { }
        field(11; Kind; Enum "FRB Kind") { }
        field(12; Captioned; Option) { OptionMembers = A,B; OptionCaption = 'Alpha,Beta'; }
        field(13; BlankFirst; Option) { OptionMembers = " ",B; }
        field(14; OneMember; Option) { OptionMembers = A; }
        field(20; TwoMembers; Option) { OptionMembers = A,B; }
        field(21; SixMembers; Option) { OptionMembers = A,B,C,D,E,F; }
        field(22; BlankSecond; Option) { OptionMembers = A," ",C; }
        field(23; BlankLast; Option) { OptionMembers = A,B," "; }
        field(24; YesNo; Option) { OptionMembers = "First Member",Yes,No; }
        field(25; Digits; Option) { OptionMembers = "1","0","2"; }
        field(15; Total; Integer) { FieldClass = FlowField; CalcFormula = count("FRB Row"); }
        field(16; Flag; Boolean) { }
        field(17; SecondKey; Integer) { }
        field(18; Limit; Integer) { FieldClass = FlowFilter; }
        field(19; Logged; Integer)
        {
            trigger OnValidate()
            begin
                Dec := Logged + 10;
            end;
        }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(Second; SecondKey) { }
    }
}

tableextension 50100 "FRB Row Ext" extends "FRB Row"
{
    fields
    {
        field(50190; ExtInt; Integer) { }
        field(50191; ExtGuid; Guid) { }
    }
}

tableextension 50101 "FRB Dep Row Ext" extends "FRB Dep Row"
{
    fields
    {
        field(50190; ExtInt; Integer) { }
    }
}

// Each test names its shape. `Want` fails on another reading than the one Business Central gives in the pinned cell the
// shape comes from; `Show` prints the reading of a shape nothing pins, so that a change against main is seen.
codeunit 50100 "FRB Lib"
{
    procedure Want(Got: Text; Expected: Text)
    begin
        if Got <> Expected then
            Error('got %1, expected %2', Got, Expected);
    end;

    procedure Show(Got: Text)
    begin
        Error('READING %1', Got);
    end;

    procedure LastError(): Text
    begin
        exit(GetLastErrorText() + ' | ' + GetLastErrorCode());
    end;

    procedure Rows()
    var
        R: Record "FRB Row";
        I: Integer;
    begin
        R.DeleteAll();
        for I := 0 to 2 do begin
            R.Init();
            R.Id := I;
            R.Int := I;
            R.Opt := I;
            R.SecondKey := I;
            R.Insert();
        end;
    end;
}
