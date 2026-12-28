// Round 1 shapes: const and filter entries beside, or instead of, the Provider fields; the other two pairs of
// Allowed properties; First() after the host went to another line and back.
page 78660 "NPR Link Part"
{
    PageType = ListPart;
    SourceTable = "NPR Detail";
    Editable = false;
    layout { area(Content) { repeater(Rows) { field(Seq; Rec.Seq) { ApplicationArea = All; } } } }

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NPR Log";
        Group: Integer;
    begin
        Group := Rec.FilterGroup(4);
        Log.Step('curr:' + Rec.GetFilters() + ' n=' + Format(Rec.Count()));
        Rec.FilterGroup(Group);
    end;
}

page 78661 "NPR Insert Modify"
{
    PageType = ListPart;
    SourceTable = "NPR Detail";
    InsertAllowed = false;
    ModifyAllowed = false;
    layout { area(Content) { repeater(Rows) { field(Seq; Rec.Seq) { ApplicationArea = All; } } } }

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NPR Log";
    begin
        Log.Step('curr:' + Rec.GetFilter("Line No."));
    end;
}

page 78662 "NPR Modify Delete"
{
    PageType = ListPart;
    SourceTable = "NPR Detail";
    ModifyAllowed = false;
    DeleteAllowed = false;
    layout { area(Content) { repeater(Rows) { field(Seq; Rec.Seq) { ApplicationArea = All; } } } }

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NPR Log";
    begin
        Log.Step('curr:' + Rec.GetFilter("Line No."));
    end;
}

page 78663 "NPR Card Const"
{
    PageType = Card;
    SourceTable = "NPR Header";
    layout
    {
        area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } }
        area(FactBoxes)
        {
            part(Lines; "NPR Lines") { ApplicationArea = All; SubPageLink = "Header No." = field("No."); }
            part(Det; "NPR Link Part") { ApplicationArea = All; Provider = Lines; SubPageLink = "Header No." = field("Header No."), "Line No." = field("Line No."), Seq = const(1); }
        }
    }
}

page 78664 "NPR Card Filter"
{
    PageType = Card;
    SourceTable = "NPR Header";
    layout
    {
        area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } }
        area(FactBoxes)
        {
            part(Lines; "NPR Lines") { ApplicationArea = All; SubPageLink = "Header No." = field("No."); }
            part(Det; "NPR Link Part") { ApplicationArea = All; Provider = Lines; SubPageLink = "Header No." = field("Header No."), "Line No." = field("Line No."), Seq = filter(1 | 2); }
        }
    }
}

page 78665 "NPR Card Only Const"
{
    PageType = Card;
    SourceTable = "NPR Header";
    layout
    {
        area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } }
        area(FactBoxes)
        {
            part(Lines; "NPR Lines") { ApplicationArea = All; SubPageLink = "Header No." = field("No."); }
            part(Det; "NPR Link Part") { ApplicationArea = All; Provider = Lines; SubPageLink = Seq = const(1); }
        }
    }
}

page 78666 "NPR Card Insert Modify"
{
    PageType = Card;
    SourceTable = "NPR Header";
    layout
    {
        area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } }
        area(FactBoxes)
        {
            part(Lines; "NPR Lines") { ApplicationArea = All; SubPageLink = "Header No." = field("No."); }
            part(Det; "NPR Insert Modify") { ApplicationArea = All; Provider = Lines; SubPageLink = "Header No." = field("Header No."), "Line No." = field("Line No."); }
        }
    }
}

page 78667 "NPR Card Modify Delete"
{
    PageType = Card;
    SourceTable = "NPR Header";
    layout
    {
        area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } }
        area(FactBoxes)
        {
            part(Lines; "NPR Lines") { ApplicationArea = All; SubPageLink = "Header No." = field("No."); }
            part(Det; "NPR Modify Delete") { ApplicationArea = All; Provider = Lines; SubPageLink = "Header No." = field("Header No."), "Line No." = field("Line No."); }
        }
    }
}

page 78668 "NPR Two Rows"
{
    PageType = ListPart;
    SourceTable = "NPR Detail";
    Editable = false;
    layout { area(Content) { repeater(Rows) { field(Seq; Rec.Seq) { ApplicationArea = All; } } } }

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NPR Log";
    begin
        Log.Step('find');
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NPR Log";
    begin
        Log.Step('next');
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NPR Log";
    begin
        Log.Step('row:' + Format(Rec.Seq));
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NPR Log";
    begin
        Log.Step('curr:' + Format(Rec.Seq));
    end;
}

page 78669 "NPR Card Two Rows"
{
    PageType = Card;
    SourceTable = "NPR Header";
    layout
    {
        area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } }
        area(FactBoxes)
        {
            part(Lines; "NPR Lines") { ApplicationArea = All; SubPageLink = "Header No." = field("No."); }
            part(Det; "NPR Two Rows") { ApplicationArea = All; Provider = Lines; SubPageLink = "Header No." = field("Header No."), "Line No." = field("Line No."); }
        }
    }
}

codeunit 78660 "NPR Link Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NPR Log";

    local procedure Seed()
    var
        Header: Record "NPR Header";
        Line: Record "NPR Line";
        Detail: Record "NPR Detail";
        No: Code[20];
        I: Integer;
    begin
        Header.DeleteAll();
        Line.DeleteAll();
        Detail.DeleteAll();
        for I := 1 to 3 do begin
            Header."No." := 'H' + Format(I);
            Header.Insert();
        end;
        foreach No in Lines() do begin
            Line."Header No." := No;
            Line."Line No." := 10000;
            Line.Insert();
            for I := 1 to 3 do begin
                Detail."Header No." := No;
                Detail."Line No." := 10000;
                Detail.Seq := I;
                Detail.Insert();
            end;
        end;
        Log.Reset();
    end;

    local procedure Lines() Result: List of [Code[20]]
    begin
        Result.Add('H1');
        Result.Add('H3');
    end;

    local procedure Header(No: Code[20]) Result: Record "NPR Header"
    begin
        Result.Get(No);
    end;

    [Test]
    procedure ConstEntry_EmptyProviderRow()
    var
        Host: TestPage "NPR Card Const";
    begin
        Seed();
        Host.OpenView();
        Host.GoToRecord(Header('H2'));
        Error(Log.Dump());
    end;

    [Test]
    procedure FilterEntry_EmptyProviderRow()
    var
        Host: TestPage "NPR Card Filter";
    begin
        Seed();
        Host.OpenView();
        Host.GoToRecord(Header('H2'));
        Error(Log.Dump());
    end;

    [Test]
    procedure OnlyConstEntry_EmptyProviderRow()
    var
        Host: TestPage "NPR Card Only Const";
    begin
        Seed();
        Host.OpenView();
        Host.GoToRecord(Header('H2'));
        Error(Log.Dump());
    end;

    [Test]
    procedure InsertModify_EmptyProviderRow()
    var
        Host: TestPage "NPR Card Insert Modify";
    begin
        Seed();
        Host.OpenView();
        Host.GoToRecord(Header('H2'));
        Error(Log.Dump());
    end;

    [Test]
    procedure ModifyDelete_EmptyProviderRow()
    var
        Host: TestPage "NPR Card Modify Delete";
    begin
        Seed();
        Host.OpenView();
        Host.GoToRecord(Header('H2'));
        Error(Log.Dump());
    end;

    [Test]
    procedure TwoRows_FirstAfterThereAndBack()
    var
        Host: TestPage "NPR Card Two Rows";
    begin
        Seed();
        Host.OpenView();
        Host.GoToRecord(Header('H2'));
        Host.GoToRecord(Header('H3'));
        Host.GoToRecord(Header('H1'));
        Log.Step('FIRST:' + Format(Host.Det.First()));
        Log.Step('seq=' + Host.Det.Seq.Value());
        Error(Log.Dump());
    end;
}
