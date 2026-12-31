// The list's row is gone and it goes to View or Edit, with parts no cell has: each keeps main's answer.
table 50100 "Cut Head"
{
    fields
    {
        field(1; "No."; Code[10]) { }
    }
    keys { key(PK; "No.") { } }
}

table 50101 "Cut Line"
{
    fields
    {
        field(1; "Head No."; Code[10]) { }
        field(2; "Line No."; Integer) { }
    }
    keys { key(PK; "Head No.", "Line No.") { } }
}

codeunit 50100 "Cut Log"
{
    SingleInstance = true;

    var
        T: Text;

    procedure Add(S: Text)
    begin
        T += S + ' ';
    end;

    procedure Take() R: Text
    begin
        R := T.TrimEnd();
        T := '';
    end;
}

page 50101 "Cut ListPart"
{
    PageType = ListPart;
    SourceTable = "Cut Line";
    layout { area(Content) { repeater(R) { field("Head No."; Rec."Head No.") { ApplicationArea = All; } } } }

    var
        Log: Codeunit "Cut Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('lG' + Rec."Head No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('lC' + Rec."Head No.");
    end;
}

page 50102 "Cut CardPart"
{
    PageType = CardPart;
    SourceTable = "Cut Line";
    layout { area(Content) { field("Head No."; Rec."Head No.") { ApplicationArea = All; } } }

    var
        Log: Codeunit "Cut Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('cG' + Rec."Head No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('cC' + Rec."Head No.");
    end;
}

page 50103 "Cut TempPart"
{
    PageType = ListPart;
    SourceTable = "Cut Line";
    SourceTableTemporary = true;
    layout { area(Content) { repeater(R) { field("Head No."; Rec."Head No.") { ApplicationArea = All; } } } }

    var
        Log: Codeunit "Cut Log";

    trigger OnOpenPage()
    begin
        Rec."Head No." := 'B';
        Rec."Line No." := 1;
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('tG' + Rec."Head No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('tC' + Rec."Head No.");
    end;
}

page 50111 "Cut WithCardPart"
{
    PageType = List;
    SourceTable = "Cut Head";
    layout
    {
        area(Content)
        {
            repeater(R) { field("No."; Rec."No.") { ApplicationArea = All; } }
            part(A; "Cut ListPart") { ApplicationArea = All; SubPageLink = "Head No." = field("No."); }
            part(B; "Cut CardPart") { ApplicationArea = All; SubPageLink = "Head No." = field("No."); }
        }
    }
}

page 50112 "Cut WithTempPart"
{
    PageType = List;
    SourceTable = "Cut Head";
    layout
    {
        area(Content)
        {
            repeater(R) { field("No."; Rec."No.") { ApplicationArea = All; } }
            part(A; "Cut ListPart") { ApplicationArea = All; SubPageLink = "Head No." = field("No."); }
            part(B; "Cut TempPart") { ApplicationArea = All; SubPageLink = "Head No." = field("No."); }
        }
    }
}

page 50113 "Cut WithProvider"
{
    PageType = List;
    SourceTable = "Cut Head";
    layout
    {
        area(Content)
        {
            repeater(R) { field("No."; Rec."No.") { ApplicationArea = All; } }
            part(A; "Cut ListPart") { ApplicationArea = All; SubPageLink = "Head No." = field("No."); }
            part(B; "Cut ListPart") { ApplicationArea = All; Provider = A; SubPageLink = "Head No." = field("Head No."); }
        }
    }
}

page 50114 "Cut WithListPart"
{
    PageType = List;
    SourceTable = "Cut Head";
    layout
    {
        area(Content)
        {
            repeater(R) { field("No."; Rec."No.") { ApplicationArea = All; } }
            part(A; "Cut ListPart") { ApplicationArea = All; SubPageLink = "Head No." = field("No."); }
        }
    }
}

codeunit 50101 "Cut Part Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "Cut Log";

    // Heads A, B, C with one line each; `NoLinesAtA` leaves the row the list moves to without part rows.
    local procedure Rows(NoLinesAtA: Boolean)
    var
        Head: Record "Cut Head";
        Line: Record "Cut Line";
        No: Code[10];
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        foreach No in ListOfNames() do begin
            Head."No." := No;
            Head.Insert();
            Line."Head No." := No;
            Line."Line No." := 1;
            if not (NoLinesAtA and (No = 'A')) then
                Line.Insert();
        end;
        Commit();
    end;

    local procedure ListOfNames() Names: List of [Code[10]]
    begin
        Names.Add('A');
        Names.Add('B');
        Names.Add('C');
    end;

    local procedure Gone()
    var
        Head: Record "Cut Head";
    begin
        Head.Get('B');
        Head.Delete();
        Commit();
        Log.Take();
    end;

    [Test]
    procedure CardPartView()
    var
        P: TestPage "Cut WithCardPart";
    begin
        Rows(false);
        P.OpenEdit();
        P.GoToKey('B');
        Gone();
        P.View().Invoke();
        Error('log=[%1] row=%2', Log.Take(), P."No.".Value());
    end;

    [Test]
    procedure TempPartView()
    var
        P: TestPage "Cut WithTempPart";
    begin
        Rows(false);
        P.OpenEdit();
        P.GoToKey('B');
        Gone();
        P.View().Invoke();
        Error('log=[%1] row=%2', Log.Take(), P."No.".Value());
    end;

    [Test]
    procedure ProviderView()
    var
        P: TestPage "Cut WithProvider";
    begin
        Rows(false);
        P.OpenEdit();
        P.GoToKey('B');
        Gone();
        P.View().Invoke();
        Error('log=[%1] row=%2', Log.Take(), P."No.".Value());
    end;

    [Test]
    procedure TargetWithoutLinesEdit()
    var
        P: TestPage "Cut WithListPart";
    begin
        Rows(true);
        P.OpenEdit();
        P.GoToKey('B');
        P.View().Invoke();
        Gone();
        P.Edit().Invoke();
        Error('log=[%1] row=%2', Log.Take(), P."No.".Value());
    end;
}
