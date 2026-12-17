// The neighbors of the cells of probe PR 2201 (Round8c.al): the shapes one fact away from them take main's path or are refused as main.

// A ListPart over the key Seq: the part is not in the primary key ascending, its First and Last walk as a list's.
page 70815 "NB534F Order Part"
{
    PageType = ListPart;
    SourceTable = "NB534F Seq Row";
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
                field("No."; Rec."No.") { ApplicationArea = All; Editable = false; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetCurrentKey(Seq);
        Walker.Fill(Rec, 'O');
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Add('P' + Format(Rec."No."));
    end;

    var
        Walker: Codeunit "NB534F Walker";
}

page 70816 "NB534F Order Host"
{
    PageType = ListPlus;
    SourceTable = "NB534F Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534F Order Part") { ApplicationArea = All; }
        }
    }
}

// A list page (not a part) whose OnOpenPage gets row 2 of its rows.
page 70817 "NB534F Plain List"
{
    PageType = List;
    SourceTable = "NB534F Seq Row";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; Editable = false; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Walker.Fill(Rec, 'O');
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Add('P' + Format(Rec."No."));
    end;

    var
        Walker: Codeunit "NB534F Walker";
}

// A ListPlus host of the moving part with actions whose bodies are none of the three the cells measured.
page 70818 "NB534F Body Host"
{
    PageType = ListPlus;
    SourceTable = "NB534F Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534F Moving Part") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(UpdThenLog)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Walker: Codeunit "NB534F Walker";
                begin
                    CurrPage.Update(false);
                    Walker.Add('A');
                end;
            }
            action(UpdTwice)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Walker: Codeunit "NB534F Walker";
                begin
                    Walker.Add('A');
                    CurrPage.Update(false);
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

// The refused tests run in a codeunit of their own: a refusal makes the tests after it of the same codeunit ran-after-refused-step.
codeunit 70820 "NB534F Order Last Tests"
{
    Subtype = Test;

    var
        Steps: Codeunit "NB534F Steps";
        Observer: Codeunit "NB534F Check";
        Walker: Codeunit "NB534F Walker";

    // The part over the key Seq on row 2 of 44, its Last: a list's walk, past 20 rows it stops.
    [Test]
    procedure OpenEdit_OrderPart_Last_Unread22Below()
    var
        Host: TestPage "NB534F Order Host";
    begin
        Steps.Initialize(44, 2);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('last', Format(Host.Lines.Last()) + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Steps.Cleanup();
        Observer.Expect('open', '?');
        Observer.Expect('last', '?');
        Observer.Expect('close', '?');
        Observer.Verify();
    end;
}

codeunit 70821 "NB534F Plain List Tests"
{
    Subtype = Test;

    var
        Steps: Codeunit "NB534F Steps";
        Observer: Codeunit "NB534F Check";
        Walker: Codeunit "NB534F Walker";

    // A list page (not a part) on row 2 of 44, its Last: a list's walk, past 20 rows it stops.
    [Test]
    procedure OpenEdit_PlainList_Last_Unread22Below()
    var
        List: TestPage "NB534F Plain List";
    begin
        Steps.Initialize(44, 2);
        List.OpenEdit();
        List.Close();
        Walker.Take();
        List.OpenEdit();
        Observer.Observe('open', List."No.".Value() + '|' + Walker.Take());
        Observer.Observe('last', Format(List.Last()) + '|' + List."No.".Value() + '|' + Walker.Take());
        List.Close();
        Observer.Observe('close', Walker.Take());
        Steps.Cleanup();
        Observer.Expect('open', '?');
        Observer.Expect('last', '?');
        Observer.Expect('close', '?');
        Observer.Verify();
    end;
}

codeunit 70822 "NB534F Moved Part Update Tests"
{
    Subtype = Test;

    var
        Steps: Codeunit "NB534F Steps";
        Observer: Codeunit "NB534F Check";
        Walker: Codeunit "NB534F Walker";

    // The cell's action (G1) after the test moved the part to row 3: the part stands on a row its OnOpenPage did not leave Rec on.
    [Test]
    procedure OpenEdit_MovedByTest_HostAction_UpdateFalse()
    var
        Host: TestPage "NB534F Moving Host";
    begin
        Steps.Initialize(30, 2);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('next', Format(Host.Lines.Next()) + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Steps.ObserveAction(Host, 'action', 1);
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Steps.Cleanup();
        Observer.Expect('open', '?');
        Observer.Expect('next', '?');
        Observer.Expect('action', '?');
        Observer.Expect('close', '?');
        Observer.Verify();
    end;
}

codeunit 70823 "NB534F Body Update Tests"
{
    Subtype = Test;

    var
        Steps: Codeunit "NB534F Steps";
        Observer: Codeunit "NB534F Check";
        Walker: Codeunit "NB534F Walker";

    // The call before the log: none of the three bodies the cells measured.
    [Test]
    procedure OpenEdit_BodyHost_UpdateThenLog()
    var
        Host: TestPage "NB534F Body Host";
    begin
        Steps.Initialize(30, 2);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.UpdThenLog.Invoke();
        Observer.Observe('action', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Steps.Cleanup();
        Observer.Expect('open', '2|O2;' + Steps.Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('action', '1|A;P1;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P1;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // The call twice: none of the three bodies the cells measured.
    [Test]
    procedure OpenEdit_BodyHost_LogUpdateTwice()
    var
        Host: TestPage "NB534F Body Host";
    begin
        Steps.Initialize(30, 2);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.UpdTwice.Invoke();
        Observer.Observe('action', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Steps.Cleanup();
        Observer.Expect('open', '2|O2;' + Steps.Reads('P', 2, 21) + 'P2;P1;');
        Observer.Expect('action', '1|A;P1;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P1;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;
}
