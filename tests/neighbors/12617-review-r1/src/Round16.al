// The save of an unsaved edit before a host action changes the link of three parts that stand on a later line: one without row triggers, one
// with OnAfterGetRecord, one with both. An action that ends with an error leaves them as main does: loaded by the new link at the save,
// with the rows of that moment. BC keeps the old line there (corpus PR 3185, issue 12776).
table 80700 "NB SR Amount Line"
{
    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; "Doc No."; Code[10]) { }
        field(3; Amount; Integer) { }
    }
    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }
}

page 80700 "NB SR Amount Bare"
{
    PageType = ListPart;
    SourceTable = "NB SR Amount Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Amount; Rec.Amount) { ApplicationArea = All; }
            }
        }
    }

    procedure Shown(): Text
    begin
        exit(Format(Rec."Line No."));
    end;
}

page 80701 "NB SR Amount Read"
{
    PageType = ListPart;
    SourceTable = "NB SR Amount Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Amount; Rec.Amount) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('r' + Format(Rec."Line No."));
    end;

    var
        Log: Codeunit "NB SR Log";
}

page 80702 "NB SR Amount Both"
{
    PageType = ListPart;
    SourceTable = "NB SR Amount Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Amount; Rec.Amount) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('b' + Format(Rec."Line No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('c' + Format(Rec."Line No."));
    end;

    var
        Log: Codeunit "NB SR Log";
}

page 80703 "NB SR Amount Host"
{
    PageType = Document;
    SourceTable = "NB SR Link Doc";

    layout
    {
        area(Content)
        {
            field(Descr; Rec.Descr) { ApplicationArea = All; }
            field(LinesOf; Rec."Lines Of") { ApplicationArea = All; }
            part(Bare; "NB SR Amount Bare") { ApplicationArea = All; SubPageLink = "Doc No." = field("Lines Of"); }
            part(Read; "NB SR Amount Read") { ApplicationArea = All; SubPageLink = "Doc No." = field("Lines Of"); }
            part(Both; "NB SR Amount Both") { ApplicationArea = All; SubPageLink = "Doc No." = field("Lines Of"); }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WriteCommitFail)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Act();
                    Writer.Run();
                    Commit();
                    Error('boom');
                end;
            }
            action(WriteCommitStop)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Act();
                    Writer.Run();
                    Commit();
                    Error('');
                end;
            }
            action(Fail)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Act();
                    Error('boom');
                end;
            }
            action(ReachThenFail)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Add('A' + CurrPage.Bare.Page.Shown());
                    Error('boom');
                end;
            }
            action(WriteAndEnd)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Act();
                    Writer.Run();
                end;
            }
        }
    }

    trigger OnModifyRecord(): Boolean
    begin
        if Rec.Descr = 'x' then
            Rec."Lines Of" := 'D2';
    end;

    var
        Log: Codeunit "NB SR Log";
        Writer: Codeunit "NB SR Amount Writer";
}

codeunit 80701 "NB SR Amount Writer"
{
    // A new first line of D2, and another amount on the line that was its first.
    trigger OnRun()
    var
        Line: Record "NB SR Amount Line";
    begin
        Line."Line No." := 15;
        Line."Doc No." := 'D2';
        Line.Amount := 15;
        Line.Insert();
        Line.Get(20);
        Line.Amount := 99;
        Line.Modify();
    end;
}

codeunit 80700 "NB SR Round 16 Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB SR Log";
        Writer: Codeunit "NB SR Amount Writer";

    [Test]
    procedure SaveChangesLink_ActionWritesThenError_AsMain()
    var
        Host: TestPage "NB SR Amount Host";
    begin
        OpenAndEdit(Host);
        asserterror Host.WriteCommitFail.Invoke();
        Check('r20 r40 r60 r20 b20 b40 b60 b20 b20 c20 A E => 20/20 20/20 20/20', Log.Take() + ' => ' + Lines(Host));
    end;

    [Test]
    procedure SaveChangesLink_ActionWritesThenEmptyError_AsMain()
    var
        Host: TestPage "NB SR Amount Host";
    begin
        OpenAndEdit(Host);
        Host.WriteCommitStop.Invoke();
        Check('r20 r40 r60 r20 b20 b40 b60 b20 b20 c20 A E => 20/20 20/20 20/20', Log.Take() + ' => ' + Lines(Host));
    end;

    [Test]
    procedure SaveChangesLink_TestWritesAfterError_AsMain()
    var
        Host: TestPage "NB SR Amount Host";
    begin
        OpenAndEdit(Host);
        asserterror Host.Fail.Invoke();
        Writer.Run();
        Check('r20 r40 r60 r20 b20 b40 b60 b20 b20 c20 A E => 20/20 20/20 20/20', Log.Take() + ' => ' + Lines(Host));
    end;

    [Test]
    procedure SaveChangesLink_ActionReachesPartThenError_AsMain()
    var
        Host: TestPage "NB SR Amount Host";
    begin
        OpenAndEdit(Host);
        asserterror Host.ReachThenFail.Invoke();
        Check('r20 r40 r60 r20 b20 b40 b60 b20 b20 c20 A20 => 20/20 20/20 20/20', Log.Take() + ' => ' + Lines(Host));
    end;

    [Test]
    procedure SaveChangesLink_HostMovesAfterError_AsMain()
    var
        Host: TestPage "NB SR Amount Host";
    begin
        OpenAndEdit(Host);
        asserterror Host.Fail.Invoke();
        Host.Next();
        Check('5/5 5/5 5/5', Lines(Host));
    end;

    // BC keeps the key of line 30 and finds 40 by the new link.
    [Test]
    procedure SaveChangesLink_ActionWritesAndEnds_LandsFromHeldLine()
    var
        Host: TestPage "NB SR Amount Host";
    begin
        OpenAndEdit(Host);
        Host.WriteAndEnd.Invoke();
        Check('40/40 40/40 40/40', Lines(Host));
    end;

    // D1 has 25 more lines after 50: each part needs more than one load from line 30.
    [Test]
    procedure SaveChangesLink_LongPart_HostMovesAfterError_AsMain()
    var
        Host: TestPage "NB SR Amount Host";
    begin
        Initialize();
        InsertLongTail();
        OpenPartsAndEdit(Host);
        asserterror Host.Fail.Invoke();
        Host.Next();
        Check('5/5 5/5 5/5', Lines(Host));
    end;

    [Test]
    procedure SaveChangesLink_LongPart_ActionEnds_AsMain()
    var
        Host: TestPage "NB SR Amount Host";
    begin
        Initialize();
        InsertLongTail();
        OpenPartsAndEdit(Host);
        Host.WriteAndEnd.Invoke();
        Host.Next();
        Check('5/5 5/5 5/5', Lines(Host));
    end;

    local procedure InsertLongTail()
    var
        Line: Record "NB SR Amount Line";
        No: Integer;
    begin
        for No := 101 to 125 do begin
            Line."Line No." := No;
            Line."Doc No." := 'D1';
            Line.Insert();
        end;
    end;

    local procedure OpenAndEdit(var Host: TestPage "NB SR Amount Host")
    begin
        Initialize();
        OpenPartsAndEdit(Host);
    end;

    local procedure OpenPartsAndEdit(var Host: TestPage "NB SR Amount Host")
    begin
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Bare.GoToKey(30);
        Host.Read.GoToKey(30);
        Host.Both.GoToKey(30);
        Host.Descr.SetValue('x');
        Log.Take();
    end;

    local procedure Lines(var Host: TestPage "NB SR Amount Host"): Text
    begin
        exit(
            Host.Bare."Line No.".Value() + '/' + Host.Bare.Amount.Value() + ' ' +
            Host.Read."Line No.".Value() + '/' + Host.Read.Amount.Value() + ' ' +
            Host.Both."Line No.".Value() + '/' + Host.Both.Amount.Value());
    end;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('OBS:%1;END', Actual);
    end;

    // D1 has 10, 30, 50, D2 has 20, 40, 60 and D4, the next document, has 5, 35.
    local procedure Initialize()
    var
        Doc: Record "NB SR Link Doc";
        Line: Record "NB SR Amount Line";
    begin
        Doc.DeleteAll();
        Line.DeleteAll();
        InsertDoc('D1', 'D1');
        InsertDoc('D4', 'D4');
        InsertLine(10, 'D1');
        InsertLine(30, 'D1');
        InsertLine(50, 'D1');
        InsertLine(20, 'D2');
        InsertLine(40, 'D2');
        InsertLine(60, 'D2');
        InsertLine(5, 'D4');
        InsertLine(35, 'D4');
        Commit();
        Log.SetDelete(0);
        Log.Take();
    end;

    local procedure InsertDoc(No: Code[10]; LinesOf: Code[10])
    var
        Doc: Record "NB SR Link Doc";
    begin
        Doc."No." := No;
        Doc."Lines Of" := LinesOf;
        Doc.Insert();
    end;

    local procedure InsertLine(LineNo: Integer; DocNo: Code[10])
    var
        Line: Record "NB SR Amount Line";
    begin
        Line."Line No." := LineNo;
        Line."Doc No." := DocNo;
        Line.Amount := LineNo;
        Line.Insert();
    end;
}
