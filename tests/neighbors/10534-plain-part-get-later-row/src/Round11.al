// Neighbors of the step model (review of runner PR 10543, round 11): one fact away from the sequences probe PR 2516 measured.
// None of these sequences is measured: the head opens the part on its row and then keeps main's path for the calls.

// The part of the hosts below that moved no row: its OnOpenPage fills its rows and leaves Rec on row 1 of them.
page 70980 "NB534R11 Still Part"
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
}

// Part 70681 on a host that is not a ListPlus.
page 70981 "NB534R11 Card Type Host"
{
    PageType = Card;
    SourceTable = "NB534N Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534N List Part") { ApplicationArea = All; }
        }
    }
}

// Part 70681 beside a part that moved no row.
page 70982 "NB534R11 Uneven Host"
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
            part(Lines; "NB534N List Part") { ApplicationArea = All; }
            part(Still; "NB534R11 Still Part") { ApplicationArea = All; }
        }
    }
}

codeunit 70980 "NB534R11 Step Tests"
{
    Subtype = Test;

    var
        Observer: Codeunit "Probe Observer";
        Walker: Codeunit "NB534N Walker";

    // Host rows A, B and C; rows 1 to 30, the part's OnOpenPage gets row Target; an empty log.
    local procedure Initialize(Target: Integer)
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
        Walker.Setup(30, Target, 0);
        Walker.Take();
    end;

    local procedure Cleanup()
    var
        HostRow: Record "NB534N Host Row";
    begin
        HostRow.DeleteAll();
    end;

    [Test]
    procedure OpenEdit_CardPartHost_PartNextHostNext()
    var
        Host: TestPage "NB534N Card Host";
    begin
        Initialize(2);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('partnext', Format(Host.Lines.Next()) + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('hostnext', Format(Host.Next()) + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;P2;');
        Observer.Expect('partnext', 'Yes|3|P3;');
        Observer.Expect('hostnext', 'Yes|3|');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    [Test]
    procedure OpenEdit_CardTypeHost_PartNextHostNext()
    var
        Host: TestPage "NB534R11 Card Type Host";
    begin
        Initialize(2);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('partnext', Format(Host.Lines.Next()) + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('hostnext', Format(Host.Next()) + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('partnext', 'Yes|3|');
        Observer.Expect('hostnext', 'Yes|3|');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    [Test]
    procedure OpenEdit_CardTypeHost_Row1_PartNextHostNext()
    var
        Host: TestPage "NB534R11 Card Type Host";
    begin
        Initialize(1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('partnext', Format(Host.Lines.Next()) + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('hostnext', Format(Host.Next()) + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '1|O1;P1;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P1;');
        Observer.Expect('partnext', 'Yes|2|');
        Observer.Expect('hostnext', 'Yes|2|');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    [Test]
    procedure OpenEdit_ListHost_PartPreviousAnsweredNo_HostNext()
    var
        Host: TestPage "NB534N List Host";
    begin
        Initialize(2);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('previous1', Format(Host.Lines.Previous()) + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('previous2', Format(Host.Lines.Previous()) + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('hostnext', Format(Host.Next()) + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('previous1', 'Yes|1|');
        Observer.Expect('previous2', 'No|1|');
        Observer.Expect('hostnext', 'Yes|1|');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    [Test]
    procedure OpenEdit_ListHost_PartFirst_HostNext()
    var
        Host: TestPage "NB534N List Host";
    begin
        Initialize(2);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('first', Format(Host.Lines.First()) + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('hostnext', Format(Host.Next()) + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('first', 'Yes|1|');
        Observer.Expect('hostnext', 'Yes|1|');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    [Test]
    procedure OpenEdit_UnevenHost_PartNextHostNext()
    var
        Host: TestPage "NB534R11 Uneven Host";
    begin
        Initialize(2);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('partnext', Format(Host.Lines.Next()) + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('hostnext', Format(Host.Next()) + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('partnext', 'Yes|3|');
        Observer.Expect('hostnext', 'Yes|3|');
        Observer.Expect('close', '');
        Observer.Verify();
    end;
}
