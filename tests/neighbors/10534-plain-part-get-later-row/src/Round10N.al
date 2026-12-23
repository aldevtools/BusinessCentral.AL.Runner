// The neighbors of the cells of probe PR 2239 (Round10Positions.al, Round10Sequences.al, Round10Edges.al): the shapes one fact away from
// each gate round 10 added or widened. A test here expects what the head reads when the one fact differs (the open as the cells'
// open, then main's path for the call); a test whose result changes with the gate is a cell, not a neighbor.

// A ListPlus host whose Note's OnValidate logs H, over the moving part of the sequences cells.
page 70930 "NB534R Host Log Host"
{
    PageType = ListPlus;
    SourceTable = "NB534S Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            field(Note; Rec.Note)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    Walker.Add('H');
                end;
            }
            part(Lines; "NB534S Moving Part") { ApplicationArea = All; }
        }
    }

    var
        Walker: Codeunit "NB534S Walker";
}

// A part whose Note's OnValidate logs two entries.
page 70931 "NB534R Two Log Part"
{
    PageType = ListPart;
    SourceTable = "NB534P Seq Row";
    SourceTableTemporary = true;
    Editable = true;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; Editable = false; }
                field(Note; Rec.Note)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Walker.Add('V' + Format(Rec."No."));
                        Walker.Add('W');
                    end;
                }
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
        Walker: Codeunit "NB534P Walker";
}

page 70932 "NB534R Two Log Host"
{
    PageType = ListPlus;
    SourceTable = "NB534P Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534R Two Log Part") { ApplicationArea = All; }
        }
    }
}

// A part whose Note's OnValidate calls CurrPage.Update(true).
page 70933 "NB534R Part Update Part"
{
    PageType = ListPart;
    SourceTable = "NB534P Seq Row";
    SourceTableTemporary = true;
    Editable = true;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; Editable = false; }
                field(Note; Rec.Note)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Update(true);
                    end;
                }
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
        Walker: Codeunit "NB534P Walker";
}

page 70934 "NB534R Part Update Host"
{
    PageType = ListPlus;
    SourceTable = "NB534P Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534R Part Update Part") { ApplicationArea = All; }
        }
    }
}

// A host whose Note's OnValidate logs and then calls CurrPage.Update(true).
page 70935 "NB534R Log Update Host"
{
    PageType = ListPlus;
    SourceTable = "NB534S Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            field(Note; Rec.Note)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    Walker.Add('H');
                    CurrPage.Update(true);
                end;
            }
            part(Lines; "NB534S Moving Part") { ApplicationArea = All; }
        }
    }

    var
        Walker: Codeunit "NB534S Walker";
}

// The stored linked part under a host whose Note's OnValidate calls CurrPage.Update(false).
page 70936 "NB534R Linked UpdFalse Host"
{
    PageType = ListPlus;
    SourceTable = "NB534S Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            field(Note; Rec.Note)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    CurrPage.Update(false);
                end;
            }
            part(Lines; "NB534S Linked Part") { ApplicationArea = All; SubPageLink = Code = field(Code); }
        }
    }
}

// A host with actions that log A and call CurrPage.Update(false) then (true), and (false) three times.
page 70937 "NB534R Updates Host"
{
    PageType = ListPlus;
    SourceTable = "NB534S Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534S Moving Part") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(UpdFalseTrue)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Walker: Codeunit "NB534S Walker";
                begin
                    Walker.Add('A');
                    CurrPage.Update(false);
                    CurrPage.Update(true);
                end;
            }
            action(UpdThree)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Walker: Codeunit "NB534S Walker";
                begin
                    Walker.Add('A');
                    CurrPage.Update(false);
                    CurrPage.Update(false);
                    CurrPage.Update(false);
                end;
            }
            action(AskTwice)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Walker: Codeunit "NB534S Walker";
                begin
                    Walker.Add('A');
                    CurrPage.Lines.Page.Ask('Y', false);
                    CurrPage.Lines.Page.Ask('Z', false);
                end;
            }
        }
    }
}

// A part whose OnOpenPage gets row Target (1) of its rows without a find; the host sets its order.
page 70938 "NB534R Get Part"
{
    PageType = ListPart;
    SourceTable = "NB534X Seq Row";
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
        Walker.Seen(Rec, 'S');
        Walker.Fill(Rec);
        Walker.Seen(Rec, 'E');
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Add('P' + Format(Rec."No."));
    end;

    var
        Walker: Codeunit "NB534X Walker";

    procedure SetOrder()
    begin
        Walker.ApplyHostOrder(Rec);
    end;
}

page 70939 "NB534R Get Order Host"
{
    PageType = ListPlus;
    SourceTable = "NB534X Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534R Get Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.SetOrder();
    end;
}

// A part whose OnOpenPage finds the first row as the cells' part does and then logs Z; the host sets its order.
page 70940 "NB534R Find Log Part"
{
    PageType = ListPart;
    SourceTable = "NB534X Seq Row";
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
        Walker.FillAndFind(Rec);
        Walker.Add('Z');
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Add('P' + Format(Rec."No."));
    end;

    var
        Walker: Codeunit "NB534X Walker";

    procedure SetOrder()
    begin
        Walker.ApplyHostOrder(Rec);
    end;
}

page 70941 "NB534R Find Log Host"
{
    PageType = ListPlus;
    SourceTable = "NB534X Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534R Find Log Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.SetOrder();
    end;
}

codeunit 70960 "NB534R Flip Tests"
{
    Subtype = Test;

    var
        Observer: Codeunit "Probe Observer";
        WalkerS: Codeunit "NB534S Walker";
        WalkerP: Codeunit "NB534P Walker";
        WalkerX: Codeunit "NB534X Walker";

    // NB534S objects: host rows A, B and C; lines 1 to Rows of A; rows 1 to Rows, the part's OnOpenPage gets row Target.
    local procedure InitializeS(Rows: Integer; Target: Integer)
    var
        HostRow: Record "NB534S Host Row";
        Line: Record "NB534S Line";
        No: Integer;
    begin
        CleanupS();
        HostRow.Code := 'A';
        HostRow.Insert();
        HostRow.Code := 'B';
        HostRow.Insert();
        HostRow.Code := 'C';
        HostRow.Insert();
        for No := 1 to Rows do begin
            Line.Code := 'A';
            Line."No." := No;
            Line.Insert();
        end;
        WalkerS.Setup(Rows, Target);
        WalkerS.Take();
    end;

    local procedure CleanupS()
    var
        HostRow: Record "NB534S Host Row";
        Line: Record "NB534S Line";
    begin
        HostRow.DeleteAll();
        Line.DeleteAll();
    end;

    // NB534P objects: host rows A, B and C; rows 1 to Rows, the part's OnOpenPage gets row Target.
    local procedure InitializeP(Rows: Integer; Target: Integer)
    var
        HostRow: Record "NB534P Host Row";
    begin
        CleanupP();
        HostRow.Code := 'A';
        HostRow.Insert();
        HostRow.Code := 'B';
        HostRow.Insert();
        HostRow.Code := 'C';
        HostRow.Insert();
        WalkerP.Setup(Rows, Target);
        WalkerP.Take();
    end;

    // NB534P objects with stored lines: A has LinesA lines (11 up), B has LinesB lines (21 up); the part's OnOpenPage gets line 10 + Target of A.
    local procedure InitializeLinked(LinesA: Integer; LinesB: Integer; Target: Integer)
    var
        HostRow: Record "NB534P Host Row";
        Line: Record "NB534P Line";
        No: Integer;
    begin
        CleanupP();
        HostRow.Code := 'A';
        HostRow.Insert();
        HostRow.Code := 'B';
        HostRow.Insert();
        HostRow.Code := 'C';
        HostRow.Insert();
        for No := 1 to LinesA do begin
            Line.Code := 'A';
            Line."No." := 10 + No;
            Line.Insert();
        end;
        for No := 1 to LinesB do begin
            Line.Code := 'B';
            Line."No." := 20 + No;
            Line.Insert();
        end;
        WalkerP.Setup(LinesA, Target);
        WalkerP.Take();
    end;

    local procedure CleanupP()
    var
        HostRow: Record "NB534P Host Row";
        Line: Record "NB534P Line";
    begin
        HostRow.DeleteAll();
        Line.DeleteAll();
    end;

    local procedure InitializeX(Rows: Integer; Target: Integer; Mode: Integer)
    var
        HostRow: Record "NB534X Host Row";
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        HostRow.Code := 'B';
        HostRow.Insert();
        HostRow.Code := 'C';
        HostRow.Insert();
        WalkerX.Setup(Rows, Target, Mode);
        WalkerX.Take();
    end;

    local procedure CleanupX()
    var
        HostRow: Record "NB534X Host Row";
    begin
        HostRow.DeleteAll();
    end;

    // The part's Note typed on the moving host of the positions cells at (30, 2): the logging OnValidate on a window with rows unread below it.
    [Test]
    procedure OpenEdit_N30R2_PartField_ValidatedWrite_Logs()
    var
        Host: TestPage "NB534P Moving Host";
    begin
        InitializeP(30, 2);
        Host.OpenEdit();
        Host.Close();
        WalkerP.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + WalkerP.Take());
        Host.Lines.Note.SetValue('X');
        Observer.Observe('call', Host.Lines."No.".Value() + '|' + WalkerP.Take());
        Host.Close();
        Observer.Observe('close', WalkerP.Take());
        CleanupP();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('call', '2|P2;V2;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // The host's own field logs (the part's field is not typed): not a write of the part.
    [Test]
    procedure OpenEdit_N10R2_HostField_ValidatedWrite_Logs()
    var
        Host: TestPage "NB534R Host Log Host";
    begin
        InitializeS(10, 2);
        Host.OpenEdit();
        Host.Close();
        WalkerS.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Host.Note.SetValue('X');
        Observer.Observe('call', Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Host.Close();
        Observer.Observe('close', WalkerS.Take());
        CleanupS();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P2;P1;');
        Observer.Expect('call', 'A|2|H;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // The part's OnValidate logs two entries.
    [Test]
    procedure OpenEdit_N10R2_PartField_ValidatedWrite_TwoLogs()
    var
        Host: TestPage "NB534R Two Log Host";
    begin
        InitializeP(10, 2);
        Host.OpenEdit();
        Host.Close();
        WalkerP.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + WalkerP.Take());
        Host.Lines.Note.SetValue('X');
        Observer.Observe('call', Host.Lines."No.".Value() + '|' + WalkerP.Take());
        Host.Close();
        Observer.Observe('close', WalkerP.Take());
        CleanupP();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P2;P1;');
        Observer.Expect('call', '2|V2;W;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // The host's OnValidate logs before it calls CurrPage.Update(true): not the cells' body.
    [Test]
    procedure OpenEdit_N10R2_HostNoteValidate_LogThenUpdateTrue()
    var
        Host: TestPage "NB534R Log Update Host";
    begin
        InitializeS(10, 2);
        Host.OpenEdit();
        Host.Close();
        WalkerS.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Host.Note.SetValue('X');
        Observer.Observe('setvalue', Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Host.Close();
        Observer.Observe('close', WalkerS.Take());
        CleanupS();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P2;P1;');
        Observer.Expect('setvalue', 'A|1|H;P1;P2;P3;P4;P5;P6;P7;P8;P9;P10;P1;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // The stored linked part, the host's OnValidate calls CurrPage.Update(false) (the cell calls Update(true)).
    [Test]
    procedure OpenEdit_LinkedStoredPart_N10R2_HostNoteValidateUpdateFalse()
    var
        Host: TestPage "NB534R Linked UpdFalse Host";
    begin
        InitializeS(10, 2);
        Host.OpenEdit();
        Host.Close();
        WalkerS.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Host.Note.SetValue('X');
        Observer.Observe('setvalue', Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Host.Close();
        Observer.Observe('close', WalkerS.Take());
        CleanupS();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P2;P1;');
        Observer.Expect('setvalue', 'A|1|P1;P2;P3;P4;P5;P6;P7;P8;P9;P10;P1;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // The part's Next before the host's value is typed (the cells typed it as the first call).
    [Test]
    procedure OpenEdit_N10R2_PartNext_HostNoteValidateUpdateTrue()
    var
        Host: TestPage "NB534S Moving Update Host";
    begin
        InitializeS(10, 2);
        Host.OpenEdit();
        Host.Close();
        WalkerS.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Observer.Observe('partnext', Format(Host.Lines.Next()) + '|' + Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Host.Note.SetValue('X');
        Observer.Observe('setvalue', Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Host.Close();
        Observer.Observe('close', WalkerS.Take());
        CleanupS();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P2;P1;');
        Observer.Expect('partnext', 'Yes|3|');
        Observer.Expect('setvalue', 'A|3|P3;P3;P4;P5;P6;P7;P8;P9;P10;P3;P2;P1;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // The host's value typed at 30 rows (the cells typed it at 10).
    [Test]
    procedure OpenEdit_N30R2_HostNoteValidateUpdateTrue()
    var
        Host: TestPage "NB534S Moving Update Host";
    begin
        InitializeS(30, 2);
        Host.OpenEdit();
        Host.Close();
        WalkerS.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Host.Note.SetValue('X');
        Observer.Observe('setvalue', Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Host.Close();
        Observer.Observe('close', WalkerS.Take());
        CleanupS();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('setvalue', 'A|2|P2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('close', 'P2;');
        Observer.Verify();
    end;

    // The action calls CurrPage.Update(false) and then (true) (the cells call it twice with false).
    [Test]
    procedure OpenEdit_N10R2_HostAction_UpdateFalseThenTrue()
    var
        Host: TestPage "NB534R Updates Host";
    begin
        InitializeS(10, 2);
        Host.OpenEdit();
        Host.Close();
        WalkerS.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Host.UpdFalseTrue.Invoke();
        Observer.Observe('action', Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Host.Close();
        Observer.Observe('close', WalkerS.Take());
        CleanupS();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P2;P1;');
        Observer.Expect('action', 'A|1|A;P1;P2;P3;P4;P5;P6;P7;P8;P9;P10;P1;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // The action calls CurrPage.Update(false) three times (the cells call it twice).
    [Test]
    procedure OpenEdit_N10R2_HostAction_UpdateFalseThrice()
    var
        Host: TestPage "NB534R Updates Host";
    begin
        InitializeS(10, 2);
        Host.OpenEdit();
        Host.Close();
        WalkerS.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Host.UpdThree.Invoke();
        Observer.Observe('action', Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Host.Close();
        Observer.Observe('close', WalkerS.Take());
        CleanupS();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P2;P1;');
        Observer.Expect('action', 'A|1|A;P1;P2;P3;P4;P5;P6;P7;P8;P9;P10;P1;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // The asking host's action with CurrPage.Update(true) at 10 rows (the cells made it at 30).
    [Test]
    procedure OpenEdit_AskHost_N10R2_Action_UpdateTrue()
    var
        Host: TestPage "NB534S Ask Host";
    begin
        InitializeS(10, 2);
        Host.OpenEdit();
        Host.Close();
        WalkerS.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Host.UpdTrue.Invoke();
        Observer.Observe('action', Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Host.Close();
        Observer.Observe('close', WalkerS.Take());
        CleanupS();
        Observer.Expect('open', '2|O2;U(G);P2;P3;P4;P5;P6;P7;P8;P9;P10;P2;P1;P2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P2;P1;');
        Observer.Expect('action', 'A|2|P2;U(G);A;U(G);P2;U(G);P2;P3;P4;P5;P6;P7;P8;P9;P10;P2;P1;');
        Observer.Expect('close', 'P2;');
        Observer.Verify();
    end;

    // The action asks the part twice (the cell asks once): the control slot of the pinned body takes no longer body.
    [Test]
    procedure OpenEdit_N30R2_HostAction_AsksTwice()
    var
        Host: TestPage "NB534R Updates Host";
    begin
        InitializeS(30, 2);
        Host.OpenEdit();
        Host.Close();
        WalkerS.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Host.AskTwice.Invoke();
        Observer.Observe('action', Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Host.Close();
        Observer.Observe('close', WalkerS.Take());
        CleanupS();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('action', 'A|1|A;U(Y);U(Z);P1;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P1;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // The part's Previous, then the host's Next (the cells: the part's Next).
    [Test]
    procedure OpenEdit_PlainHost_PartPreviousHostNext()
    var
        Host: TestPage "NB534S Plain Host";
    begin
        InitializeS(30, 2);
        Host.OpenEdit();
        Host.Close();
        WalkerS.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Observer.Observe('partprevious', Format(Host.Lines.Previous()) + '|' + Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Observer.Observe('hostnext', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Host.Close();
        Observer.Observe('close', WalkerS.Take());
        CleanupS();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('partprevious', 'Yes|1|');
        Observer.Expect('hostnext', 'Yes|B|1|');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // The part's Next twice, then the host's Next.
    [Test]
    procedure OpenEdit_PlainHost_PartNextTwiceHostNext()
    var
        Host: TestPage "NB534S Plain Host";
    begin
        InitializeS(30, 2);
        Host.OpenEdit();
        Host.Close();
        WalkerS.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Observer.Observe('partnext1', Format(Host.Lines.Next()) + '|' + Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Observer.Observe('partnext2', Format(Host.Lines.Next()) + '|' + Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Observer.Observe('hostnext', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Host.Close();
        Observer.Observe('close', WalkerS.Take());
        CleanupS();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('partnext1', 'Yes|3|');
        Observer.Expect('partnext2', 'Yes|4|');
        Observer.Expect('hostnext', 'Yes|B|4|');
        Observer.Expect('close', 'P4;');
        Observer.Verify();
    end;

    // The part's Next, then the host's Next twice.
    [Test]
    procedure OpenEdit_PlainHost_PartNextHostNextTwice()
    var
        Host: TestPage "NB534S Plain Host";
    begin
        InitializeS(30, 2);
        Host.OpenEdit();
        Host.Close();
        WalkerS.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Observer.Observe('partnext', Format(Host.Lines.Next()) + '|' + Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Observer.Observe('hostnext1', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Observer.Observe('hostnext2', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Host.Close();
        Observer.Observe('close', WalkerS.Take());
        CleanupS();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('partnext', 'Yes|3|');
        Observer.Expect('hostnext1', 'Yes|B|3|');
        Observer.Expect('hostnext2', 'Yes|C|3|');
        Observer.Expect('close', 'P3;');
        Observer.Verify();
    end;

    // The host's Next, then the part's Next, then the host's Next.
    [Test]
    procedure OpenEdit_PlainHost_HostNextPartNextHostNext()
    var
        Host: TestPage "NB534S Plain Host";
    begin
        InitializeS(30, 2);
        Host.OpenEdit();
        Host.Close();
        WalkerS.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Observer.Observe('hostnext1', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Observer.Observe('partnext', Format(Host.Lines.Next()) + '|' + Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Observer.Observe('hostnext2', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Host.Close();
        Observer.Observe('close', WalkerS.Take());
        CleanupS();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('hostnext1', 'Yes|B|2|');
        Observer.Expect('partnext', 'Yes|3|');
        Observer.Expect('hostnext2', 'Yes|C|3|');
        Observer.Expect('close', 'P3;');
        Observer.Verify();
    end;

    // The part's Next, then the host's Last (the cells: the host's Next).
    [Test]
    procedure OpenEdit_PlainHost_PartNextHostLast()
    var
        Host: TestPage "NB534S Plain Host";
    begin
        InitializeS(30, 2);
        Host.OpenEdit();
        Host.Close();
        WalkerS.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Observer.Observe('partnext', Format(Host.Lines.Next()) + '|' + Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Observer.Observe('hostlast', Format(Host.Last()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Host.Close();
        Observer.Observe('close', WalkerS.Take());
        CleanupS();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('partnext', 'Yes|3|');
        Observer.Expect('hostlast', 'Yes|C|3|');
        Observer.Expect('close', 'P3;');
        Observer.Verify();
    end;

    // The asking host: the part's Previous, then the host's Next.
    [Test]
    procedure OpenEdit_AskHost_PartPreviousHostNext()
    var
        Host: TestPage "NB534S Ask Host";
    begin
        InitializeS(30, 2);
        Host.OpenEdit();
        Host.Close();
        WalkerS.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Observer.Observe('partprevious', Format(Host.Lines.Previous()) + '|' + Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Observer.Observe('hostnext', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Host.Close();
        Observer.Observe('close', WalkerS.Take());
        CleanupS();
        Observer.Expect('open', '2|O2;U(G);P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;P2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('partprevious', 'Yes|1|');
        Observer.Expect('hostnext', 'Yes|B|1|U(G);P1;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P1;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // The asking host: the part's Next twice, then the host's Next.
    [Test]
    procedure OpenEdit_AskHost_PartNextTwiceHostNext()
    var
        Host: TestPage "NB534S Ask Host";
    begin
        InitializeS(30, 2);
        Host.OpenEdit();
        Host.Close();
        WalkerS.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Observer.Observe('partnext1', Format(Host.Lines.Next()) + '|' + Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Observer.Observe('partnext2', Format(Host.Lines.Next()) + '|' + Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Observer.Observe('hostnext', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + WalkerS.Take());
        Host.Close();
        Observer.Observe('close', WalkerS.Take());
        CleanupS();
        Observer.Expect('open', '2|O2;U(G);P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;P2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P2;P1;');
        Observer.Expect('partnext1', 'Yes|3|');
        Observer.Expect('partnext2', 'Yes|4|');
        Observer.Expect('hostnext', 'Yes|B|4|U(G);P4;P4;P5;P6;P7;P8;P9;P10;P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P22;P23;P4;P3;P2;P1;');
        Observer.Expect('close', 'P4;');
        Observer.Verify();
    end;

    // The stored linked part over 25 lines (more than a window) on the asking host: the host's Next, then its Previous.
    [Test]
    procedure OpenEdit_LinkedAsk_Lines25_Part2_NextThenPrevious()
    var
        Host: TestPage "NB534P Linked Host";
    begin
        InitializeLinked(25, 25, 2);
        Host.OpenEdit();
        Host.Close();
        WalkerP.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + WalkerP.Take());
        Observer.Observe('hostnext', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + WalkerP.Take());
        Observer.Observe('hostprevious', Format(Host.Previous()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + WalkerP.Take());
        Host.Close();
        Observer.Observe('close', WalkerP.Take());
        CleanupP();
        Observer.Expect('open', '12|O12;U(G);P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P22;P23;P24;P25;P26;P27;P28;P29;P30;P31;P12;P11;P12;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P22;P23;P24;P25;P26;P27;P28;P29;P30;P31;P12;P11;');
        Observer.Expect('hostnext', 'Yes|B|21|U(G);P21;P22;P23;P24;P25;P26;P27;P28;P29;P30;P31;P32;P33;P34;P35;P36;P37;P38;P39;P40;P21;');
        Observer.Expect('hostprevious', 'Yes|A|11|U(G);P11;P12;P13;P14;P15;P16;P17;P18;P19;P20;P21;P22;P23;P24;P25;P26;P27;P28;P29;P30;P11;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // The stored linked part: 8 lines of A and 5 lines of B (the cells held as many lines in both).
    [Test]
    procedure OpenEdit_LinkedAsk_LinesA8B5_Part2_NextThenPrevious()
    var
        Host: TestPage "NB534P Linked Host";
    begin
        InitializeLinked(8, 5, 2);
        Host.OpenEdit();
        Host.Close();
        WalkerP.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + WalkerP.Take());
        Observer.Observe('hostnext', Format(Host.Next()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + WalkerP.Take());
        Observer.Observe('hostprevious', Format(Host.Previous()) + '|' + Host.Code.Value() + '|' + Host.Lines."No.".Value() + '|' + WalkerP.Take());
        Host.Close();
        Observer.Observe('close', WalkerP.Take());
        CleanupP();
        Observer.Expect('open', '12|O12;U(G);P12;P13;P14;P15;P16;P17;P18;P12;P11;P12;P12;P13;P14;P15;P16;P17;P18;P12;P11;');
        Observer.Expect('hostnext', 'Yes|B|21|U(G);P21;P22;P23;P24;P25;P21;');
        Observer.Expect('hostprevious', 'Yes|A|11|U(G);P11;P12;P13;P14;P15;P16;P17;P18;P11;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // The part's OnOpenPage gets row 1 without a find after the host set Seq descending (the cells find it).
    [Test]
    procedure OpenEdit_HostSeqDesc_PartGetFirst()
    var
        Host: TestPage "NB534R Get Order Host";
    begin
        InitializeX(7, 1, 0);
        Host.OpenEdit();
        Host.Close();
        WalkerX.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + WalkerX.Take());
        Host.Close();
        Observer.Observe('close', WalkerX.Take());
        CleanupX();
        Observer.Expect('open', '1|K;S(No.,Yes);O1;E(No.,Yes);P1;P2;P3;P4;P5;P6;P7;P1;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // The part's OnOpenPage finds the first row as the cells' part does and logs one entry more.
    [Test]
    procedure OpenEdit_HostSeqDesc_PartFindFirstThenLog()
    var
        Host: TestPage "NB534R Find Log Host";
    begin
        InitializeX(7, 0, 1);
        Host.OpenEdit();
        Host.Close();
        WalkerX.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + WalkerX.Take());
        Host.Close();
        Observer.Observe('close', WalkerX.Take());
        CleanupX();
        Observer.Expect('open', '1|K;S(No.,Yes);O1;E(No.,Yes);Z;P1;P2;P3;P4;P5;P6;P7;P1;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // The part's own field calls CurrPage.Update(true) (the host's did in the cells).
    [Test]
    procedure OpenEdit_N10R2_PartField_ValidateUpdateTrue()
    var
        Host: TestPage "NB534R Part Update Host";
    begin
        InitializeP(10, 2);
        Host.OpenEdit();
        Host.Close();
        WalkerP.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + WalkerP.Take());
        Host.Lines.Note.SetValue('X');
        Observer.Observe('call', Host.Lines."No.".Value() + '|' + WalkerP.Take());
        Host.Close();
        Observer.Observe('close', WalkerP.Take());
        CleanupP();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P2;P1;');
        Observer.Expect('call', '2|');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    // The part's logging write on row 5 of 10, no cell (they measured row 2 of 10 and row 25 of 60): it reads on the window state as they do (review of runner PR 10543, round 10, HIGH 1).
    [Test]
    procedure OpenEdit_N10R5_PartField_ValidatedWrite_Logs()
    var
        Host: TestPage "NB534P Moving Host";
    begin
        InitializeP(10, 5);
        Host.OpenEdit();
        Host.Close();
        WalkerP.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + WalkerP.Take());
        Host.Lines.Note.SetValue('X');
        Observer.Observe('call', Host.Lines."No.".Value() + '|' + WalkerP.Take());
        Host.Close();
        Observer.Observe('close', WalkerP.Take());
        CleanupP();
        Observer.Expect('open', '5|O5;P5;P6;P7;P8;P9;P10;P5;P4;P3;P2;P1;');
        Observer.Expect('call', '5|P5;V5;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;
}
