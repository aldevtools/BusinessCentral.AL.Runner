page 50140 "R4 Mix"
{
    PageType = List;
    SourceTable = "R4 Head";
    layout
    {
        area(Content)
        {
            repeater(R) { field("No."; Rec."No.") { ApplicationArea = All; } }
            part(A; "R4 Line1") { ApplicationArea = All; SubPageLink = "Head No." = field("No."); }
            part(U; "R4 Own1") { ApplicationArea = All; SubPageLink = "No." = field("No."); }
        }
    }
    var
        Log: Codeunit "R4 Log";
    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;
    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;
}

page 50141 "R4 MixRev"
{
    PageType = List;
    SourceTable = "R4 Head";
    layout
    {
        area(Content)
        {
            repeater(R) { field("No."; Rec."No.") { ApplicationArea = All; } }
            part(U; "R4 Own1") { ApplicationArea = All; SubPageLink = "No." = field("No."); }
            part(A; "R4 Line1") { ApplicationArea = All; SubPageLink = "Head No." = field("No."); }
        }
    }
    var
        Log: Codeunit "R4 Log";
    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;
    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;
}

page 50142 "R4 LinesFree"
{
    PageType = List;
    SourceTable = "R4 Head";
    layout
    {
        area(Content)
        {
            repeater(R) { field("No."; Rec."No.") { ApplicationArea = All; } }
            part(A; "R4 Line1") { ApplicationArea = All; }
        }
    }
    var
        Log: Codeunit "R4 Log";
    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;
    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;
}

codeunit 50104 "R4 No Old Lines Tests"
{
    Subtype = Test;

    var
        Env: Codeunit "R4 Env";
        Log: Codeunit "R4 Log";

    local procedure DeleteLines(No: Code[10])
    var
        Line: Record "R4 Line";
    begin
        Line.SetRange("Head No.", No);
        Line.DeleteAll();
    end;

    local procedure T1(No: Code[10]; ToEdit: Boolean)
    var
        P: TestPage "R4 P1";
    begin
        Env.Rows();
        P.OpenEdit();
        P.GoToKey(No);
        if ToEdit then
            P.View().Invoke();
        Env.Gone(0, No);
        DeleteLines(No);
        Log.Take();
        if ToEdit then
            P.Edit().Invoke()
        else
            P.View().Invoke();
        Error('log=[%1] row=%2', Log.Take(), P."No.".Value());
    end;

    local procedure T2(No: Code[10]; ToEdit: Boolean)
    var
        P: TestPage "R4 P2";
    begin
        Env.Rows();
        P.OpenEdit();
        P.GoToKey(No);
        if ToEdit then
            P.View().Invoke();
        Env.Gone(0, No);
        DeleteLines(No);
        Log.Take();
        if ToEdit then
            P.Edit().Invoke()
        else
            P.View().Invoke();
        Error('log=[%1] row=%2', Log.Take(), P."No.".Value());
    end;

    local procedure T4(No: Code[10]; ToEdit: Boolean)
    var
        P: TestPage "R4 P4";
    begin
        Env.Rows();
        P.OpenEdit();
        P.GoToKey(No);
        if ToEdit then
            P.View().Invoke();
        Env.Gone(0, No);
        DeleteLines(No);
        Log.Take();
        if ToEdit then
            P.Edit().Invoke()
        else
            P.View().Invoke();
        Error('log=[%1] row=%2', Log.Take(), P."No.".Value());
    end;

    local procedure Mix(ToEdit: Boolean; Lines: Boolean)
    var
        P: TestPage "R4 Mix";
    begin
        Env.Rows();
        P.OpenEdit();
        P.GoToKey('B');
        if ToEdit then
            P.View().Invoke();
        Env.Gone(0, 'B');
        if Lines then
            DeleteLines('B');
        Log.Take();
        if ToEdit then
            P.Edit().Invoke()
        else
            P.View().Invoke();
        Error('log=[%1] row=%2', Log.Take(), P."No.".Value());
    end;

    local procedure MixRev(ToEdit: Boolean)
    var
        P: TestPage "R4 MixRev";
    begin
        Env.Rows();
        P.OpenEdit();
        P.GoToKey('B');
        if ToEdit then
            P.View().Invoke();
        Env.Gone(0, 'B');
        Log.Take();
        if ToEdit then
            P.Edit().Invoke()
        else
            P.View().Invoke();
        Error('log=[%1] row=%2', Log.Take(), P."No.".Value());
    end;

    local procedure Free(No: Code[10]; Lines: Boolean)
    var
        P: TestPage "R4 LinesFree";
        Before: Text;
        L: Text;
    begin
        Env.Rows();
        P.OpenEdit();
        P.GoToKey(No);
        Before := P.A."Head No.".Value();
        Env.Gone(0, No);
        if Lines then
            DeleteLines(No);
        Log.Take();
        P.View().Invoke();
        L := Log.Take();
        Error('log=[%1] row=%2 part=%3>%4', L, P."No.".Value(), Before, P.A."Head No.".Value());
    end;

    [Test]
    procedure NoLines1V() begin T1('B', false); end;
    [Test]
    procedure NoLines1E() begin T1('B', true); end;
    [Test]
    procedure NoLines2V() begin T2('B', false); end;
    [Test]
    procedure NoLines2E() begin T2('B', true); end;
    [Test]
    procedure NoLines4V() begin T4('B', false); end;
    [Test]
    procedure NoLines4E() begin T4('B', true); end;
    [Test]
    procedure NoLines2LastV() begin T2('D', false); end;
    [Test]
    procedure MixV() begin Mix(false, false); end;
    [Test]
    procedure MixE() begin Mix(true, false); end;
    [Test]
    procedure MixNoLinesV() begin Mix(false, true); end;
    [Test]
    procedure MixRevV() begin MixRev(false); end;
    [Test]
    procedure MixRevE() begin MixRev(true); end;
    [Test]
    procedure LinesFreeOtherRowV() begin Free('B', false); end;
    [Test]
    procedure LinesFreeOnRowV() begin Free('A', false); end;
    [Test]
    procedure LinesFreeOnRowNoLinesV() begin Free('A', true); end;
}
