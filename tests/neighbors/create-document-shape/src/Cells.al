// Create pages: a filter that OnAfterValidate code sets on the inserted row
// (corpus PR 3246, "RPM Create Validate Filter"), and hosts whose part table holds rows of the blank key and no row for
// the started value (corpus PR 3246, "RPM Create Empty Part").
table 54790 "N12785 Cell Host"
{
    fields { field(1; "No."; Code[10]) { } field(2; Name; Text[30]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 54791 "N12785 Cell VDoc"
{
    fields
    {
        field(1; "Doc Type"; Option) { OptionMembers = Quote,Order; }
        field(2; "No."; Code[10]) { }
        field(3; "Sell-to No."; Code[10]) { }
        field(4; Memo; Code[10]) { }
    }
    keys { key(PK; "Doc Type", "No.") { Clustered = true; } }
}

table 54792 "N12785 Cell MDoc"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; "Sell-to No."; Code[10]) { }
        field(3; "Ship Code"; Code[10]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 54790 "N12785 Cell Log"
{
    SingleInstance = true;

    var
        Entries: Text;
        Outcome: Text;

    procedure Reset(NewOutcome: Text)
    begin
        Entries := '';
        Outcome := NewOutcome;
    end;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ' ';
    end;

    procedure Doc(Step: Text; var Rec: Record "N12785 Cell MDoc")
    begin
        Add(StrSubstNo('%1[%2,%3]', Step, Rec."Sell-to No.", Rec."Ship Code"));
    end;

    procedure VDoc(Step: Text; var Rec: Record "N12785 Cell VDoc")
    begin
        Add(StrSubstNo('%1{%2}', Step, Rec.GetFilters()));
    end;

    procedure Validated(var Rec: Record "N12785 Cell VDoc")
    begin
        case Outcome of
            'FL':
                Rec.SetRange("Sell-to No.", 'Q');
            'FM':
                Rec.SetRange("Sell-to No.", Rec."Sell-to No.");
            'FC':
                Rec.SetRange("Sell-to No.");
            'FR':
                Rec.Reset();
        end;
    end;

    procedure Get(): Text
    begin
        exit(DelChr(Entries, '>'));
    end;

    procedure Verify(Expected: Text)
    begin
        if Get() <> Expected then
            Error('expected <%1>, got <%2>', Expected, Get());
    end;
}

page 54790 "N12785 Cell VCard"
{
    PageType = Card;
    SourceTable = "N12785 Cell VDoc";
    SourceTableView = where("Doc Type" = filter(Order));

    layout
    {
        area(Content)
        {
            field(Sell; Rec."Sell-to No.") { ApplicationArea = All; }
            field(Memo; Rec.Memo) { ApplicationArea = All; }
        }
    }

    // The triggers of the measured page (corpus PR 3246, "RPM VF Ext Card").
    trigger OnNewRecord(BelowxRec: Boolean)
    begin
    end;

    trigger OnAfterGetCurrRecord()
    begin
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "N12785 Cell Log";
    begin
        Log.VDoc('mod', Rec);
        exit(true);
    end;
}

pageextension 54790 "N12785 Cell VExt" extends "N12785 Cell VCard"
{
    layout
    {
        modify(Sell) { trigger OnAfterValidate() var Log: Codeunit "N12785 Cell Log"; begin Log.Validated(Rec); end; }
        modify(Memo) { trigger OnAfterValidate() var Log: Codeunit "N12785 Cell Log"; begin Log.Validated(Rec); end; }
    }
}

page 54792 "N12785 Cell TrigPart"
{
    PageType = ListPart;
    SourceTable = "N12785 Cell Host";

    layout { area(Content) { repeater(R) { field(Name; Rec.Name) { ApplicationArea = All; } } } }

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "N12785 Cell Log";
    begin
        Log.Add('partcur');
    end;
}

page 54793 "N12785 Cell Part"
{
    PageType = ListPart;
    SourceTable = "N12785 Cell Host";

    layout { area(Content) { repeater(R) { field(Name; Rec.Name) { ApplicationArea = All; } } } }
}

page 54794 "N12785 Cell TrigDoc"
{
    PageType = Document;
    SourceTable = "N12785 Cell MDoc";

    layout
    {
        area(Content)
        {
            field(Sell; Rec."Sell-to No.") { ApplicationArea = All; }
            field(Ship; Rec."Ship Code") { ApplicationArea = All; }
        }
        area(FactBoxes) { part(Info; "N12785 Cell TrigPart") { ApplicationArea = All; SubPageLink = "No." = field("Sell-to No."); } }
    }
    actions { area(Processing) { action(Act) { ApplicationArea = All; trigger OnAction() begin Log.Doc('act', Rec); end; } } }

    trigger OnNewRecord(BelowxRec: Boolean) begin Rec."Sell-to No." := 'P1'; Log.Doc('new', Rec); end;
    trigger OnAfterGetCurrRecord() begin Log.Doc('cur', Rec); end;
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin Log.Doc('ins', Rec); exit(true); end;
    trigger OnModifyRecord(): Boolean begin Log.Doc('mod', Rec); exit(true); end;

    var
        Log: Codeunit "N12785 Cell Log";
}

page 54795 "N12785 Cell Doc"
{
    PageType = Document;
    SourceTable = "N12785 Cell MDoc";

    layout
    {
        area(Content)
        {
            field(Sell; Rec."Sell-to No.") { ApplicationArea = All; }
            field(Ship; Rec."Ship Code") { ApplicationArea = All; }
        }
        area(FactBoxes) { part(Info; "N12785 Cell Part") { ApplicationArea = All; SubPageLink = "No." = field("Sell-to No."); } }
    }
    actions { area(Processing) { action(Act) { ApplicationArea = All; trigger OnAction() begin Log.Doc('act', Rec); end; } } }

    trigger OnNewRecord(BelowxRec: Boolean) begin Rec."Sell-to No." := 'P1'; Log.Doc('new', Rec); end;
    trigger OnAfterGetCurrRecord() begin Log.Doc('cur', Rec); end;
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin Log.Doc('ins', Rec); exit(true); end;
    trigger OnModifyRecord(): Boolean begin Log.Doc('mod', Rec); exit(true); end;

    var
        Log: Codeunit "N12785 Cell Log";
}

page 54796 "N12785 Cell List"
{
    PageType = List;
    SourceTable = "N12785 Cell MDoc";

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(Sell; Rec."Sell-to No.") { ApplicationArea = All; }
                field(Ship; Rec."Ship Code") { ApplicationArea = All; }
            }
        }
        area(FactBoxes) { part(Info; "N12785 Cell Part") { ApplicationArea = All; SubPageLink = "No." = field("Sell-to No."); } }
    }
}

page 54797 "N12785 Cell Launch"
{
    PageType = Card;
    SourceTable = "N12785 Cell Host";

    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } } }
    actions
    {
        area(Processing)
        {
            action(VCard) { ApplicationArea = All; RunObject = page "N12785 Cell VCard"; RunPageLink = "Sell-to No." = field("No."); RunPageMode = Create; }
            action(TrigDoc) { ApplicationArea = All; RunObject = page "N12785 Cell TrigDoc"; RunPageMode = Create; }
            action(PlainDoc) { ApplicationArea = All; RunObject = page "N12785 Cell Doc"; RunPageMode = Create; }
            action(DocList) { ApplicationArea = All; RunObject = page "N12785 Cell List"; RunPageMode = Create; }
        }
    }
}

codeunit 54791 "N12785 Cells"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "N12785 Cell Log";

    local procedure Seed(var L: TestPage "N12785 Cell Launch"; Outcome: Text; BlankRow: Boolean)
    var
        Host: Record "N12785 Cell Host";
        Doc: Record "N12785 Cell MDoc";
        VDoc: Record "N12785 Cell VDoc";
    begin
        Log.Reset(Outcome);
        VDoc.DeleteAll();
        Doc.DeleteAll();
        Host.DeleteAll();
        if BlankRow then begin
            Host."No." := '';
            Host.Name := 'blank';
            Host.Insert();
        end;
        Host."No." := 'P3';
        Host.Name := 'three';
        Host.Insert();
        Doc."No." := 'D1';
        Doc."Sell-to No." := 'P3';
        Doc.Insert();
        Commit();
        L.OpenEdit();
    end;

    local procedure Filtered(Outcome: Text; OnMemo: Boolean; Expected: Text)
    var
        P: TestPage "N12785 Cell VCard";
        L: TestPage "N12785 Cell Launch";
    begin
        Seed(L, Outcome, false);
        P.Trap();
        L.VCard.Invoke();
        if OnMemo then begin
            asserterror P.Memo.SetValue('M1');
        end else
            asserterror P.Sell.SetValue('Z9');
        if GetLastErrorText() = '' then
            Log.Add('returned')
        else
            Log.Add('refused-by-filter');
        P.Close();
        Log.Verify(Expected);
    end;

    // First, so that no refused test of main's run precedes it.
    [Test]
    procedure EmptyPartTrigger_Read()
    var
        P: TestPage "N12785 Cell TrigDoc";
        L: TestPage "N12785 Cell Launch";
    begin
        Seed(L, '', true);
        P.Trap();
        L.TrigDoc.Invoke();
        Log.Add(P.Ship.Value);
        P.Close();
        Error('actual <%1>', Log.Get());
    end;

    [Test]
    procedure Validate_FilterToOtherValue()
    begin
        Filtered('FL', false, 'refused-by-filter mod{Sell-to No.: Q}');
    end;

    [Test]
    procedure Validate_FilterToBlankOnMemo()
    var
        P: TestPage "N12785 Cell VCard";
        L: TestPage "N12785 Cell Launch";
    begin
        Seed(L, 'FM', false);
        P.Trap();
        L.VCard.Invoke();
        P.Memo.SetValue('M1');
        P.Close();
        Log.Verify('mod{Sell-to No.: ''''}');
    end;

    local procedure FilterGone(Outcome: Text)
    var
        P: TestPage "N12785 Cell VCard";
        L: TestPage "N12785 Cell Launch";
    begin
        Seed(L, Outcome, false);
        P.Trap();
        L.VCard.Invoke();
        P.Sell.SetValue('Z9');
        P.Close();
        // A local BC (the 28 series) runs no OnModifyRecord here, and neither does the runner.
        Log.Verify('');
    end;

    [Test]
    procedure Validate_FilterCleared()
    begin
        FilterGone('FC');
    end;

    [Test]
    procedure Validate_Reset()
    begin
        FilterGone('FR');
    end;

    [Test]
    procedure EmptyPartTrigger_SetThenAction()
    var
        P: TestPage "N12785 Cell TrigDoc";
        L: TestPage "N12785 Cell Launch";
    begin
        Seed(L, '', true);
        P.Trap();
        L.TrigDoc.Invoke();
        P.Ship.SetValue('S1');
        P.Act.Invoke();
        P.Close();
        Error('actual <%1>', Log.Get());
    end;

    local procedure Plain(Steps: Text; BlankRow: Boolean)
    var
        P: TestPage "N12785 Cell Doc";
        L: TestPage "N12785 Cell Launch";
        I: Integer;
    begin
        Seed(L, '', BlankRow);
        P.Trap();
        L.PlainDoc.Invoke();
        for I := 1 to StrLen(Steps) do
            case CopyStr(Steps, I, 1) of
                'F':
                    P.First();
                'L':
                    P.Last();
                'G':
                    P.GoToKey('D1');
                'I':
                    Log.Add(P.Info.Name.Value);
                'S':
                    P.Ship.SetValue('S1');
                'A':
                    P.Act.Invoke();
            end;
    end;

    [Test]
    procedure PlainPart_GoToKeyThenSet()
    begin
        Plain('GSA', true);
        Error('actual <%1>', Log.Get());
    end;

    [Test]
    procedure PlainPart_LastThenSet()
    begin
        Plain('LSA', true);
        Error('actual <%1>', Log.Get());
    end;

    [Test]
    procedure sell_then_ship_twice()
    begin
        Plain('SASA', false);
        Error('actual <%1>', Log.Get());
    end;

    [Test]
    procedure BlankHost_SameValueTypedAgain()
    begin
        Plain('SFSA', true);
        Error('actual <%1>', Log.Get());
    end;

    [Test]
    procedure BlankHost_SameValueAfterPartRead()
    begin
        Plain('ISFSA', true);
        Error('actual <%1>', Log.Get());
    end;

    [Test]
    procedure List_GoToKey()
    var
        P: TestPage "N12785 Cell List";
        L: TestPage "N12785 Cell Launch";
    begin
        Seed(L, '', true);
        P.Trap();
        L.DocList.Invoke();
        Log.Add(Format(P.GoToKey('D1')));
        Error('actual <%1>', Log.Get());
    end;

    [Test]
    procedure List_GoToRecord()
    var
        Doc: Record "N12785 Cell MDoc";
        P: TestPage "N12785 Cell List";
        L: TestPage "N12785 Cell Launch";
    begin
        Seed(L, '', true);
        Doc.Get('D1');
        P.Trap();
        L.DocList.Invoke();
        Log.Add(Format(P.GoToRecord(Doc)));
        Error('actual <%1>', Log.Get());
    end;
}
