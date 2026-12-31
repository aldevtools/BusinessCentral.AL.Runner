// Round 8: an error around a host action that does not come out of the action's own code. Nothing here is measured on BC: every
// expected value is main's answer. The rows PartReadBeforeAction, PartReadAfterAction, Plain and Nested differ from main in the
// reads around the action and the kept line (cells `r20 A E` and `BB_m_er_cx_3_2_w` of corpus PR 3123). After a part trigger that raises
// in the load after the action BC closes the page; main and al-runner keep it open (PartReadAfterAction). The step is read as "error of the step|host Descr|shown line
// of the edited part|shown line of the read part|trace of the step". Trace: e the edited part's OnAfterGetRecord, r the read
// part's, T the RunObject target, X a read that raises.
table 80605 "NB SR Own Line"
{
    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; "Doc No."; Code[10]) { }
        field(3; Descr; Text[30]) { }
    }
    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }
}

codeunit 80607 "NB SR Around"
{
    SingleInstance = true;

    var
        Armed: Text;

    procedure Arm(Value: Text)
    begin
        Armed := Value;
    end;

    // P raises an error with a text, Q an empty one.
    procedure Fail(Value: Text)
    begin
        if Value = 'P' then
            Error('page');
        if Value = 'Q' then
            Error('');
    end;

    procedure FailOnce()
    var
        Log: Codeunit "NB SR Log";
        Value: Text;
    begin
        if Armed = '' then
            exit;
        Value := Armed;
        Armed := '';
        Log.Add('X');
        Fail(Value);
    end;
}

codeunit 80608 "NB SR Target"
{
    TableNo = "NB SR Head";

    trigger OnRun()
    var
        Around: Codeunit "NB SR Around";
        Log: Codeunit "NB SR Log";
    begin
        Log.Add('T');
        Around.FailOnce();
    end;
}

page 80676 "NB SR Edit Part"
{
    PageType = ListPart;
    SourceTable = "NB SR Own Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Descr; Rec.Descr) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('e' + Format(Rec."Line No."));
    end;

    trigger OnModifyRecord(): Boolean
    begin
        Around.Fail(Rec.Descr);
    end;

    var
        Log: Codeunit "NB SR Log";
        Around: Codeunit "NB SR Around";
}

page 80677 "NB SR Armed Part"
{
    PageType = ListPart;
    SourceTable = "NB SR Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('r' + Format(Rec."Line No."));
        Around.FailOnce();
    end;

    var
        Log: Codeunit "NB SR Log";
        Around: Codeunit "NB SR Around";
}

page 80678 "NB SR Around Doc"
{
    PageType = Document;
    SourceTable = "NB SR Head";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Descr; Rec.Descr) { ApplicationArea = All; }
            part(Edited; "NB SR Edit Part") { ApplicationArea = All; SubPageLink = "Doc No." = field("Lines Of"); }
            part(Lines; "NB SR Armed Part") { ApplicationArea = All; SubPageLink = "Doc No." = field("Lines Of"); }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Work)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Add('A');
                end;
            }
            action(ArmReload)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Add('A');
                    Around.Arm('P');
                    CurrPage.Update(false);
                end;
            }
            action(RunCode)
            {
                ApplicationArea = All;
                RunObject = codeunit "NB SR Target";
            }
            action(RunPage)
            {
                ApplicationArea = All;
                RunObject = page "NB SR Save Doc";
            }
            action(Plain)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Commit();
                    Error('outer');
                end;
            }
            action(Nested)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Commit();
                    Page.RunModal(Page::"NB SR Save Doc");
                    Log.Take();
                    Error('outer');
                end;
            }
        }
    }

    trigger OnModifyRecord(): Boolean
    begin
        Around.Fail(Rec.Descr);
    end;

    var
        Log: Codeunit "NB SR Log";
        Around: Codeunit "NB SR Around";
}

// A part linked by field(filter()): the host saves its edit on a path of its own.
page 80679 "NB SR Filter Link Doc"
{
    PageType = Document;
    SourceTable = "NB SR Head";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Descr; Rec.Descr) { ApplicationArea = All; }
            part(Edited; "NB SR Edit Part") { ApplicationArea = All; SubPageLink = "Doc No." = field(filter("Lines Of")); }
            part(Lines; "NB SR Armed Part") { ApplicationArea = All; SubPageLink = "Doc No." = field("Lines Of"); }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Work)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Add('A');
                end;
            }
        }
    }

    trigger OnModifyRecord(): Boolean
    begin
        Around.Fail(Rec.Descr);
    end;

    var
        Log: Codeunit "NB SR Log";
        Around: Codeunit "NB SR Around";
}

// The insert of a DelayedInsert card before an action. That save runs only on a card without parts.
page 80680 "NB SR Delayed Card"
{
    PageType = Card;
    SourceTable = "NB SR Head";
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Descr; Rec.Descr) { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Work)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Add('A');
                end;
            }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Around.Fail(Rec."No.");
    end;

    var
        Log: Codeunit "NB SR Log";
        Around: Codeunit "NB SR Around";
}

codeunit 80609 "NB SR Round 8 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure PartSave_EmptyError()
    begin
        PartSave('Q', 'no error||20|20|');
    end;

    [Test]
    procedure PartSave_Error()
    begin
        PartSave('P', 'page||20|20|');
    end;

    [Test]
    procedure RunCode_SaveEmptyError()
    begin
        OnDoc('Q', '', 'RunCode', 'no error|Q|20|20|');
    end;

    [Test]
    procedure RunCode_SaveError()
    begin
        OnDoc('P', '', 'RunCode', 'no error|P|20|20|');
    end;

    [Test]
    procedure RunPage_SaveEmptyError()
    begin
        OnDoc('Q', '', 'RunPage', 'no error|Q|20|20|');
    end;

    [Test]
    procedure RunCode_TargetEmptyError()
    begin
        OnDoc('S', 'Q', 'RunCode', 'no error|S|20|20|T X');
    end;

    [Test]
    procedure RunCode_TargetError()
    begin
        OnDoc('S', 'P', 'RunCode', 'page|S|20|20|T X');
    end;

    [Test]
    procedure RunCode_CleanHost_TargetEmptyError()
    begin
        OnDoc('', 'Q', 'RunCode', 'no error||20|20|T X');
    end;

    [Test]
    procedure PartReadBeforeAction_EmptyError()
    begin
        OnDoc('S', 'Q', 'Work', 'no error|S|20|20|e20 r20 X');
    end;

    [Test]
    procedure PartReadBeforeAction_Error()
    begin
        OnDoc('S', 'P', 'Work', 'page|S|20|20|e20 r20 X');
    end;

    [Test]
    procedure CleanHost_PartReadBeforeAction_EmptyError()
    begin
        OnDoc('', 'Q', 'Work', 'no error||20|20|e20 r20 X');
    end;

    [Test]
    procedure CleanHost_PartReadBeforeAction_Error()
    begin
        OnDoc('', 'P', 'Work', 'page||20|20|e20 r20 X');
    end;

    [Test]
    procedure PartReadAfterAction_Error()
    begin
        OnDoc('S', '', 'ArmReload', 'page|S|20||e20 r20 A e20 e30 e20 e10 r20 X');
    end;

    [Test]
    procedure Plain_SavedHost_Error()
    begin
        OnDoc('S', '', 'Plain', 'outer|S|20|20|e20 r20');
    end;

    [Test]
    [HandlerFunctions('FailInside')]
    procedure Nested_SavedHost_Error()
    begin
        OnDoc('S', '', 'Nested', 'outer|S|20|20|');
    end;

    [Test]
    procedure FilterLinkSave_EmptyError()
    begin
        FilterLink('Q', 'no error|Q|20|');
    end;

    [Test]
    procedure FilterLinkSave_Error()
    begin
        FilterLink('P', 'no error|P|20|');
    end;

    [Test]
    procedure DelayedInsert_EmptyError()
    begin
        Delayed('Q', 'no error|Q|A');
    end;

    [Test]
    procedure DelayedInsert_Error()
    begin
        Delayed('P', 'no error|P|A');
    end;

    // The last test: main refuses it, which flags every test after it.
    [Test]
    procedure CleanHost_PartReadAfterAction_Error()
    begin
        OnDoc('', '', 'ArmReload', 'page||20||e20 r20 A e20 e30 e20 e10 r20 X');
    end;

    [ModalPageHandler]
    procedure FailInside(var Inner: TestPage "NB SR Save Doc")
    begin
        Inner.GoToKey('H1');
        asserterror Inner.Work.Invoke();
    end;

    local procedure PartSave(Value: Text; Expected: Text)
    var
        Host: TestPage "NB SR Around Doc";
    begin
        Data();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Edited.GoToKey(20);
        Host.Lines.GoToKey(20);
        Host.Edited.Descr.SetValue(Value);
        Log.Take();
        asserterror
        begin
            Host.Work.Invoke();
            Error('no error');
        end;
        Read(Host, Expected);
    end;

    local procedure OnDoc(Value: Text; Armed: Text; Step: Text; Expected: Text)
    var
        Host: TestPage "NB SR Around Doc";
    begin
        Data();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Edited.GoToKey(20);
        Host.Lines.GoToKey(20);
        if Value <> '' then
            Host.Descr.SetValue(Value);
        Log.Take();
        Around.Arm(Armed);
        asserterror
        begin
            case Step of
                'Work':
                    Host.Work.Invoke();
                'ArmReload':
                    Host.ArmReload.Invoke();
                'RunCode':
                    Host.RunCode.Invoke();
                'RunPage':
                    Host.RunPage.Invoke();
                'Plain':
                    Host.Plain.Invoke();
                'Nested':
                    Host.Nested.Invoke();
            end;
            Error('no error');
        end;
        Read(Host, Expected);
    end;

    local procedure FilterLink(Value: Text; Expected: Text)
    var
        Host: TestPage "NB SR Filter Link Doc";
        Got: Text;
    begin
        Data();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.GoToKey(20);
        Host.Descr.SetValue(Value);
        Log.Take();
        asserterror
        begin
            Host.Work.Invoke();
            Error('no error');
        end;
        Got := GetLastErrorText();
        Got += '|' + Host.Descr.Value() + '|' + Host.Lines."Line No.".Value() + '|' + Log.Take();
        Check(Got, Expected);
    end;

    local procedure Delayed(Value: Text; Expected: Text)
    var
        Host: TestPage "NB SR Delayed Card";
        Got: Text;
    begin
        Data();
        Host.OpenNew();
        Host."No.".SetValue(Value);
        asserterror
        begin
            Host.Work.Invoke();
            Error('no error');
        end;
        Got := GetLastErrorText();
        Got += '|' + Host."No.".Value() + '|' + Log.Take();
        Check(Got, Expected);
    end;

    local procedure Read(var Host: TestPage "NB SR Around Doc"; Expected: Text)
    var
        Got: Text;
        Steps: Text;
    begin
        Got := GetLastErrorText();
        Steps := Log.Take();
        Got += '|' + Host.Descr.Value() + '|' + Host.Edited."Line No.".Value() + '|' + Host.Lines."Line No.".Value();
        Check(Got + '|' + Steps, Expected);
    end;

    // H1 links D1 with lines 10, 20 and 30 in both line tables.
    local procedure Data()
    var
        Head: Record "NB SR Head";
        Line: Record "NB SR Line";
        OwnLine: Record "NB SR Own Line";
        I: Integer;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        OwnLine.DeleteAll();
        Head."No." := 'H1';
        Head."Lines Of" := 'D1';
        Head.Insert();
        for I := 1 to 3 do begin
            Line."Line No." := I * 10;
            Line."Doc No." := 'D1';
            Line.Insert();
            OwnLine."Line No." := I * 10;
            OwnLine."Doc No." := 'D1';
            OwnLine.Insert();
        end;
        Commit();
        Log.SetDelete(0);
        Log.Take();
        Around.Arm('');
    end;

    local procedure Check(Got: Text; Expected: Text)
    begin
        if Got <> Expected then
            Error('expected [%1] got [%2]', Expected, Got);
    end;

    var
        Log: Codeunit "NB SR Log";
        Around: Codeunit "NB SR Around";
}
