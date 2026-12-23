// Neighbors of the row-1 gate (review round 1 of 9fd8212540): a part on row 1 keeps its mark through the calls probe PR 2516
// made on row 1 alone; every call below is none of them, so the head gives main's result.

page 70983 "NB534R12 Action Part"
{
    PageType = ListPart;
    SourceTable = "NB534N Seq Row";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(LogB)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Walker.Add('B');
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Walker.Fill(Rec);
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Add('P' + Format(Rec."No."));
    end;

    var
        Walker: Codeunit "NB534N Walker";
}

page 70986 "NB534R12 Action Host"
{
    PageType = ListPlus;
    SourceTable = "NB534N Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534R12 Action Part") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(LogA)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Walker.Add('A');
                end;
            }
        }
    }

    var
        Walker: Codeunit "NB534N Walker";
}

page 70984 "NB534R12 Curr Part"
{
    PageType = ListPart;
    SourceTable = "NB534N Seq Row";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Walker.Fill(Rec);
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Add('P' + Format(Rec."No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Walker.Add('C' + Format(Rec."No."));
    end;

    procedure Ask()
    begin
        Walker.Add('U(G)');
        CurrPage.Update(false);
    end;

    var
        Walker: Codeunit "NB534N Walker";
}

page 70987 "NB534R12 Curr Ask Host"
{
    PageType = ListPlus;
    SourceTable = "NB534N Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534R12 Curr Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask();
    end;
}

page 70985 "NB534R12 Past End Part"
{
    PageType = ListPart;
    SourceTable = "NB534N Seq Row";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Walker.Fill(Rec);
        Rec."No." := 99;
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Add('P' + Format(Rec."No."));
    end;

    procedure Prepare()
    begin
        Rec.SetCurrentKey(Seq);
        Rec.Ascending(false);
    end;

    var
        Walker: Codeunit "NB534N Walker";
}

page 70988 "NB534R12 Past End Host"
{
    PageType = ListPlus;
    SourceTable = "NB534N Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534R12 Past End Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.Prepare();
    end;
}

codeunit 70983 "NB534R12 Row1 Tests"
{
    Subtype = Test;

    var
        Observer: Codeunit "Probe Observer";
        Walker: Codeunit "NB534N Walker";

    // Host rows A, B and C; rows 1 to Rows, the part's OnOpenPage gets row Target; an empty log.
    local procedure Initialize(Rows: Integer; Target: Integer)
    var
        HostRow: Record "NB534N Host Row";
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        HostRow.Code := 'B';
        HostRow.Insert();
        HostRow.Code := 'C';
        HostRow.Insert();
        Walker.Setup(Rows, Target, 0);
        Walker.Take();
    end;

    local procedure Cleanup()
    var
        HostRow: Record "NB534N Host Row";
    begin
        HostRow.DeleteAll();
    end;

    local procedure ActionCall(var Host: TestPage "NB534R12 Action Host"; Which: Integer): Text
    begin
        if Which = 1 then
            Host.Lines.LogB.Invoke()
        else
            Host.LogA.Invoke();
        exit(Host.Lines."No.".Value() + '|' + Walker.Take());
    end;

    [Test]
    procedure Row1_PartAction_Logs_ThenClose()
    var
        Host: TestPage "NB534R12 Action Host";
    begin
        Initialize(30, 1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('action', ActionCall(Host, 1));
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '1|O1;P1;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P1;');
        Observer.Expect('action', '1|P1;B;P1;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    [Test]
    procedure Row1_HostAction_OnlyLogs_ThenClose()
    var
        Host: TestPage "NB534R12 Action Host";
    begin
        Initialize(30, 1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('action', ActionCall(Host, 2));
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '1|O1;P1;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P1;');
        Observer.Expect('action', '1|A;P1;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P1;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    [Test]
    procedure Row1_PartNext_ThenClose()
    var
        Host: TestPage "NB534R12 Action Host";
    begin
        Initialize(30, 1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('partnext', Format(Host.Lines.Next()) + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '1|O1;P1;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P1;');
        Observer.Expect('partnext', 'Yes|2|');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    [Test]
    procedure Row1_HostNext_PartNext_ThenClose()
    var
        Host: TestPage "NB534R12 Action Host";
    begin
        Initialize(30, 1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('moves', Format(Host.Next()) + Format(Host.Lines.Next()) + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '1|O1;P1;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P1;');
        Observer.Expect('moves', 'YesYes|2|');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    [Test]
    procedure Row1_CurrPart_AskingHost_ThenClose()
    var
        Host: TestPage "NB534R12 Curr Ask Host";
    begin
        Initialize(30, 1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '1|O1;U(G);P1;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P1;C1;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    [Test]
    procedure PastEnd_Unfiltered_HostSeqDesc_ThenClose()
    var
        Host: TestPage "NB534R12 Past End Host";
    begin
        Initialize(7, 1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '1|O1;P1;P2;P3;P4;P5;P6;P7;P1;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;
}
