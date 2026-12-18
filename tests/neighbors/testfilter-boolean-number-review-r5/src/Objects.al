table 52030 "R5 Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Flag; Boolean) { }
        field(3; Opt; Option) { OptionMembers = Quote,"Order",Invoice; }
        field(4; Num; Integer) { }
        field(5; Tag; Code[10]) { }
        field(6; Txt; Text[30]) { }
        field(7; Cnt; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("R5 Child" where(RowId = field(Id)));
        }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(Sec; Flag) { }
    }

    procedure Seed()
    var
        Child: Record "R5 Child";
    begin
        DeleteAll();
        Child.DeleteAll();
        AddRow(1, false, 'Alpha one');
        AddRow(2, true, 'Beta two');
        AddRow(3, false, 'Gamma');
        AddRow(4, true, 'Delta');
        Child.Id := 1; Child.RowId := 2; Child.Insert();
    end;

    local procedure AddRow(NewId: Integer; NewFlag: Boolean; NewTxt: Text[30])
    var
        Row: Record "R5 Row";
    begin
        Row.Id := NewId;
        Row.Flag := NewFlag;
        Row.Txt := NewTxt;
        Row.Insert();
    end;

    // The event raised from a table procedure called on Rec.
    procedure RaiseDelete()
    var
        Pub: Codeunit "R5 Pub";
    begin
        Pub.OnDeleteNext(Rec);
    end;

    procedure RaiseInsert()
    var
        Pub: Codeunit "R5 Pub";
    begin
        Pub.OnInsertRow(Rec);
    end;

    procedure RaiseRead()
    var
        Pub: Codeunit "R5 Pub";
    begin
        Pub.OnReadOnly(Rec);
    end;
}

table 52031 "R5 Child"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; RowId; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 52032 "R5 Pub"
{
    [IntegrationEvent(false, false)]
    procedure OnDeleteNext(var Row: Record "R5 Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnInsertRow(var Row: Record "R5 Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnReadOnly(var Row: Record "R5 Row")
    begin
    end;
}

codeunit 52033 "R5 Subs"
{
    // Deletes the row the filter would land on.
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"R5 Pub", 'OnDeleteNext', '', false, false)]
    local procedure DeleteNext(var Row: Record "R5 Row")
    var
        Other: Record "R5 Row";
    begin
        Other.Get(2);
        Other.Delete();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"R5 Pub", 'OnInsertRow', '', false, false)]
    local procedure InsertRow(var Row: Record "R5 Row")
    var
        Other: Record "R5 Row";
    begin
        Other.Id := 0;
        Other.Flag := true;
        Other.Insert();
    end;

    // Only reads.
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"R5 Pub", 'OnReadOnly', '', false, false)]
    local procedure ReadOnly(var Row: Record "R5 Row")
    var
        Other: Record "R5 Row";
    begin
        if Other.Count() = 0 then;
    end;
}

codeunit 52034 "R5 Runner"
{
    trigger OnRun()
    var
        Other: Record "R5 Row";
    begin
        Other.Get(2);
        Other.Delete();
    end;
}

page 52035 "R5 Card"
{
    PageType = Card;
    SourceTable = "R5 Row";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { }
                field(TxtCtl; Rec.Txt) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            // Event publishers called from the action.
            action(PubDeleteAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Pub.OnDeleteNext(Rec);
                end;
            }
            action(PubInsertAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Pub.OnInsertRow(Rec);
                end;
            }
            action(PubReadAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Pub.OnReadOnly(Rec);
                end;
            }
            // The same, raised from a table procedure called on Rec.
            action(TablePubDeleteAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.RaiseDelete();
                end;
            }
            action(TablePubInsertAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.RaiseInsert();
                end;
            }
            action(TablePubReadAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.RaiseRead();
                end;
            }
            // A codeunit that runs code through Codeunit.Run.
            action(RunCodeunitAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Codeunit.Run(Codeunit::"R5 Runner");
                end;
            }
            // Assigned fields: the cells assign Txt (Text) and Flag (Boolean), stored fields outside the key.
            action(AssignTxtAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.Txt := 'M';
                    Rec.Modify();
                end;
            }
            action(AssignKeyAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.Id := 3;
                end;
            }
            action(AssignKeyModifyAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.Id := 3;
                    Rec.Modify();
                end;
            }
            action(AssignOptionAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.Opt := Rec.Opt::Invoice;
                    Rec.Modify();
                end;
            }
            action(AssignCodeAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.Tag := 'X';
                    Rec.Modify();
                end;
            }
            action(AssignIntegerAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.Num := 5;
                    Rec.Modify();
                end;
            }
            action(AssignFlowFieldAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                    Rec.Cnt := 5;
                end;
            }
            // A RecordRef.
            // A RecordRef copy of Rec: a local one filled by GetTable(Rec) and written back by SetTable(Rec).
            action(SetTableLocalAct)
            {
                trigger OnAction()
                var
                    LocalRef: RecordRef;
                begin
                    Rec.SetRange(Flag, true);
                    LocalRef.GetTable(Rec);
                    LocalRef.SetTable(Rec);
                end;
            }
            // Rec changed between the two: SetTable puts the filter of GetTable back.
            action(SetTableLocalAfterSetRangeAct)
            {
                trigger OnAction()
                var
                    LocalRef: RecordRef;
                begin
                    Rec.SetRange(Flag, true);
                    LocalRef.GetTable(Rec);
                    Rec.SetRange(Flag, false);
                    LocalRef.SetTable(Rec);
                end;
            }
            // A local RecordRef that was never filled from Rec.
            action(SetTableLocalNoGetAct)
            {
                trigger OnAction()
                var
                    LocalRef: RecordRef;
                begin
                    LocalRef.Open(Database::"R5 Row");
                    LocalRef.SetTable(Rec);
                end;
            }
        }
    }

    var
        Pub: Codeunit "R5 Pub";
}

page 52039 "R5 Global Card"
{
    PageType = Card;
    SourceTable = "R5 Row";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(SetTableFromGlobalAct)
            {
                trigger OnAction()
                begin
                    GlobalRef.SetTable(Rec);
                end;
            }
        }
    }

    // A RecordRef that is a page global, filled before any action runs.
    trigger OnOpenPage()
    var
        Filtered: Record "R5 Row";
    begin
        Filtered.Get(1);
        Filtered.SetRange(Flag, true);
        GlobalRef.GetTable(Filtered);
    end;

    var
        GlobalRef: RecordRef;
}

pageextension 52036 "R5 Card Ext" extends "R5 Card"
{
    actions
    {
        addlast(Processing)
        {
            action(ExtAct)
            {
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
        }
    }
}

// The anchor: a table with plain stored fields only, which lands (a table with a FlowField keeps main's row, so the rows above equal main).
table 52040 "R5 Plain Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Flag; Boolean) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    procedure Seed()
    var
        I: Integer;
    begin
        DeleteAll();
        for I := 1 to 4 do begin
            Rec.Init();
            Rec.Id := I;
            Rec.Flag := (I mod 2) = 0;
            Rec.Insert();
        end;
    end;
}

page 52041 "R5 Plain Card"
{
    PageType = Card;
    SourceTable = "R5 Plain Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(FlagCtl; Rec.Flag) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Go)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.SetRange(Flag, true);
                end;
            }
        }
    }
}
