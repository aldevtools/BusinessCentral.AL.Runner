// Filter changed by validation code on a page opened with RunPageMode = Create. Test name: source (X extension, S subscriber),
// B = the code of OnBeforeValidate, A = of OnAfterValidate. Codes: L filter leaves the row outside, M filter keeps it inside,
// R Reset, W writes another table, N changes Name, F sets a FlowFilter, E raises.
table 50301 "VF Doc"
{
    fields
    {
        field(1; "Doc Type"; Option) { OptionMembers = Quote,Order; }
        field(2; "No."; Code[10]) { }
        field(3; "Sell-to No."; Code[10]) { }
        field(4; Name; Text[30]) { }
        field(5; Memo; Code[10]) { }
        field(6; FF; Code[10]) { FieldClass = FlowFilter; }
    }
    keys { key(PK; "Doc Type", "No.") { Clustered = true; } }
}

table 50302 "VF Other"
{
    fields { field(1; "No."; Code[10]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50300 "VF Host"
{
    fields { field(1; "No."; Code[10]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 50300 "VF Log"
{
    SingleInstance = true;

    var
        Entries: TextBuilder;
        BeforeCode: Text;
        AfterCode: Text;

    procedure Reset(NewBefore: Text; NewAfter: Text)
    begin
        Entries.Clear();
        BeforeCode := NewBefore;
        AfterCode := NewAfter;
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

    procedure Doc(Step: Text; var Rec: Record "VF Doc")
    begin
        Add(StrSubstNo('%1 [%2,%3,%4,%5] {%6}', Step, Rec."No.", Rec."Sell-to No.", Rec.Name, Rec.Memo, Rec.GetFilters()));
    end;

    procedure Before(var Rec: Record "VF Doc")
    begin
        Act(BeforeCode, Rec);
    end;

    procedure After(var Rec: Record "VF Doc")
    begin
        Act(AfterCode, Rec);
    end;

    local procedure Act(Code: Text; var Rec: Record "VF Doc")
    var
        Other: Record "VF Other";
    begin
        if Code = '' then
            exit;
        Doc('code', Rec);
        if StrPos(Code, 'L') > 0 then
            Rec.SetRange("Sell-to No.", 'Q');
        if StrPos(Code, 'M') > 0 then
            Rec.SetRange("Sell-to No.", Rec."Sell-to No.");
        if StrPos(Code, 'R') > 0 then
            Rec.Reset();
        if StrPos(Code, 'F') > 0 then
            Rec.SetRange(FF, 'a');
        if StrPos(Code, 'N') > 0 then
            Rec.Name := 'q';
        if StrPos(Code, 'W') > 0 then begin
            Other."No." := 'W';
            Other.Insert();
        end;
        if StrPos(Code, 'E') > 0 then
            Error('own');
    end;

    procedure Rows()
    var
        D: Record "VF Doc";
        Other: Record "VF Other";
    begin
        if D.FindSet() then
            repeat
                Doc('docrow', D);
            until D.Next() = 0;
        Add('other ' + Format(Other.Count()));
    end;
}

page 50301 "VF TExt"
{
    PageType = Card;
    SourceTable = "VF Doc";
    SourceTableView = where("Doc Type" = filter(Order));

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Sell; Rec."Sell-to No.") { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
            field(Memo; Rec.Memo) { ApplicationArea = All; }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean) begin Log.Doc('new', Rec); end;
    trigger OnAfterGetCurrRecord() begin Log.Doc('cur', Rec); end;
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin Log.Doc('ins', Rec); exit(true); end;
    trigger OnModifyRecord(): Boolean begin Log.Doc('mod', Rec); exit(true); end;

    var
        Log: Codeunit "VF Log";
}

pageextension 50302 "VF TExt Ext" extends "VF TExt"
{
    layout
    {
        modify(Memo)
        {
            trigger OnBeforeValidate() var Log: Codeunit "VF Log"; begin Log.Before(Rec); end;
            trigger OnAfterValidate() var Log: Codeunit "VF Log"; begin Log.After(Rec); end;
        }
    }
}

page 50303 "VF TSub"
{
    PageType = Card;
    SourceTable = "VF Doc";
    SourceTableView = where("Doc Type" = filter(Order));

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Sell; Rec."Sell-to No.") { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
            field(Memo; Rec.Memo) { ApplicationArea = All; }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean) begin Log.Doc('new', Rec); end;
    trigger OnAfterGetCurrRecord() begin Log.Doc('cur', Rec); end;
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin Log.Doc('ins', Rec); exit(true); end;
    trigger OnModifyRecord(): Boolean begin Log.Doc('mod', Rec); exit(true); end;

    var
        Log: Codeunit "VF Log";
}

codeunit 50301 "VF Sub"
{
    [EventSubscriber(ObjectType::Page, Page::"VF TSub", 'OnBeforeValidateEvent', 'Memo', false, false)]
    local procedure BeforeMemo(var Rec: Record "VF Doc")
    var
        Log: Codeunit "VF Log";
    begin
        Log.Before(Rec);
    end;

    [EventSubscriber(ObjectType::Page, Page::"VF TSub", 'OnAfterValidateEvent', 'Memo', false, false)]
    local procedure AfterMemo(var Rec: Record "VF Doc")
    var
        Log: Codeunit "VF Log";
    begin
        Log.After(Rec);
    end;
}

page 50304 "VF H"
{
    PageType = Card;
    SourceTable = "VF Host";

    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } } }

    actions
    {
        area(Processing)
        {
            action(X) { ApplicationArea = All; RunObject = page "VF TExt"; RunPageLink = "Sell-to No." = field("No."); RunPageMode = Create; }
            action(S) { ApplicationArea = All; RunObject = page "VF TSub"; RunPageLink = "Sell-to No." = field("No."); RunPageMode = Create; }
        }
    }
}

codeunit 50302 "VF Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "VF Log";

    local procedure Seed()
    var
        H: Record "VF Host";
        D: Record "VF Doc";
        Other: Record "VF Other";
    begin
        H.DeleteAll();
        D.DeleteAll();
        Other.DeleteAll();
        H."No." := 'H1';
        H.Insert();
        Commit();
    end;

    local procedure Go(Source: Text; Before: Text; After: Text)
    var
        H: TestPage "VF H";
        X: TestPage "VF TExt";
        S: TestPage "VF TSub";
    begin
        Log.Reset(Before, After);
        Seed();
        H.OpenEdit();
        if Source = 'X' then begin
            X.Trap();
            H.X.Invoke();
        end else begin
            S.Trap();
            H.S.Invoke();
        end;
        Log.Add('OPENED');
        Commit();
        asserterror begin
            if Source = 'X' then
                X.Memo.SetValue('M1')
            else
                S.Memo.SetValue('M1');
            Log.Add('SET-RETURNED');
            Log.Rows();
            if Source = 'X' then begin
                Log.Add('shown ' + X.Name.Value + ',' + X.Memo.Value);
                X.Close();
            end else begin
                Log.Add('shown ' + S.Name.Value + ',' + S.Memo.Value);
                S.Close();
            end;
            Log.Add('CLOSED');
            Log.Rows();
            Error('PBSTOP');
        end;
        Log.Add('END=' + GetLastErrorText());
        Error('actual <%1>', Log.Get());
    end;

    [Test] procedure X_Q() begin Go('X', '', ''); end;
    [Test] procedure XB_L() begin Go('X', 'L', ''); end;
    [Test] procedure XB_M() begin Go('X', 'M', ''); end;
    [Test] procedure XB_R() begin Go('X', 'R', ''); end;
    [Test] procedure SB_L() begin Go('S', 'L', ''); end;
    [Test] procedure SB_M() begin Go('S', 'M', ''); end;
    [Test] procedure SB_R() begin Go('S', 'R', ''); end;
    [Test] procedure XA_LW() begin Go('X', '', 'LW'); end;
    [Test] procedure XA_RW() begin Go('X', '', 'RW'); end;
    [Test] procedure XA_LN() begin Go('X', '', 'LN'); end;
    [Test] procedure XA_RN() begin Go('X', '', 'RN'); end;
    [Test] procedure XA_F() begin Go('X', '', 'F'); end;
    [Test] procedure XA_LF() begin Go('X', '', 'LF'); end;
    [Test] procedure XA_MF() begin Go('X', '', 'MF'); end;
    [Test] procedure XA_LE() begin Go('X', '', 'LE'); end;
    [Test] procedure XA_RE() begin Go('X', '', 'RE'); end;
    [Test] procedure SA_LW() begin Go('S', '', 'LW'); end;
    [Test] procedure SA_RW() begin Go('S', '', 'RW'); end;
    [Test] procedure SA_LN() begin Go('S', '', 'LN'); end;
    [Test] procedure SA_RN() begin Go('S', '', 'RN'); end;
    [Test] procedure SA_F() begin Go('S', '', 'F'); end;
    [Test] procedure SA_LF() begin Go('S', '', 'LF'); end;
    [Test] procedure SA_MF() begin Go('S', '', 'MF'); end;
    [Test] procedure SA_LE() begin Go('S', '', 'LE'); end;
    [Test] procedure SA_RE() begin Go('S', '', 'RE'); end;
}
