// The rounds a part without a row owes after New(), and the shapes next to them (al-runner issue 12042).
page 54714 "NHE Lines Act"
{
    PageType = ListPart;
    SourceTable = "NHE Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Description; Rec.Description) { ApplicationArea = All; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Look) { ApplicationArea = All; trigger OnAction() begin Log.Add('p.act:' + Rec."Host No."); end; }
        }
    }

    var
        Log: Codeunit "NHE Log";

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('p.N:' + Rec."Host No." + '/' + xRec."Host No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('p.C:' + Rec."Host No." + '/' + xRec."Host No.");
    end;
}

page 54715 "NHE Doc Act"
{
    PageType = Document;
    SourceTable = "NHE Host";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
            part(Lines; "NHE Lines Act") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Look) { ApplicationArea = All; trigger OnAction() begin Log.Add('h.act:' + Rec."No."); end; }
        }
    }

    var
        Log: Codeunit "NHE Log";
}

page 54716 "NHE Doc FactBox"
{
    PageType = Document;
    SourceTable = "NHE Host";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Lines; "NHE Lines Act") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
}

page 54717 "NHE Doc Part ReadOnly"
{
    PageType = Document;
    SourceTable = "NHE Host";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NHE Lines Act") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); Editable = false; }
        }
    }
}

page 54718 "NHE Lines NoInsert"
{
    PageType = ListPart;
    SourceTable = "NHE Line";
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Description; Rec.Description) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "NHE Log";

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('p.C:' + Rec."Host No.");
    end;
}

page 54719 "NHE Doc NoInsert"
{
    PageType = Document;
    SourceTable = "NHE Host";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NHE Lines NoInsert") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
}

page 54720 "NHE Lines NewOnly"
{
    PageType = ListPart;
    SourceTable = "NHE Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Description; Rec.Description) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Look)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Add('p.Look:' + Rec."Host No.");
                end;
            }
        }
    }

    var
        Log: Codeunit "NHE Log";

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('p.N:' + Rec."Host No.");
    end;
}

page 54721 "NHE Doc NewOnly"
{
    PageType = Document;
    SourceTable = "NHE Host";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NHE Lines NewOnly") { ApplicationArea = All; SubPageLink = "Host No." = field("No."); }
        }
    }
}

// Every test ends with Error(<trace>), so a trace that the head changes, or gives where main refuses, shows as a difference.
codeunit 54703 "NHE Round Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NHE Log";

    local procedure Init(Stored: Boolean)
    var
        Host: Record "NHE Host";
        Line: Record "NHE Line";
    begin
        Host.DeleteAll();
        Line.DeleteAll();
        if Stored then begin
            Host."No." := 'H1';
            Host.Insert();
        end;
        Log.Reset();
    end;

    local procedure Stop()
    var
        Host: Record "NHE Host";
    begin
        Error('%1 hosts=%2', Log.Take(), Host.Count());
    end;

    // Main's answer is kept for these three: they come first, so no refused test runs before them.
    [Test]
    procedure FactBoxPartOnEditHost()
    var
        P: TestPage "NHE Doc FactBox";
    begin
        Init(true);
        P.OpenEdit();
        P.New();
        P."No.".SetValue('D1');
        Stop();
    end;

    [Test]
    procedure ReadOnlyPartOnEditHost()
    var
        P: TestPage "NHE Doc Part ReadOnly";
    begin
        Init(true);
        P.OpenEdit();
        P.New();
        P."No.".SetValue('D1');
        Stop();
    end;

    [Test]
    procedure NoInsertPartOnEditHost()
    var
        P: TestPage "NHE Doc NoInsert";
    begin
        Init(true);
        P.OpenEdit();
        P.New();
        P."No.".SetValue('D1');
        Stop();
    end;

    [Test]
    procedure EditNewKey()
    var
        P: TestPage "NHE Doc Act";
    begin
        Init(true);
        P.OpenEdit();
        P.New();
        Log.Add('|');
        P."No.".SetValue('D1');
        Log.Add('|');
        P.Close();
        Stop();
    end;

    [Test]
    procedure ViewNewKey()
    var
        P: TestPage "NHE Doc Act";
    begin
        Init(true);
        P.OpenView();
        P.New();
        Log.Add('|');
        P."No.".SetValue('D1');
        Log.Add('|');
        P.Close();
        Stop();
    end;

    [Test]
    procedure ViewNewName()
    var
        P: TestPage "NHE Doc Act";
    begin
        Init(true);
        P.OpenView();
        P.New();
        Log.Add('|');
        P.Name.SetValue('x');
        Log.Add('|');
        P.Close();
        Stop();
    end;

    [Test]
    procedure ViewNewNameThenAction()
    var
        P: TestPage "NHE Doc Act";
    begin
        Init(true);
        P.OpenView();
        P.New();
        P.Name.SetValue('x');
        P.Look.Invoke();
        Stop();
    end;

    [Test]
    procedure EditNewPartAction()
    var
        P: TestPage "NHE Doc Act";
    begin
        Init(true);
        P.OpenEdit();
        P.New();
        Log.Add('|');
        P.Lines.Look.Invoke();
        Log.Add('|');
        P.Close();
        Stop();
    end;

    [Test]
    procedure EditNewHostActionThenClose()
    var
        P: TestPage "NHE Doc Act";
    begin
        Init(true);
        P.OpenEdit();
        P.New();
        Log.Add('|');
        P.Look.Invoke();
        Log.Add('|');
        P.Close();
        Stop();
    end;

    [Test]
    procedure EditNewFailedInsertPartAction()
    var
        P: TestPage "NHE Doc Act";
    begin
        Init(true);
        P.OpenEdit();
        P.New();
        P."No.".SetValue('BAD');
        P.Lines.Look.Invoke();
        Stop();
    end;

    [Test]
    procedure ViewNewKeyThenHostAction()
    var
        P: TestPage "NHE Doc Act";
    begin
        Init(true);
        P.OpenView();
        P.New();
        P."No.".SetValue('D1');
        P.Look.Invoke();
        Stop();
    end;

    [Test]
    procedure NewRecordOnlyPartKeyClose()
    var
        P: TestPage "NHE Doc NewOnly";
    begin
        Init(true);
        P.OpenEdit();
        P.New();
        P."No.".SetValue('D1');
        P.Close();
        Stop();
    end;

    [Test]
    procedure NewRecordOnlyPartAction()
    var
        P: TestPage "NHE Doc NewOnly";
    begin
        Init(true);
        P.OpenEdit();
        P.New();
        P.Lines.Look.Invoke();
        Stop();
    end;

    [Test]
    procedure NewRecordOnlyFailedInsertPartAction()
    var
        P: TestPage "NHE Doc NewOnly";
    begin
        Init(true);
        P.OpenEdit();
        P.New();
        P."No.".SetValue('BAD');
        P.Lines.Look.Invoke();
        Stop();
    end;

    [Test]
    procedure NewRecordOnlyInsertWritesThenFailsPartAction()
    begin
        FailAfterWrite('WRITE');
    end;

    [Test]
    procedure NewRecordOnlyInsertCommitsThenFailsPartAction()
    begin
        FailAfterWrite('COMMIT');
    end;

    [Test]
    procedure NewRecordOnlyBlankInsertWritesThenFailsPartAction()
    var
        Host: Record "NHE Host";
        Line: Record "NHE Line";
        P: TestPage "NHE Doc NewOnly";
    begin
        Init(true);
        Line."Host No." := 'ARM';
        Line.Insert();
        P.OpenEdit();
        P.New();
        P.Lines.Look.Invoke();
        Error('%1 hosts=%2 lines=%3', Log.Take(), Host.Count(), Line.Count());
    end;

    // A variable of a single instance that the failed insert's trigger set: main runs no trigger there.
    [Test]
    procedure NewRecordOnlyBlankInsertSetsVariableThenFails()
    begin
        BlankInsert('SETS');
    end;

    // A statement of the insert's trigger that the runner refuses: main runs no trigger there.
    [Test]
    procedure NewRecordOnlyBlankInsertRefusedStatement()
    begin
        BlankInsert('REFUSED');
    end;

    local procedure BlankInsert(Arm: Code[20])
    var
        Host: Record "NHE Host";
        Line: Record "NHE Line";
        P: TestPage "NHE Doc NewOnly";
    begin
        Init(true);
        Line."Host No." := Arm;
        Line.Insert();
        P.OpenEdit();
        P.New();
        P.Lines.Look.Invoke();
        Error('%1 hosts=%2 lines=%3', Log.Take(), Host.Count(), Line.Count());
    end;

    // The second action is no first call on the part: main tries no insert before it.
    [Test]
    procedure NewRecordOnlyInsertFailsSecondPartAction()
    var
        Host: Record "NHE Host";
        Line: Record "NHE Line";
        P: TestPage "NHE Doc NewOnly";
    begin
        Init(true);
        P.OpenEdit();
        P.Lines.Look.Invoke();
        P.New();
        P."No.".SetValue('WRITE');
        P.Lines.Look.Invoke();
        Error('%1 hosts=%2 lines=%3', Log.Take(), Host.Count(), Line.Count());
    end;

    local procedure FailAfterWrite(HostNo: Code[20])
    var
        Host: Record "NHE Host";
        Line: Record "NHE Line";
        P: TestPage "NHE Doc NewOnly";
    begin
        Init(true);
        P.OpenEdit();
        P.New();
        P."No.".SetValue(HostNo);
        P.Lines.Look.Invoke();
        Error('%1 hosts=%2 lines=%3', Log.Take(), Host.Count(), Line.Count());
    end;

    [Test]
    procedure NewRecordOnlyBlankKeyExistsPartAction()
    var
        Host: Record "NHE Host";
        P: TestPage "NHE Doc NewOnly";
    begin
        Init(true);
        Host.Init();
        Host.Insert();
        P.OpenEdit();
        P.New();
        P.Lines.Look.Invoke();
        Stop();
    end;

    [Test]
    procedure FindPartOnRowThenNew()
    var
        Line: Record "NHE Line";
        P: TestPage "NHE Doc Find";
    begin
        Init(true);
        Line."Host No." := 'H1';
        Line."Line No." := 10000;
        Line.Insert();
        P.OpenEdit();
        P.New();
        P.Close();
        Stop();
    end;

    [Test]
    procedure FindPartKeyOntoItsLines()
    var
        Line: Record "NHE Line";
        P: TestPage "NHE Doc Find";
    begin
        Init(true);
        Line."Host No." := 'D1';
        Line."Line No." := 10000;
        Line.Insert();
        P.OpenEdit();
        P.New();
        P."No.".SetValue('D1');
        Stop();
    end;

    [Test]
    procedure FindPartKeyThenHostFirst()
    var
        P: TestPage "NHE Doc Find";
    begin
        Init(true);
        P.OpenEdit();
        P.New();
        P."No.".SetValue('D1');
        P.First();
        Stop();
    end;
}
