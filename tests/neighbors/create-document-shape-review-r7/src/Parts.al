// A page opened with RunPageMode = Create while its part's table holds rows of the blank key. Test name: host page kind
// (C link with a const entry, E trigger only in a page extension, U trigger only in a subscriber, F field link, K Card host),
// the rows (N none for the new values, Y some, T some that the const leaves out, Z blank rows that the const leaves out),
// steps (S SetValue, A action, L Last, V read).
table 50310 "PE Doc"
{
    fields { field(1; "No."; Code[10]) { } field(2; "Sell-to No."; Code[10]) { } field(3; "Ship Code"; Code[10]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50311 "PE Line"
{
    fields { field(1; "Entry No."; Integer) { } field(2; "Sell-to No."; Code[10]) { } field(3; Kind; Code[10]) { } }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

codeunit 50310 "PE Log"
{
    SingleInstance = true;

    var
        Entries: TextBuilder;

    procedure Reset()
    begin
        Entries.Clear();
    end;

    procedure Add(Entry: Text)
    begin
        Entries.Append(Entry);
        Entries.Append(' | ');
    end;

    procedure Get(): Text
    begin
        exit(Entries.ToText());
    end;

    procedure Doc(Step: Text; var Rec: Record "PE Doc")
    begin
        Add(StrSubstNo('%1 [%2,%3,%4]', Step, Rec."No.", Rec."Sell-to No.", Rec."Ship Code"));
    end;

    procedure Line(Step: Text; var Rec: Record "PE Line")
    begin
        Add(StrSubstNo('%1 [%2,%3]', Step, Rec."Sell-to No.", Rec.Kind));
    end;

    procedure Rows()
    var
        D: Record "PE Doc";
        T: Text;
    begin
        if D.FindSet() then
            repeat
                T += StrSubstNo('[%1,%2,%3]', D."No.", D."Sell-to No.", D."Ship Code");
            until D.Next() = 0;
        Add('rows ' + T);
    end;
}

page 50310 "PE Part"
{
    PageType = ListPart;
    SourceTable = "PE Line";

    layout { area(Content) { repeater(R) { field(Kind; Rec.Kind) { ApplicationArea = All; } } } }

    trigger OnAfterGetCurrRecord() var Log: Codeunit "PE Log"; begin Log.Line('partcur', Rec); end;
}

page 50311 "PE Ext Part"
{
    PageType = ListPart;
    SourceTable = "PE Line";

    layout { area(Content) { repeater(R) { field(Kind; Rec.Kind) { ApplicationArea = All; } } } }
}

pageextension 50312 "PE Ext Part Ext" extends "PE Ext Part"
{
    trigger OnAfterGetCurrRecord() var Log: Codeunit "PE Log"; begin Log.Line('partcur', Rec); end;
}

page 50313 "PE Sub Part"
{
    PageType = ListPart;
    SourceTable = "PE Line";

    layout { area(Content) { repeater(R) { field(Kind; Rec.Kind) { ApplicationArea = All; } } } }
}

codeunit 50311 "PE Sub"
{
    [EventSubscriber(ObjectType::Page, Page::"PE Sub Part", 'OnAfterGetCurrRecordEvent', '', false, false)]
    local procedure PartCur(var Rec: Record "PE Line")
    var
        Log: Codeunit "PE Log";
    begin
        Log.Line('partcur', Rec);
    end;
}

page 50320 "PE Const"
{
    PageType = Document;
    SourceTable = "PE Doc";

    layout
    {
        area(Content)
        {
            field(Sell; Rec."Sell-to No.") { ApplicationArea = All; }
            field(Ship; Rec."Ship Code") { ApplicationArea = All; }
            part(Lines; "PE Part") { ApplicationArea = All; SubPageLink = "Sell-to No." = field("Sell-to No."), Kind = const('one'); }
        }
    }
    actions { area(Processing) { action(Act) { ApplicationArea = All; trigger OnAction() begin Log.Doc('act', Rec); end; } } }

    trigger OnNewRecord(BelowxRec: Boolean) begin Rec."Sell-to No." := 'P1'; Log.Doc('new', Rec); end;
    trigger OnAfterGetCurrRecord() begin Log.Doc('cur', Rec); end;
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin Log.Doc('ins', Rec); exit(true); end;
    trigger OnModifyRecord(): Boolean begin Log.Doc('mod', Rec); exit(true); end;

    var
        Log: Codeunit "PE Log";
}

page 50321 "PE ExtHost"
{
    PageType = Document;
    SourceTable = "PE Doc";

    layout
    {
        area(Content)
        {
            field(Sell; Rec."Sell-to No.") { ApplicationArea = All; }
            field(Ship; Rec."Ship Code") { ApplicationArea = All; }
            part(Lines; "PE Ext Part") { ApplicationArea = All; SubPageLink = "Sell-to No." = field("Sell-to No."); }
        }
    }
    actions { area(Processing) { action(Act) { ApplicationArea = All; trigger OnAction() begin Log.Doc('act', Rec); end; } } }

    trigger OnNewRecord(BelowxRec: Boolean) begin Rec."Sell-to No." := 'P1'; Log.Doc('new', Rec); end;
    trigger OnAfterGetCurrRecord() begin Log.Doc('cur', Rec); end;
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin Log.Doc('ins', Rec); exit(true); end;
    trigger OnModifyRecord(): Boolean begin Log.Doc('mod', Rec); exit(true); end;

    var
        Log: Codeunit "PE Log";
}

page 50322 "PE SubHost"
{
    PageType = Document;
    SourceTable = "PE Doc";

    layout
    {
        area(Content)
        {
            field(Sell; Rec."Sell-to No.") { ApplicationArea = All; }
            field(Ship; Rec."Ship Code") { ApplicationArea = All; }
            part(Lines; "PE Sub Part") { ApplicationArea = All; SubPageLink = "Sell-to No." = field("Sell-to No."); }
        }
    }
    actions { area(Processing) { action(Act) { ApplicationArea = All; trigger OnAction() begin Log.Doc('act', Rec); end; } } }

    trigger OnNewRecord(BelowxRec: Boolean) begin Rec."Sell-to No." := 'P1'; Log.Doc('new', Rec); end;
    trigger OnAfterGetCurrRecord() begin Log.Doc('cur', Rec); end;
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin Log.Doc('ins', Rec); exit(true); end;
    trigger OnModifyRecord(): Boolean begin Log.Doc('mod', Rec); exit(true); end;

    var
        Log: Codeunit "PE Log";
}

page 50323 "PE Card"
{
    PageType = Card;
    SourceTable = "PE Doc";

    layout
    {
        area(Content)
        {
            field(Sell; Rec."Sell-to No.") { ApplicationArea = All; }
            field(Ship; Rec."Ship Code") { ApplicationArea = All; }
        }
        area(FactBoxes) { part(Info; "PE Part") { ApplicationArea = All; SubPageLink = "Sell-to No." = field("Sell-to No."); } }
    }
    actions { area(Processing) { action(Act) { ApplicationArea = All; trigger OnAction() begin Log.Doc('act', Rec); end; } } }

    trigger OnNewRecord(BelowxRec: Boolean) begin Rec."Sell-to No." := 'P1'; Log.Doc('new', Rec); end;
    trigger OnAfterGetCurrRecord() begin Log.Doc('cur', Rec); end;
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin Log.Doc('ins', Rec); exit(true); end;
    trigger OnModifyRecord(): Boolean begin Log.Doc('mod', Rec); exit(true); end;

    var
        Log: Codeunit "PE Log";
}

page 50324 "PE Launcher"
{
    PageType = Card;
    SourceTable = "PE Line";

    layout { area(Content) { field(Kind; Rec.Kind) { ApplicationArea = All; } } }
    actions
    {
        area(Processing)
        {
            action(NewConst) { ApplicationArea = All; RunObject = page "PE Const"; RunPageMode = Create; }
            action(NewExt) { ApplicationArea = All; RunObject = page "PE ExtHost"; RunPageMode = Create; }
            action(NewSub) { ApplicationArea = All; RunObject = page "PE SubHost"; RunPageMode = Create; }
            action(NewCard) { ApplicationArea = All; RunObject = page "PE Card"; RunPageMode = Create; }
        }
    }
}

codeunit 50312 "PE Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "PE Log";

    local procedure AddLine(No: Integer; Sell: Code[10]; Kind: Code[10])
    var
        L: Record "PE Line";
    begin
        L."Entry No." := No;
        L."Sell-to No." := Sell;
        L.Kind := Kind;
        L.Insert();
    end;

    // Rows: N none for the new values, Y some, T some the const leaves out, Z the blank rows are ones the const leaves out.
    local procedure Seed(Rows: Text)
    var
        L: Record "PE Line";
        D: Record "PE Doc";
    begin
        L.DeleteAll();
        D.DeleteAll();
        D."No." := 'D1';
        D."Sell-to No." := 'P3';
        D.Insert();
        D."No." := 'D3';
        D.Insert();
        if Rows = 'Z' then
            AddLine(1, '', 'two')
        else
            AddLine(1, '', 'one');
        if Rows = 'Y' then
            AddLine(2, 'P1', 'one');
        if Rows = 'T' then
            AddLine(2, 'P1', 'two');
        Commit();
        Log.Reset();
    end;

    local procedure Finish()
    begin
        Log.Rows();
        Error('actual <%1>', Log.Get());
    end;

    local procedure C(Rows: Text; Steps: Text)
    var
        Launch: TestPage "PE Launcher";
        P: TestPage "PE Const";
        I: Integer;
    begin
        Seed(Rows);
        Launch.OpenView();
        P.Trap();
        Launch.NewConst.Invoke();
        for I := 1 to StrLen(Steps) do begin
            Log.Add('> ' + CopyStr(Steps, I, 1));
            case CopyStr(Steps, I, 1) of
                'S': P.Ship.SetValue('S1');
                'A': P.Act.Invoke();
            end;
        end;
        Log.Add('> close');
        P.Close();
        Finish();
    end;

    local procedure E(Rows: Text; Steps: Text)
    var
        Launch: TestPage "PE Launcher";
        P: TestPage "PE ExtHost";
        I: Integer;
    begin
        Seed(Rows);
        Launch.OpenView();
        P.Trap();
        Launch.NewExt.Invoke();
        for I := 1 to StrLen(Steps) do begin
            Log.Add('> ' + CopyStr(Steps, I, 1));
            case CopyStr(Steps, I, 1) of
                'S': P.Ship.SetValue('S1');
                'A': P.Act.Invoke();
            end;
        end;
        Log.Add('> close');
        P.Close();
        Finish();
    end;

    local procedure U(Rows: Text; Steps: Text)
    var
        Launch: TestPage "PE Launcher";
        P: TestPage "PE SubHost";
        I: Integer;
    begin
        Seed(Rows);
        Launch.OpenView();
        P.Trap();
        Launch.NewSub.Invoke();
        for I := 1 to StrLen(Steps) do begin
            Log.Add('> ' + CopyStr(Steps, I, 1));
            case CopyStr(Steps, I, 1) of
                'S': P.Ship.SetValue('S1');
                'A': P.Act.Invoke();
            end;
        end;
        Log.Add('> close');
        P.Close();
        Finish();
    end;

    local procedure K(Rows: Text; Steps: Text)
    var
        Launch: TestPage "PE Launcher";
        P: TestPage "PE Card";
        I: Integer;
    begin
        Seed(Rows);
        Launch.OpenView();
        P.Trap();
        Launch.NewCard.Invoke();
        for I := 1 to StrLen(Steps) do begin
            Log.Add('> ' + CopyStr(Steps, I, 1));
            case CopyStr(Steps, I, 1) of
                'S': P.Ship.SetValue('S1');
                'A': P.Act.Invoke();
                'L': Log.Add(Format(P.Last()));
                'V': Log.Add('value ' + P.Sell.Value + ',' + P.Ship.Value);
            end;
        end;
        Log.Add('> close');
        P.Close();
        Finish();
    end;

    [Test] procedure C_N() begin C('N', ''); end;
    [Test] procedure C_NSA() begin C('N', 'SA'); end;
    [Test] procedure C_Y() begin C('Y', ''); end;
    [Test] procedure C_YSA() begin C('Y', 'SA'); end;
    [Test] procedure C_T() begin C('T', ''); end;
    [Test] procedure C_TSA() begin C('T', 'SA'); end;
    [Test] procedure C_Z() begin C('Z', ''); end;
    [Test] procedure C_ZSA() begin C('Z', 'SA'); end;
    [Test] procedure E_N() begin E('N', ''); end;
    [Test] procedure E_NSA() begin E('N', 'SA'); end;
    [Test] procedure E_Y() begin E('Y', ''); end;
    [Test] procedure U_N() begin U('N', ''); end;
    [Test] procedure U_NSA() begin U('N', 'SA'); end;
    [Test] procedure U_Y() begin U('Y', ''); end;
    [Test] procedure K_NLV() begin K('N', 'LV'); end;
    [Test] procedure K_NLSA() begin K('N', 'LSA'); end;
    [Test] procedure K_YLV() begin K('Y', 'LV'); end;
}
