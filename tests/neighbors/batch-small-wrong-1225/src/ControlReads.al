// The page: a card without triggers whose own control properties call procedures, so every row read is visible to AL code.
// No BC cell measured these pages (al-runner issue 11846). The runner's answer is not proven here: the expected value is the
// answer the main branch gives, and it stays until BC is measured.
page 78998 "NBZ CapCard"
{
    PageType = Card;
    SourceTable = "NBZ Row";
    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            field(Descr; Rec.Descr)
            {
                ApplicationArea = All;
                CaptionClass = Cap();
            }
            field(Amt; Amt)
            {
                ApplicationArea = All;
                AutoFormatType = 10;
                AutoFormatExpression = Fmt();
            }
        }
    }

    var
        Amt: Decimal;

    local procedure Cap(): Text
    var
        Log: Codeunit "NBZ Log";
    begin
        Log.Add('A:' + Rec."Code");
        exit('3,Descr');
    end;

    local procedure Fmt(): Text
    var
        Log: Codeunit "NBZ Log";
    begin
        Log.Add('F:' + Rec."Code");
        exit('<Standard Format,0>');
    end;
}

page 78999 "NBZ AfeCard"
{
    PageType = Card;
    SourceTable = "NBZ Row";
    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            field(Descr; Rec.Descr) { ApplicationArea = All; }
            field(Amt; Amt)
            {
                ApplicationArea = All;
                AutoFormatType = 10;
                AutoFormatExpression = Fmt();
            }
        }
    }

    var
        Amt: Decimal;

    local procedure Fmt(): Text
    var
        Log: Codeunit "NBZ Log";
    begin
        Log.Add('F:' + Rec."Code");
        exit('<Standard Format,0>');
    end;
}

page 78966 "NBZ CapPart"
{
    PageType = ListPart;
    SourceTable = "NBZ Row";
    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(Descr; Rec.Descr)
                {
                    ApplicationArea = All;
                    CaptionClass = Cap();
                }
            }
        }
    }

    local procedure Cap(): Text
    var
        Log: Codeunit "NBZ Log";
    begin
        Log.Add('P:' + Rec."Code");
        exit('3,Descr');
    end;
}

page 78967 "NBZ CapPartCard"
{
    PageType = Card;
    SourceTable = "NBZ Row";
    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            field(Descr; Rec.Descr) { ApplicationArea = All; }
            part(Sub; "NBZ CapPart")
            {
                ApplicationArea = All;
                SubPageLink = "Code" = field("Code");
            }
        }
    }
}

codeunit 78974 "NBZ Control Reads"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CapCard_GoToKey_Kept()
    var
        Data: Codeunit "NBZ Row Gone Data";
        Log: Codeunit "NBZ Log";
        P: TestPage "NBZ CapCard";
        Found: Boolean;
    begin
        Data.Rows('A,B,C,D');
        P.OpenView();
        P.GoToKey('B');
        Log.Reset();
        Found := P.GoToKey('zz');
        Check(StrSubstNo('%1|%2|%3', Found, P."Code".Value(), Log.Get()), 'No|B|');
    end;

    [Test]
    procedure CapCard_FindNextField_Deleted()
    var
        Row: Record "NBZ Row";
        Data: Codeunit "NBZ Row Gone Data";
        Log: Codeunit "NBZ Log";
        P: TestPage "NBZ CapCard";
        Found: Boolean;
    begin
        Data.Rows('A,B,C,D');
        P.OpenView();
        P.GoToKey('B');
        Data.Remove(Row, 'B', '');
        Log.Reset();
        Found := P.FindNextField(P.Descr, 'z');
        Check(StrSubstNo('%1|%2|%3', Found, P."Code".Value(), Log.Get()), 'No|D|A:C;F:C;A:D;F:D;A:A;F:A;A:C;F:C;A:D;F:D;A:A;F:A;A:C;F:C;A:D;F:D;');
    end;

    [Test]
    procedure AfeCard_GoToKey_Kept()
    var
        Data: Codeunit "NBZ Row Gone Data";
        Log: Codeunit "NBZ Log";
        P: TestPage "NBZ AfeCard";
        Found: Boolean;
    begin
        Data.Rows('A,B,C,D');
        P.OpenView();
        P.GoToKey('B');
        Log.Reset();
        Found := P.GoToKey('zz');
        Check(StrSubstNo('%1|%2|%3', Found, P."Code".Value(), Log.Get()), 'No|B|');
    end;

    [Test]
    procedure AfeCard_FindNextField_Deleted()
    var
        Row: Record "NBZ Row";
        Data: Codeunit "NBZ Row Gone Data";
        Log: Codeunit "NBZ Log";
        P: TestPage "NBZ AfeCard";
        Found: Boolean;
    begin
        Data.Rows('A,B,C,D');
        P.OpenView();
        P.GoToKey('B');
        Data.Remove(Row, 'B', '');
        Log.Reset();
        Found := P.FindNextField(P.Descr, 'z');
        Check(StrSubstNo('%1|%2|%3', Found, P."Code".Value(), Log.Get()), 'No|D|F:C;F:D;F:A;F:C;F:D;F:A;F:C;F:D;');
    end;

    [Test]
    procedure CapPart_GoToKey_Kept()
    var
        Row: Record "NBZ Row";
        Data: Codeunit "NBZ Row Gone Data";
        Log: Codeunit "NBZ Log";
        P: TestPage "NBZ CapPartCard";
        Found: Boolean;
    begin
        Data.Rows('A,B,C,D');
        P.OpenView();
        P.GoToKey('B');
        Log.Reset();
        Found := P.GoToKey('zz');
        Check(StrSubstNo('%1|%2|%3', Found, P."Code".Value(), Log.Get()), 'No|B|');
    end;

    [Test]
    procedure CapPart_FindNextField_Deleted()
    var
        Row: Record "NBZ Row";
        Data: Codeunit "NBZ Row Gone Data";
        Log: Codeunit "NBZ Log";
        P: TestPage "NBZ CapPartCard";
        Found: Boolean;
    begin
        Data.Rows('A,B,C,D');
        P.OpenView();
        P.GoToKey('B');
        Data.Remove(Row, 'B', '');
        Log.Reset();
        Found := P.FindNextField(P.Descr, 'z');
        Check(StrSubstNo('%1|%2|%3', Found, P."Code".Value(), Log.Get()), 'No|D|');
    end;

    local procedure Check(Got: Text; Expected: Text)
    begin
        if Got <> Expected then
            Error('GOT|%1', Got);
    end;
}
