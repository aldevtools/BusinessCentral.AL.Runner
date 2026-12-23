// The neighbors of the cells of probe PR 2248 (Round10bPartValidate.al): the part's OnValidate one fact away from the cells' body, and the
// cells' body in a window state the cells did not measure. Each expects what the head reads; none of these is a cell.

page 70974 "NB534W Update First Part"
{
    PageType = ListPart;
    SourceTable = "NB534V Seq Row";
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
                        Walker.Add('V' + Format(Rec."No."));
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
        Walker: Codeunit "NB534V Walker";
}

page 70975 "NB534W Update First Host"
{
    PageType = ListPlus;
    SourceTable = "NB534V Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534W Update First Part") { ApplicationArea = All; }
        }
    }
}

page 70976 "NB534W Log Update Part"
{
    PageType = ListPart;
    SourceTable = "NB534V Seq Row";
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
        Walker: Codeunit "NB534V Walker";
}

page 70977 "NB534W Log Update Host"
{
    PageType = ListPlus;
    SourceTable = "NB534V Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534W Log Update Part") { ApplicationArea = All; }
        }
    }
}

codeunit 70975 "NB534W Flip Tests"
{
    Subtype = Test;

    var
        Observer: Codeunit "Probe Observer";
        Walker: Codeunit "NB534V Walker";

    local procedure Initialize(Rows: Integer; Target: Integer; Mode: Integer)
    var
        HostRow: Record "NB534V Host Row";
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        HostRow.Code := 'B';
        HostRow.Insert();
        Walker.Setup(Rows, Target, Mode, false);
        Walker.Take();
    end;

    local procedure Cleanup()
    var
        HostRow: Record "NB534V Host Row";
    begin
        HostRow.DeleteAll();
    end;

    [Test]
    procedure OpenEdit_N10R2_UpdateBeforeLog()
    var
        Host: TestPage "NB534W Update First Host";
    begin
        Initialize(10, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Lines.Note.SetValue('X');
        Observer.Observe('call', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P2;P1;');
        Observer.Expect('call', '2|V2;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    [Test]
    procedure OpenEdit_N10R2_LogThenUpdateNoCase()
    var
        Host: TestPage "NB534W Log Update Host";
    begin
        Initialize(10, 2, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Lines.Note.SetValue('X');
        Observer.Observe('call', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '2|O2;P2;P3;P4;P5;P6;P7;P8;P9;P10;P2;P1;');
        Observer.Expect('call', '2|V2;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    [Test]
    procedure OpenEdit_N60R58_CellBody_UpdateTrue()
    var
        Host: TestPage "NB534V Host";
    begin
        Initialize(60, 58, 0);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Lines.Note.SetValue('X');
        Observer.Observe('call', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '58|O58;P58;P59;P60;P58;P57;P56;P55;P54;P53;P52;P51;P50;P49;P48;P47;P46;P45;P44;P43;P42;P41;P40;P39;P38;');
        Observer.Expect('call', '58|P58;V58;P58;P59;P60;P58;P57;P56;P55;P54;P53;P52;P51;P50;P49;P48;P47;P46;P45;P44;P43;P42;P41;P40;P39;P38;');
        Observer.Expect('close', 'P58;');
        Observer.Verify();
    end;

    [Test]
    procedure OpenEdit_N60R58_CellBody_UpdateFalse()
    var
        Host: TestPage "NB534V Host";
    begin
        Initialize(60, 58, 1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Lines.Note.SetValue('X');
        Observer.Observe('call', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '58|O58;P58;P59;P60;P58;P57;P56;P55;P54;P53;P52;P51;P50;P49;P48;P47;P46;P45;P44;P43;P42;P41;P40;P39;P38;');
        Observer.Expect('call', '58|P58;V58;P58;P59;P60;P58;P57;P56;P55;P54;P53;P52;P51;P50;P49;P48;P47;P46;P45;P44;P43;P42;P41;P40;P39;P38;');
        Observer.Expect('close', 'P58;');
        Observer.Verify();
    end;

    // The cells' logging OnValidate with Update(false) on row 5 of 10, no cell (probe PR 2248 measured rows 2 of 10 and 30, and 25 of 60): it reads on the window state as they do (review of runner PR 10543, round 10, HIGH 1).
    [Test]
    procedure OpenEdit_N10R5_CellBody_UpdateFalse()
    var
        Host: TestPage "NB534V Host";
    begin
        Initialize(10, 5, 1);
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Lines.Note.SetValue('X');
        Observer.Observe('call', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '5|O5;P5;P6;P7;P8;P9;P10;P5;P4;P3;P2;P1;');
        Observer.Expect('call', '5|P5;V5;P5;P6;P7;P8;P9;P10;P5;P4;P3;P2;P1;');
        Observer.Expect('close', 'P5;');
        Observer.Verify();
    end;
}
