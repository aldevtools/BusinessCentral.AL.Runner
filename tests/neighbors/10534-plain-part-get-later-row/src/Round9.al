// The neighbors of the six cells of probe PR 2164 and PR 2173 that review round 8 (HIGH 4) found wrong on the head
// (AfterOpenCalls.al, Closes.al): the shapes one fact away from each. A test here expects what the head gave before the fix
// (the part read as on main after the open, or as the earlier rounds served it); a result that changes with the fix is a cell,
// not a neighbor. Each test names the pin fact it changes.

table 70830 "NB534G Host Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Code; Code[10]) { }
        field(2; Note; Text[30]) { }
        field(3; F1; Text[30]) { }
        field(4; F2; Text[30]) { }
        field(5; F3; Text[30]) { }
        field(6; F4; Text[30]) { }
        field(7; F5; Text[30]) { }
        field(8; F6; Text[30]) { }
        field(9; F7; Text[30]) { }
    }

    keys
    {
        key(PK; Code) { Clustered = true; }
    }
}

// The observations a test makes: the values the head gave before the fix, taken before the test's calls.
codeunit 70830 "NB534G Check"
{
    SingleInstance = true;

    var
        Expected: Dictionary of [Text, Text];
        Seen: Dictionary of [Text, Text];
        Order: List of [Text];

    procedure Start()
    begin
        Clear(Expected);
        Clear(Seen);
        Clear(Order);
    end;

    procedure Expect(Name: Text; Value: Text)
    begin
        Expected.Set(Name, Value);
    end;

    procedure Observe(Name: Text; Value: Text)
    begin
        Seen.Set(Name, Value);
        Order.Add(Name);
    end;

    procedure Verify()
    var
        Name: Text;
        All: Text;
    begin
        if Expected.Count() = 0 then begin
            foreach Name in Order do
                All += Name + '=[' + Seen.Get(Name) + '] ## ';
            Error('SEEN %1', All);
        end;
        foreach Name in Expected.Keys() do
            if not Seen.ContainsKey(Name) then
                Error('%1: not observed', Name)
            else if Seen.Get(Name) <> Expected.Get(Name) then
                Error('%1: expected [%2] but was [%3]', Name, Expected.Get(Name), Seen.Get(Name));
        foreach Name in Seen.Keys() do
            if not Expected.ContainsKey(Name) then
                Error('%1: no value expected, got [%2]', Name, Seen.Get(Name));
    end;
}

// A ListPlus host of a CardPart that asks its Update(false).
page 70830 "NB534G Card Part Ask Host"
{
    PageType = ListPlus;
    SourceTable = "NB534A Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534A Card Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;
}

// A ListPlus host of a ListPart that asks its Update(true).
page 70831 "NB534G List Ask True Host"
{
    PageType = ListPlus;
    SourceTable = "NB534A Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534A List Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.AskTrue('G');
    end;
}

// A ListPlus host of a linked stored ListPart that asks its Update(false).
page 70832 "NB534G Linked List Ask Host"
{
    PageType = ListPlus;
    SourceTable = "NB534A Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534A Linked Part") { ApplicationArea = All; SubPageLink = Code = field(Code); }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;
}

// A Document host of a linked stored CardPart that asks its Update(false).
page 70833 "NB534G Linked Card Ask Host"
{
    PageType = Document;
    SourceTable = "NB534A Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534A Linked Card Part") { ApplicationArea = All; SubPageLink = Code = field(Code); }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Ask('G');
    end;
}

// A Document host of a linked stored ListPart that asks its Update(true).
page 70834 "NB534G Linked Ask True Host"
{
    PageType = Document;
    SourceTable = "NB534A Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534A Linked Part") { ApplicationArea = All; SubPageLink = Code = field(Code); }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.AskTrue('G');
    end;
}

// A ListPlus host of the part 70660: F1 and F2 are the cells' bodies, F3 to F7 differ from them in one fact each.
page 70835 "NB534G Validate Host"
{
    PageType = ListPlus;
    SourceTable = "NB534G Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            field(F1; Rec.F1)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    CurrPage.Lines.Page.GoToRow(4);
                end;
            }
            field(F2; Rec.F2)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    CurrPage.Lines.Page.Ask('V');
                end;
            }
            field(F3; Rec.F3)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    CurrPage.Lines.Page.GoToRow(5);
                end;
            }
            field(F4; Rec.F4)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    CurrPage.Lines.Page.GoToRow(2);
                end;
            }
            field(F5; Rec.F5)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    CurrPage.Lines.Page.AskTrue('V');
                end;
            }
            field(F6; Rec.F6)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    CurrPage.Lines.Page.Ask('V');
                    CurrPage.Lines.Page.Ask('W');
                end;
            }
            field(F7; Rec.F7)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    Walker.Add('H');
                    CurrPage.Lines.Page.GoToRow(4);
                end;
            }
            part(Lines; "NB534A List Part") { ApplicationArea = All; }
        }
    }

    var
        Walker: Codeunit "NB534A Walker";
}

// A Card host with the cells' OnValidate bodies.
page 70836 "NB534G Card Validate Host"
{
    PageType = Card;
    SourceTable = "NB534G Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            field(F1; Rec.F1)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    CurrPage.Lines.Page.GoToRow(4);
                end;
            }
            field(F2; Rec.F2)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    CurrPage.Lines.Page.Ask('V');
                end;
            }
            part(Lines; "NB534A List Part") { ApplicationArea = All; }
        }
    }
}

// A ListPlus host of a CardPart with the cells' OnValidate bodies.
page 70837 "NB534G Card Part Validate Host"
{
    PageType = ListPlus;
    SourceTable = "NB534G Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            field(F1; Rec.F1)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    CurrPage.Lines.Page.GoToRow(4);
                end;
            }
            field(F2; Rec.F2)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    CurrPage.Lines.Page.Ask('V');
                end;
            }
            part(Lines; "NB534A Card Part") { ApplicationArea = All; }
        }
    }
}

codeunit 70831 "NB534G Call Tests"
{
    Subtype = Test;

    var
        Observer: Codeunit "NB534G Check";

    // Host rows A, B and C of both host tables; Lines lines of A (11 to 10 + Lines) and of B (21 to 20 + Lines); the parts' setup.
    local procedure Initialize(Rows: Integer; Target: Integer; AskKind: Integer; Lines: Integer)
    var
        HostRow: Record "NB534A Host Row";
        ValidateRow: Record "NB534G Host Row";
        Line: Record "NB534A Line";
        Walker: Codeunit "NB534A Walker";
        Code: Text;
        No: Integer;
    begin
        Cleanup();
        foreach Code in 'A,B,C'.Split(',') do begin
            HostRow.Code := CopyStr(Code, 1, 10);
            HostRow.Insert();
            ValidateRow.Code := CopyStr(Code, 1, 10);
            ValidateRow.Insert();
        end;
        for No := 1 to Lines do begin
            Line.Code := 'A';
            Line."No." := 10 + No;
            Line.Insert();
            Line.Code := 'B';
            Line."No." := 20 + No;
            Line.Insert();
        end;
        Walker.Setup(Rows, Target, AskKind);
        Walker.Take();
    end;

    local procedure Cleanup()
    var
        HostRow: Record "NB534A Host Row";
        ValidateRow: Record "NB534G Host Row";
        Line: Record "NB534A Line";
    begin
        HostRow.DeleteAll();
        ValidateRow.DeleteAll();
        Line.DeleteAll();
    end;

    // The part's kind: a CardPart on the ListPlus host that asks Update(false); GoToRecord B.
    [Test]
    procedure OpenEdit_CardPartAskHost_HostGoToRecordB_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534G Card Part Ask Host";
        HostRow: Record "NB534A Host Row";
    begin
        Observer.Start();
        Initialize(30, 2, 1, 5);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        HostRow.Get('B');
        Observer.Observe('gotorecord', Format(Host.GoToRecord(HostRow)) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;U(G);P2;P2;');
        Observer.Expect('gotorecord', 'Yes|B|2|U(G);U(G);P2;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // The host's type: a Card host that asks Update(false); GoToRecord B.
    [Test]
    procedure OpenEdit_CardAskHost_HostGoToRecordB_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A Card Ask Host";
        HostRow: Record "NB534A Host Row";
    begin
        Observer.Start();
        Initialize(30, 2, 1, 5);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        HostRow.Get('B');
        Observer.Observe('gotorecord', Format(Host.GoToRecord(HostRow)) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;U(G);P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;P2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('gotorecord', 'Yes|B|2|U(G);U(G);P2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('close', 'P2;');
        Observer.Verify();
    end;

    // The host's type: a Document host that asks Update(false); GoToKey C.
    [Test]
    procedure OpenEdit_DocAskHost_HostGoToKeyC_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A Doc Ask Host";
        HostRow: Record "NB534A Host Row";
    begin
        Observer.Start();
        Initialize(30, 2, 1, 5);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('gotokey', Format(Host.GoToKey('C')) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;U(G);P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;P2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('gotokey', 'Yes|C|2|U(G);U(G);U(G);P2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('close', 'P2;');
        Observer.Verify();
    end;

    // The route: the ListPlus host opened by OpenView; GoToRecord B.
    [Test]
    procedure OpenView_ListAskHost_HostGoToRecordB_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A List Ask Host";
        HostRow: Record "NB534A Host Row";
    begin
        Observer.Start();
        Initialize(30, 2, 1, 5);
        Host.OpenView();
        Host.Close();
        Walker.Take();
        Host.OpenView();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        HostRow.Get('B');
        Observer.Observe('gotorecord', Format(Host.GoToRecord(HostRow)) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;U(G);P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;P2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('gotorecord', 'Yes|B|2|U(G);U(G);P2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('close', 'P2;');
        Observer.Verify();
    end;

    // The save flag: the host asks Update(true); GoToRecord B.
    [Test]
    procedure OpenEdit_ListAskTrueHost_HostGoToRecordB_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534G List Ask True Host";
        HostRow: Record "NB534A Host Row";
    begin
        Observer.Start();
        Initialize(30, 2, 1, 5);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        HostRow.Get('B');
        Observer.Observe('gotorecord', Format(Host.GoToRecord(HostRow)) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;U(G);P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;P2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('gotorecord', 'Yes|B|1|U(G);U(G);P1;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P1;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // The target: GoToRecord of the row the host stands on.
    [Test]
    procedure OpenEdit_ListAskHost_HostGoToRecordA_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A List Ask Host";
        HostRow: Record "NB534A Host Row";
    begin
        Observer.Start();
        Initialize(30, 2, 1, 5);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        HostRow.Get('A');
        Observer.Observe('gotorecord', Format(Host.GoToRecord(HostRow)) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;U(G);P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;P2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('gotorecord', 'Yes|A|2|U(G);P2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('close', 'P2;');
        Observer.Verify();
    end;

    // The target: GoToRecord of a row the table does not hold.
    [Test]
    procedure OpenEdit_ListAskHost_HostGoToRecordMissing_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A List Ask Host";
        HostRow: Record "NB534A Host Row";
    begin
        Observer.Start();
        Initialize(30, 2, 1, 5);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        HostRow.Code := 'Z';
        Observer.Observe('gotorecord', Format(Host.GoToRecord(HostRow)) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;U(G);P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;P2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('gotorecord', 'No|A|2|U(G);U(G);U(G);U(G);');
        Observer.Expect('close', 'P2;');
        Observer.Verify();
    end;

    // The calls: a Next before the GoToRecord.
    [Test]
    procedure OpenEdit_ListAskHost_HostNextThenGoToRecordC_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A List Ask Host";
        HostRow: Record "NB534A Host Row";
    begin
        Observer.Start();
        Initialize(30, 2, 1, 5);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('next', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        HostRow.Get('C');
        Observer.Observe('gotorecord', Format(Host.GoToRecord(HostRow)) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;U(G);P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;P2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('next', 'Yes|B|2|U(G);P2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('gotorecord', 'Yes|C|2|U(G);U(G);U(G);P2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('close', 'P2;');
        Observer.Verify();
    end;

    // The host's type: the linked ListPart on a ListPlus host; GoToRecord B.
    [Test]
    procedure OpenEdit_LinkedListAskHost_HostGoToRecordB_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534G Linked List Ask Host";
        HostRow: Record "NB534A Host Row";
    begin
        Observer.Start();
        Initialize(30, 2, 1, 5);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        HostRow.Get('B');
        Observer.Observe('gotorecord', Format(Host.GoToRecord(HostRow)) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '12|O12;U(G);P12;P13;P14;P15;P12;P11;P12;P12;P13;P14;P15;P12;P11;');
        Observer.Expect('gotorecord', 'Yes|B|21|U(G);U(G);P21;P22;P23;P24;P25;P21;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // The part's kind: a linked CardPart on the Document host; GoToRecord B.
    [Test]
    procedure OpenEdit_LinkedCardAskHost_HostGoToRecordB_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534G Linked Card Ask Host";
        HostRow: Record "NB534A Host Row";
    begin
        Observer.Start();
        Initialize(30, 2, 1, 5);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        HostRow.Get('B');
        Observer.Observe('gotorecord', Format(Host.GoToRecord(HostRow)) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '12|O12;U(G);P12;P12;');
        Observer.Expect('gotorecord', 'Yes|B|21|U(G);U(G);P21;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // The call: GoToKey B on the Document host of the linked ListPart.
    [Test]
    procedure OpenEdit_LinkedAskHost_HostGoToKeyB_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A Linked Ask Host";
        HostRow: Record "NB534A Host Row";
    begin
        Observer.Start();
        Initialize(30, 2, 1, 5);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('gotokey', Format(Host.GoToKey('B')) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '12|O12;U(G);P12;P13;P14;P15;P12;P11;P12;P12;P13;P14;P15;P12;P11;');
        Observer.Expect('gotokey', 'Yes|B|21|U(G);U(G);P21;P22;P23;P24;P25;P21;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // The calls: a Next before the GoToRecord.
    [Test]
    procedure OpenEdit_LinkedAskHost_HostNextThenGoToRecordC_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A Linked Ask Host";
        HostRow: Record "NB534A Host Row";
    begin
        Observer.Start();
        Initialize(30, 2, 1, 5);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('next', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        HostRow.Get('C');
        Observer.Observe('gotorecord', Format(Host.GoToRecord(HostRow)) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '12|O12;U(G);P12;P13;P14;P15;P12;P11;P12;P12;P13;P14;P15;P12;P11;');
        Observer.Expect('next', 'Yes|B|21|U(G);P21;P22;P23;P24;P25;P21;');
        Observer.Expect('gotorecord', 'Yes|C||U(G);P11;P12;P13;P14;P15;P11;U(G);P21;P22;P23;P24;P25;P21;U(G);');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // The save flag: the host asks Update(true); GoToRecord B.
    [Test]
    procedure OpenEdit_LinkedAskTrueHost_HostGoToRecordB_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534G Linked Ask True Host";
        HostRow: Record "NB534A Host Row";
    begin
        Observer.Start();
        Initialize(30, 2, 1, 5);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        HostRow.Get('B');
        Observer.Observe('gotorecord', Format(Host.GoToRecord(HostRow)) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '12|O12;U(G);P12;P13;P14;P15;P12;P11;P12;P12;P13;P14;P15;P12;P11;');
        Observer.Expect('gotorecord', 'Yes|B|21|U(G);U(G);P21;P22;P23;P24;P25;P21;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // The rows: 7 lines of A and of B, the part on the second.
    [Test]
    procedure OpenEdit_LinkedAskHost_Lines7_HostGoToRecordB_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A Linked Ask Host";
        HostRow: Record "NB534A Host Row";
    begin
        Observer.Start();
        Initialize(30, 2, 1, 7);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        HostRow.Get('B');
        Observer.Observe('gotorecord', Format(Host.GoToRecord(HostRow)) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '12|O12;U(G);P12;P13;P14;P15;P16;P17;P12;P11;P12;P12;P13;P14;P15;P16;P17;P12;P11;');
        Observer.Expect('gotorecord', 'Yes|B|21|U(G);U(G);P21;P22;P23;P24;P25;P26;P27;P21;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // The target: GoToRecord of the row the host stands on.
    [Test]
    procedure OpenEdit_LinkedAskHost_HostGoToRecordA_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A Linked Ask Host";
        HostRow: Record "NB534A Host Row";
    begin
        Observer.Start();
        Initialize(30, 2, 1, 5);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        HostRow.Get('A');
        Observer.Observe('gotorecord', Format(Host.GoToRecord(HostRow)) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '12|O12;U(G);P12;P13;P14;P15;P12;P11;P12;P12;P13;P14;P15;P12;P11;');
        Observer.Expect('gotorecord', 'Yes|A|12|U(G);');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // The calls: two Next on the Worksheet host.
    [Test]
    procedure OpenEdit_SheetAskHost_HostNextTwice_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A Sheet Ask Host";
        HostRow: Record "NB534A Host Row";
    begin
        Observer.Start();
        Initialize(30, 2, 1, 5);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('next1', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('next2', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;U(G);U(G);U(G);U(G);P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;P2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('next1', 'Yes|B|2|');
        Observer.Expect('next2', 'Yes|C|2|');
        Observer.Expect('close', 'P2;');
        Observer.Verify();
    end;

    // The call: Last in place of Next on the Worksheet host.
    [Test]
    procedure OpenEdit_SheetAskHost_HostLast_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A Sheet Ask Host";
        HostRow: Record "NB534A Host Row";
    begin
        Observer.Start();
        Initialize(30, 2, 1, 5);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('last', Format(Host.Last()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;U(G);U(G);U(G);U(G);P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;P2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('last', 'Yes|C|2|');
        Observer.Expect('close', 'P2;');
        Observer.Verify();
    end;

    // The calls: a Next of the part before the host's.
    [Test]
    procedure OpenEdit_SheetAskHost_PartNextThenHostNext_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534A Sheet Ask Host";
        HostRow: Record "NB534A Host Row";
    begin
        Observer.Start();
        Initialize(30, 2, 1, 5);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('partnext', Format(Host.Lines.Next()) + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('next', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;U(G);U(G);U(G);U(G);P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;P2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('partnext', 'Yes|3|');
        Observer.Expect('next', 'Yes|B|3|');
        Observer.Expect('close', 'P3;');
        Observer.Verify();
    end;

    // The constant: the OnValidate gets row 5 of the part.
    [Test]
    procedure OpenEdit_ValidateHost_GoToRow5_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534G Validate Host";
        HostRow: Record "NB534A Host Row";
    begin
        Observer.Start();
        Initialize(30, 2, 1, 5);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.F3.SetValue('X');
        Observer.Observe('setvalue', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('setvalue', '5|G5;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // The move: the OnValidate gets the row the part stands on.
    [Test]
    procedure OpenEdit_ValidateHost_GoToRow2_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534G Validate Host";
        HostRow: Record "NB534A Host Row";
    begin
        Observer.Start();
        Initialize(30, 2, 1, 5);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.F4.SetValue('X');
        Observer.Observe('setvalue', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('setvalue', '2|G2;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // The save flag: the OnValidate asks the part's Update(true).
    [Test]
    procedure OpenEdit_ValidateHost_AskTrue_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534G Validate Host";
        HostRow: Record "NB534A Host Row";
    begin
        Observer.Start();
        Initialize(30, 2, 1, 5);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.F5.SetValue('X');
        Observer.Observe('setvalue', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('setvalue', '2|U(V);');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // The asks: the OnValidate asks the part's Update(false) twice.
    [Test]
    procedure OpenEdit_ValidateHost_TwoAsks_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534G Validate Host";
        HostRow: Record "NB534A Host Row";
    begin
        Observer.Start();
        Initialize(30, 2, 1, 5);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.F6.SetValue('X');
        Observer.Observe('setvalue', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('setvalue', '2|U(V);U(W);');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // The body: a log before the call of the part.
    [Test]
    procedure OpenEdit_ValidateHost_LogThenGoToRow4_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534G Validate Host";
        HostRow: Record "NB534A Host Row";
    begin
        Observer.Start();
        Initialize(30, 2, 1, 5);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.F7.SetValue('X');
        Observer.Observe('setvalue', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('setvalue', '4|H;G4;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // The ask: the part's Ask asks nothing (AskKind 0).
    [Test]
    procedure OpenEdit_ValidateHost_AskPart_PartAsksNothing_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534G Validate Host";
        HostRow: Record "NB534A Host Row";
    begin
        Observer.Start();
        Initialize(30, 2, 0, 5);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.F2.SetValue('X');
        Observer.Observe('setvalue', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('setvalue', '2|U(V);');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // The host's type: a Card host with the cell's OnValidate that asks.
    [Test]
    procedure OpenEdit_CardValidateHost_AskPart_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534G Card Validate Host";
        HostRow: Record "NB534A Host Row";
    begin
        Observer.Start();
        Initialize(30, 2, 1, 5);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.F2.SetValue('X');
        Observer.Observe('setvalue', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('setvalue', '2|U(V);');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // The host's type: a Card host with the cell's OnValidate that moves.
    [Test]
    procedure OpenEdit_CardValidateHost_MovesPart_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534G Card Validate Host";
        HostRow: Record "NB534A Host Row";
    begin
        Observer.Start();
        Initialize(30, 2, 1, 5);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.F1.SetValue('X');
        Observer.Observe('setvalue', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('setvalue', '4|G4;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // The part's kind: a CardPart with the cell's OnValidate that asks.
    [Test]
    procedure OpenEdit_CardPartValidateHost_AskPart_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534G Card Part Validate Host";
        HostRow: Record "NB534A Host Row";
    begin
        Observer.Start();
        Initialize(30, 2, 1, 5);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.F2.SetValue('X');
        Observer.Observe('setvalue', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;P2;');
        Observer.Expect('setvalue', '2|U(V);');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // The part's kind: a CardPart with the cell's OnValidate that moves.
    [Test]
    procedure OpenEdit_CardPartValidateHost_MovesPart_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534G Card Part Validate Host";
        HostRow: Record "NB534A Host Row";
    begin
        Observer.Start();
        Initialize(30, 2, 1, 5);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.F1.SetValue('X');
        Observer.Observe('setvalue', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;P2;');
        Observer.Expect('setvalue', '4|G4;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // The call after the move: the part's Next before Close (the client row is gone).
    [Test]
    procedure OpenEdit_ValidateHost_MovesPart_ThenPartNext_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534G Validate Host";
        HostRow: Record "NB534A Host Row";
    begin
        Observer.Start();
        Initialize(30, 2, 1, 5);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.F1.SetValue('X');
        Observer.Observe('setvalue', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('partnext', Format(Host.Lines.Next()) + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('setvalue', '2|G4;');
        Observer.Expect('partnext', 'Yes|5|');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // The call after the move: the host's Next before Close.
    [Test]
    procedure OpenEdit_ValidateHost_MovesPart_ThenHostNext_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534G Validate Host";
        HostRow: Record "NB534A Host Row";
    begin
        Observer.Start();
        Initialize(30, 2, 1, 5);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.F1.SetValue('X');
        Observer.Observe('setvalue', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('next', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('setvalue', '2|G4;');
        Observer.Expect('next', 'Yes|B|4|');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // The call after the move: a second value typed before Close.
    [Test]
    procedure OpenEdit_ValidateHost_MovesPart_ThenSetValue_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534G Validate Host";
        HostRow: Record "NB534A Host Row";
    begin
        Observer.Start();
        Initialize(30, 2, 1, 5);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.F1.SetValue('X');
        Observer.Observe('setvalue', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.F1.SetValue('X');
        Observer.Observe('setvalue2', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('setvalue', '2|G4;');
        Observer.Expect('setvalue2', '4|G4;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // The call after the ask: the host's Next before Close.
    [Test]
    procedure OpenEdit_ValidateHost_AsksPart_ThenHostNext_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534G Validate Host";
        HostRow: Record "NB534A Host Row";
    begin
        Observer.Start();
        Initialize(30, 2, 1, 5);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.F2.SetValue('X');
        Observer.Observe('setvalue', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('next', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('setvalue', '2|U(V);P2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('next', 'Yes|B|2|');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // The call after the ask: the part's Next before Close.
    [Test]
    procedure OpenEdit_ValidateHost_AsksPart_ThenPartNext_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534G Validate Host";
        HostRow: Record "NB534A Host Row";
    begin
        Observer.Start();
        Initialize(30, 2, 1, 5);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.F2.SetValue('X');
        Observer.Observe('setvalue', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('partnext', Format(Host.Lines.Next()) + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('setvalue', '2|U(V);P2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('partnext', 'Yes|3|');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // The call before the ask: the part's Next before the value is typed.
    [Test]
    procedure OpenEdit_ValidateHost_PartNext_ThenAskPart_ThenClose()
    var
        Walker: Codeunit "NB534A Walker";
        Host: TestPage "NB534G Validate Host";
        HostRow: Record "NB534A Host Row";
    begin
        Observer.Start();
        Initialize(30, 2, 1, 5);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Observer.Observe('partnext', Format(Host.Lines.Next()) + '|' + Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.F2.SetValue('X');
        Observer.Observe('setvalue', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('partnext', 'Yes|3|');
        Observer.Expect('setvalue', '3|U(V);');
        Observer.Expect('close', '');
        Observer.Verify();
    end;
}
