// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/testpage/testpage-first-method
// Scope: in-scope
// Fixtures used: Assert (60021); own objects: tables 52611..52613, codeunits 52610 and 52612, pages 52610, 52611 and 52614..52625
// local object: the pages' own triggers, field OnValidate, actions, filters and page properties are under test
// Objects of "BLPR Tests" (BlankRowRouteTests.al) and "BLPR Log Tests" (BlankRowRouteLogTests.al).
table 52611 "BLPR Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 52612 "BLPR Sub Row"
{
    DataClassification = SystemMetadata;

    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 52613 "BLPR Row B"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Grp; Integer) { }
        field(3; Cd; Code[10]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 52610 "BLPR Log"
{
    SingleInstance = true;

    var
        Trail: Text;

    procedure Fill(var R: Record "BLPR Row")
    var
        I: Integer;
    begin
        for I := 1 to 3 do begin
            R.Init();
            R.Id := I;
            R.Name := 'r' + Format(I);
            R.Insert();
        end;
    end;

    procedure Reset()
    begin
        Trail := '';
    end;

    procedure Add(Step: Text)
    begin
        if Trail <> '' then
            Trail += ' ';
        Trail += Step;
    end;

    procedure Get(): Text
    begin
        exit(Trail);
    end;
}

// Mode 1: three rows inside the filter (Grp 1, Cd 'A'); 2: all three outside (Grp 2, Cd 'B'); 3: only the first outside.
codeunit 52612 "BLPR Fill B"
{
    procedure Fill(var R: Record "BLPR Row B"; Mode: Integer)
    var
        Last: Record "BLPR Row B";
        Base: Integer;
        I: Integer;
    begin
        if Last.FindLast() then
            Base := Last.Id;
        for I := 1 to 3 do begin
            R.Init();
            R.Id := Base + I;
            R.Grp := 1;
            R.Cd := 'A';
            if (Mode = 2) or ((Mode = 3) and (I = 1)) then begin
                R.Grp := 2;
                R.Cd := 'B';
            end;
            R.Insert();
        end;
    end;
}

page 52610 "BLPR Ws"
{
    PageType = Worksheet;
    InsertAllowed = false;
    SourceTable = "BLPR Row";

    layout
    {
        area(Content)
        {
            group(Head)
            {
                field(Hdr; Hdr)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        L.Fill(Rec);
                        if Rec.FindFirst() then;
                    end;
                }
            }
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    L.Fill(Rec);
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        L.Add('G' + Format(Rec.Id));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        L.Add('C' + Format(Rec.Id));
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        L.Add('N' + Format(Rec.Id));
    end;

    var
        L: Codeunit "BLPR Log";
        Hdr: Text[10];
}

page 52611 "BLPR Find Ws"
{
    PageType = Worksheet;
    InsertAllowed = false;
    SourceTable = "BLPR Row";

    layout
    {
        area(Content)
        {
            group(Head)
            {
                field(Hdr; Hdr)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        L.Fill(Rec);
                        if Rec.FindFirst() then;
                    end;
                }
            }
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    L.Fill(Rec);
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        L.Add('G' + Format(Rec.Id));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        L.Add('C' + Format(Rec.Id));
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        L.Add('N' + Format(Rec.Id));
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Found: Boolean;
    begin
        Found := Rec.Find(Which);
        L.Add('F' + Which + Format(Found));
        exit(Found);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        L.Add('X' + Format(Steps) + '>' + Format(Moved));
        exit(Moved);
    end;

    var
        L: Codeunit "BLPR Log";
        Hdr: Text[10];
}

page 52614 "BLPR Target"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(Z; Z) { ApplicationArea = All; }
        }
    }

    var
        Z: Text[10];
}

page 52615 "BLPR Part"
{
    PageType = ListPart;
    InsertAllowed = false;
    SourceTable = "BLPR Sub Row";

    layout
    {
        area(Content)
        {
                field(PHdr; PHdr)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        L.Fill(R);
                    end;
                }
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PFill)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    L.Fill(R);
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        L.Add('g' + Format(Rec.Id));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        L.Add('c' + Format(Rec.Id));
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        L.Add('n' + Format(Rec.Id));
    end;

    var
        L: Codeunit "BLPR Log";
        R: Record "BLPR Row";
        PHdr: Text[10];
}

page 52616 "BLPR Host"
{
    PageType = Worksheet;
    InsertAllowed = false;
    SourceTable = "BLPR Row";

    layout
    {
        area(Content)
        {
            group(Head)
            {
                field(Hdr; Hdr)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        L.Fill(Rec);
                        if Rec.FindFirst() then;
                    end;
                }
                field(Err; Err)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Error('bad');
                    end;
                }
            }
            part(Sub; "BLPR Part") { ApplicationArea = All; }
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    L.Fill(Rec);
                end;
            }
            action(Idle)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
            action(ErrAct)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Error('bad');
                end;
            }
            action(RunObj)
            {
                ApplicationArea = All;
                RunObject = page "BLPR Target";
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        L.Add('G' + Format(Rec.Id));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        L.Add('C' + Format(Rec.Id));
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        L.Add('N' + Format(Rec.Id));
    end;

    var
        L: Codeunit "BLPR Log";
        Hdr: Text[10];
        Err: Text[10];
}

page 52617 "BLPR Insert Ws"
{
    PageType = Worksheet;
    InsertAllowed = true;
    SourceTable = "BLPR Row";

    layout
    {
        area(Content)
        {
            group(Head)
            {
                field(Hdr; Hdr)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        L.Fill(Rec);
                        if Rec.FindFirst() then;
                    end;
                }
                field(Err; Err)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Error('bad');
                    end;
                }
            }
            repeater(Rows)
            {
                Editable = false;

                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    L.Fill(Rec);
                end;
            }
            action(Idle)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
            action(ErrAct)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Error('bad');
                end;
            }
            action(RunObj)
            {
                ApplicationArea = All;
                RunObject = page "BLPR Target";
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        L.Add('G' + Format(Rec.Id));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        L.Add('C' + Format(Rec.Id));
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        L.Add('N' + Format(Rec.Id));
    end;

    var
        L: Codeunit "BLPR Log";
        Hdr: Text[10];
        Err: Text[10];
}

page 52618 "BLPR Temp Ws"
{
    PageType = Worksheet;
    InsertAllowed = false;
    SourceTableTemporary = true;
    SourceTable = "BLPR Row";

    layout
    {
        area(Content)
        {
            group(Head)
            {
                field(Hdr; Hdr)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        L.Fill(Rec);
                        if Rec.FindFirst() then;
                    end;
                }
                field(Err; Err)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Error('bad');
                    end;
                }
            }
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    L.Fill(Rec);
                end;
            }
            action(Idle)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
            action(ErrAct)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Error('bad');
                end;
            }
            action(RunObj)
            {
                ApplicationArea = All;
                RunObject = page "BLPR Target";
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        L.Add('G' + Format(Rec.Id));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        L.Add('C' + Format(Rec.Id));
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        L.Add('N' + Format(Rec.Id));
    end;

    var
        L: Codeunit "BLPR Log";
        Hdr: Text[10];
        Err: Text[10];
}

page 52619 "BLPR Insert Temp Ws"
{
    PageType = Worksheet;
    InsertAllowed = true;
    SourceTableTemporary = true;
    SourceTable = "BLPR Row";

    layout
    {
        area(Content)
        {
            group(Head)
            {
                field(Hdr; Hdr)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        L.Fill(Rec);
                        if Rec.FindFirst() then;
                    end;
                }
                field(Err; Err)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Error('bad');
                    end;
                }
            }
            repeater(Rows)
            {
                Editable = false;

                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    L.Fill(Rec);
                end;
            }
            action(Idle)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
            action(ErrAct)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Error('bad');
                end;
            }
            action(RunObj)
            {
                ApplicationArea = All;
                RunObject = page "BLPR Target";
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        L.Add('G' + Format(Rec.Id));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        L.Add('C' + Format(Rec.Id));
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        L.Add('N' + Format(Rec.Id));
    end;

    var
        L: Codeunit "BLPR Log";
        Hdr: Text[10];
        Err: Text[10];
}

page 52620 "BLPR Fail Ws"
{
    PageType = Worksheet;
    InsertAllowed = false;
    SourceTable = "BLPR Row";

    layout
    {
        area(Content)
        {
            group(Head)
            {
                field(Hdr; Hdr)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        L.Fill(Rec);
                        if Rec.FindFirst() then;
                    end;
                }
                field(Err; Err)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Error('bad');
                    end;
                }
            }
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    L.Fill(Rec);
                end;
            }
            action(Idle)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
            action(ErrAct)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Error('bad');
                end;
            }
            action(RunObj)
            {
                ApplicationArea = All;
                RunObject = page "BLPR Target";
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        L.Add('G' + Format(Rec.Id));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        L.Add('C' + Format(Rec.Id));
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        L.Add('N' + Format(Rec.Id));
    end;

    var
        L: Codeunit "BLPR Log";
        Hdr: Text[10];
        Err: Text[10];
}

page 52621 "BLPR Open Grp"
{
    PageType = Worksheet;
    InsertAllowed = false;
    SourceTable = "BLPR Row B";

    layout
    {
        area(Content)
        {
            group(Head)
            {
                field(Vin; Vin)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        B.Fill(Rec, 1);
                        if Rec.FindFirst() then;
                    end;
                }
                field(Vout; Vout)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        B.Fill(Rec, 2);
                        if Rec.FindFirst() then;
                    end;
                }
                field(Vmix; Vmix)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        B.Fill(Rec, 3);
                        if Rec.FindFirst() then;
                    end;
                }
                field(SetI; SetI)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.SetRange(Grp, 1);
                    end;
                }
                field(SetC; SetC)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.SetRange(Cd, 'A');
                    end;
                }
                field(SetFillI; SetFillI)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.SetRange(Grp, 1);
                        B.Fill(Rec, 3);
                        if Rec.FindFirst() then;
                    end;
                }
            }
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
                field(Cd; Rec.Cd) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Ain)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    B.Fill(Rec, 1);
                end;
            }
            action(Aout)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    B.Fill(Rec, 2);
                end;
            }
            action(Amix)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    B.Fill(Rec, 3);
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Grp, 1);
    end;

    trigger OnAfterGetRecord()
    begin
        L.Add('G' + Format(Rec.Id));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        L.Add('C' + Format(Rec.Id));
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        L.Add('N' + Format(Rec.Id));
    end;

    var
        L: Codeunit "BLPR Log";
        B: Codeunit "BLPR Fill B";
        Vin: Text[10];
        Vout: Text[10];
        Vmix: Text[10];
        SetI: Text[10];
        SetC: Text[10];
        SetFillI: Text[10];
}

page 52622 "BLPR Open Code"
{
    PageType = Worksheet;
    InsertAllowed = false;
    SourceTable = "BLPR Row B";

    layout
    {
        area(Content)
        {
            group(Head)
            {
                field(Vin; Vin)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        B.Fill(Rec, 1);
                        if Rec.FindFirst() then;
                    end;
                }
                field(Vout; Vout)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        B.Fill(Rec, 2);
                        if Rec.FindFirst() then;
                    end;
                }
                field(Vmix; Vmix)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        B.Fill(Rec, 3);
                        if Rec.FindFirst() then;
                    end;
                }
                field(SetI; SetI)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.SetRange(Grp, 1);
                    end;
                }
                field(SetC; SetC)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.SetRange(Cd, 'A');
                    end;
                }
                field(SetFillI; SetFillI)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.SetRange(Grp, 1);
                        B.Fill(Rec, 3);
                        if Rec.FindFirst() then;
                    end;
                }
            }
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
                field(Cd; Rec.Cd) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Ain)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    B.Fill(Rec, 1);
                end;
            }
            action(Aout)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    B.Fill(Rec, 2);
                end;
            }
            action(Amix)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    B.Fill(Rec, 3);
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Cd, 'A');
    end;

    trigger OnAfterGetRecord()
    begin
        L.Add('G' + Format(Rec.Id));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        L.Add('C' + Format(Rec.Id));
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        L.Add('N' + Format(Rec.Id));
    end;

    var
        L: Codeunit "BLPR Log";
        B: Codeunit "BLPR Fill B";
        Vin: Text[10];
        Vout: Text[10];
        Vmix: Text[10];
        SetI: Text[10];
        SetC: Text[10];
        SetFillI: Text[10];
}

page 52623 "BLPR View Grp"
{
    PageType = Worksheet;
    InsertAllowed = false;
    SourceTableView = where(Grp = const(1));
    SourceTable = "BLPR Row B";

    layout
    {
        area(Content)
        {
            group(Head)
            {
                field(Vin; Vin)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        B.Fill(Rec, 1);
                        if Rec.FindFirst() then;
                    end;
                }
                field(Vout; Vout)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        B.Fill(Rec, 2);
                        if Rec.FindFirst() then;
                    end;
                }
                field(Vmix; Vmix)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        B.Fill(Rec, 3);
                        if Rec.FindFirst() then;
                    end;
                }
                field(SetI; SetI)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.SetRange(Grp, 1);
                    end;
                }
                field(SetC; SetC)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.SetRange(Cd, 'A');
                    end;
                }
                field(SetFillI; SetFillI)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.SetRange(Grp, 1);
                        B.Fill(Rec, 3);
                        if Rec.FindFirst() then;
                    end;
                }
            }
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
                field(Cd; Rec.Cd) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Ain)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    B.Fill(Rec, 1);
                end;
            }
            action(Aout)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    B.Fill(Rec, 2);
                end;
            }
            action(Amix)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    B.Fill(Rec, 3);
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        L.Add('G' + Format(Rec.Id));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        L.Add('C' + Format(Rec.Id));
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        L.Add('N' + Format(Rec.Id));
    end;

    var
        L: Codeunit "BLPR Log";
        B: Codeunit "BLPR Fill B";
        Vin: Text[10];
        Vout: Text[10];
        Vmix: Text[10];
        SetI: Text[10];
        SetC: Text[10];
        SetFillI: Text[10];
}

page 52624 "BLPR View Code"
{
    PageType = Worksheet;
    InsertAllowed = false;
    SourceTableView = where(Cd = const('A'));
    SourceTable = "BLPR Row B";

    layout
    {
        area(Content)
        {
            group(Head)
            {
                field(Vin; Vin)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        B.Fill(Rec, 1);
                        if Rec.FindFirst() then;
                    end;
                }
                field(Vout; Vout)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        B.Fill(Rec, 2);
                        if Rec.FindFirst() then;
                    end;
                }
                field(Vmix; Vmix)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        B.Fill(Rec, 3);
                        if Rec.FindFirst() then;
                    end;
                }
                field(SetI; SetI)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.SetRange(Grp, 1);
                    end;
                }
                field(SetC; SetC)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.SetRange(Cd, 'A');
                    end;
                }
                field(SetFillI; SetFillI)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.SetRange(Grp, 1);
                        B.Fill(Rec, 3);
                        if Rec.FindFirst() then;
                    end;
                }
            }
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
                field(Cd; Rec.Cd) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Ain)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    B.Fill(Rec, 1);
                end;
            }
            action(Aout)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    B.Fill(Rec, 2);
                end;
            }
            action(Amix)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    B.Fill(Rec, 3);
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        L.Add('G' + Format(Rec.Id));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        L.Add('C' + Format(Rec.Id));
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        L.Add('N' + Format(Rec.Id));
    end;

    var
        L: Codeunit "BLPR Log";
        B: Codeunit "BLPR Fill B";
        Vin: Text[10];
        Vout: Text[10];
        Vmix: Text[10];
        SetI: Text[10];
        SetC: Text[10];
        SetFillI: Text[10];
}

page 52625 "BLPR Plain Ws"
{
    PageType = Worksheet;
    InsertAllowed = false;
    SourceTable = "BLPR Row B";

    layout
    {
        area(Content)
        {
            group(Head)
            {
                field(Vin; Vin)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        B.Fill(Rec, 1);
                        if Rec.FindFirst() then;
                    end;
                }
                field(Vout; Vout)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        B.Fill(Rec, 2);
                        if Rec.FindFirst() then;
                    end;
                }
                field(Vmix; Vmix)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        B.Fill(Rec, 3);
                        if Rec.FindFirst() then;
                    end;
                }
                field(SetI; SetI)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.SetRange(Grp, 1);
                    end;
                }
                field(SetC; SetC)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.SetRange(Cd, 'A');
                    end;
                }
                field(SetFillI; SetFillI)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.SetRange(Grp, 1);
                        B.Fill(Rec, 3);
                        if Rec.FindFirst() then;
                    end;
                }
            }
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
                field(Cd; Rec.Cd) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Ain)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    B.Fill(Rec, 1);
                end;
            }
            action(Aout)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    B.Fill(Rec, 2);
                end;
            }
            action(Amix)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    B.Fill(Rec, 3);
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        L.Add('G' + Format(Rec.Id));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        L.Add('C' + Format(Rec.Id));
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        L.Add('N' + Format(Rec.Id));
    end;

    var
        L: Codeunit "BLPR Log";
        B: Codeunit "BLPR Fill B";
        Vin: Text[10];
        Vout: Text[10];
        Vmix: Text[10];
        SetI: Text[10];
        SetC: Text[10];
        SetFillI: Text[10];
}
