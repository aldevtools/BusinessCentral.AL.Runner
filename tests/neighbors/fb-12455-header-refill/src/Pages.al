table 54550 "N55 Row" { fields { field(1; "Key"; Integer) { } field(2; "Text"; Text[10]) { } } keys { key(PK; "Key") { Clustered = true; } } }

codeunit 54551 "N55 Log"
{
    SingleInstance = true;
    var
        Entries: Text;
        Shape: Text;
    procedure Set(NewShape: Text) begin Shape := NewShape; Entries := ''; end;
    procedure Is(Wanted: Text): Boolean begin exit(Shape = Wanted); end;
    procedure Add(Entry: Text) begin Entries += Entry + ';'; end;
    procedure Take() Result: Text begin Result := Entries; Entries := ''; end;
}

page 54550 "N55 Agr"
{
    PageType = Worksheet;
    SourceTable = "N55 Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            field(Zone; Zone)
            {
                trigger OnValidate()
                begin
                    Refill();
                end;
            }
            repeater(Lines)
            {
                Editable = false;
                field(RowKey; Rec."Key") { }
            }
        }
    }
    actions { area(Processing) { action(Fill) { trigger OnAction() begin Refill(); end; } } }

    trigger OnOpenPage()
    begin
        Add(10);
        Add(20);
        if Rec.FindFirst() then;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec."Key"));
    end;

    var
        Log: Codeunit "N55 Log";
        Zone: Code[10];

    local procedure Add(NewKey: Integer)
    begin
        Rec."Key" := NewKey;
        Rec.Insert();
    end;

    local procedure Refill()
    var
        N: Integer;
    begin
        Log.Add('T');
        if not Log.Is('NoRefill') then begin
            if Log.Is('SaveRecord') then
                CurrPage.SaveRecord();
            Rec.Reset();
            case true of
                Log.Is('Kept'), Log.Is('KeptNoUpdate'):
                    begin
                        Rec.DeleteAll();
                        Add(10);
                        Add(20);
                    end;
                Log.Is('Partly'):
                    begin
                        Rec.Get(20);
                        Rec.Delete();
                        Add(30);
                    end;
                Log.Is('OverALoad'):
                    begin
                        Rec.DeleteAll();
                        for N := 101 to 160 do
                            Add(N);
                    end;
                Log.Is('NoneLeft'):
                    Rec.DeleteAll();
                else begin
                    Rec.DeleteAll();
                    Add(101);
                    Add(102);
                end;
            end;
            if Rec.FindFirst() then;
            if Log.Is('MarkedOnly') then begin
                Rec.Mark(true);
                Rec.MarkedOnly(true);
            end;
            if not Log.Is('KeptNoUpdate') and not Log.Is('NoUpdate') then
                CurrPage.Update(false);
        end;
        Log.Add('E');
    end;
}

page 54552 "N55 Both"
{
    PageType = Worksheet;
    SourceTable = "N55 Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            field(Zone; Zone)
            {
                trigger OnValidate()
                begin
                    Refill();
                end;
            }
            repeater(Lines)
            {
                Editable = false;
                field(RowKey; Rec."Key") { }
            }
        }
    }
    actions { area(Processing) { action(Fill) { trigger OnAction() begin Refill(); end; } } }

    trigger OnOpenPage()
    begin
        Add(10);
        Add(20);
        if Rec.FindFirst() then;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec."Key"));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Format(Rec."Key"));
    end;

    var
        Log: Codeunit "N55 Log";
        Zone: Code[10];

    local procedure Add(NewKey: Integer)
    begin
        Rec."Key" := NewKey;
        Rec.Insert();
    end;

    local procedure Refill()
    var
        N: Integer;
    begin
        Log.Add('T');
        if not Log.Is('NoRefill') then begin
            if Log.Is('SaveRecord') then
                CurrPage.SaveRecord();
            Rec.Reset();
            case true of
                Log.Is('Kept'), Log.Is('KeptNoUpdate'):
                    begin
                        Rec.DeleteAll();
                        Add(10);
                        Add(20);
                    end;
                Log.Is('Partly'):
                    begin
                        Rec.Get(20);
                        Rec.Delete();
                        Add(30);
                    end;
                Log.Is('OverALoad'):
                    begin
                        Rec.DeleteAll();
                        for N := 101 to 160 do
                            Add(N);
                    end;
                Log.Is('NoneLeft'):
                    Rec.DeleteAll();
                else begin
                    Rec.DeleteAll();
                    Add(101);
                    Add(102);
                end;
            end;
            if Rec.FindFirst() then;
            if Log.Is('MarkedOnly') then begin
                Rec.Mark(true);
                Rec.MarkedOnly(true);
            end;
            if not Log.Is('KeptNoUpdate') and not Log.Is('NoUpdate') then
                CurrPage.Update(false);
        end;
        Log.Add('E');
    end;
}

page 54553 "N55 Agcr"
{
    PageType = Worksheet;
    SourceTable = "N55 Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            field(Zone; Zone)
            {
                trigger OnValidate()
                begin
                    Refill();
                end;
            }
            repeater(Lines)
            {
                Editable = false;
                field(RowKey; Rec."Key") { }
            }
        }
    }
    actions { area(Processing) { action(Fill) { trigger OnAction() begin Refill(); end; } } }

    trigger OnOpenPage()
    begin
        Add(10);
        Add(20);
        if Rec.FindFirst() then;
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Format(Rec."Key"));
    end;

    var
        Log: Codeunit "N55 Log";
        Zone: Code[10];

    local procedure Add(NewKey: Integer)
    begin
        Rec."Key" := NewKey;
        Rec.Insert();
    end;

    local procedure Refill()
    var
        N: Integer;
    begin
        Log.Add('T');
        if not Log.Is('NoRefill') then begin
            if Log.Is('SaveRecord') then
                CurrPage.SaveRecord();
            Rec.Reset();
            case true of
                Log.Is('Kept'), Log.Is('KeptNoUpdate'):
                    begin
                        Rec.DeleteAll();
                        Add(10);
                        Add(20);
                    end;
                Log.Is('Partly'):
                    begin
                        Rec.Get(20);
                        Rec.Delete();
                        Add(30);
                    end;
                Log.Is('OverALoad'):
                    begin
                        Rec.DeleteAll();
                        for N := 101 to 160 do
                            Add(N);
                    end;
                Log.Is('NoneLeft'):
                    Rec.DeleteAll();
                else begin
                    Rec.DeleteAll();
                    Add(101);
                    Add(102);
                end;
            end;
            if Rec.FindFirst() then;
            if Log.Is('MarkedOnly') then begin
                Rec.Mark(true);
                Rec.MarkedOnly(true);
            end;
            if not Log.Is('KeptNoUpdate') and not Log.Is('NoUpdate') then
                CurrPage.Update(false);
        end;
        Log.Add('E');
    end;
}

page 54554 "N55 List"
{
    PageType = List;
    SourceTable = "N55 Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            field(Zone; Zone)
            {
                trigger OnValidate()
                begin
                    Refill();
                end;
            }
            repeater(Lines)
            {
                Editable = false;
                field(RowKey; Rec."Key") { }
            }
        }
    }
    actions { area(Processing) { action(Fill) { trigger OnAction() begin Refill(); end; } } }

    trigger OnOpenPage()
    begin
        Add(10);
        Add(20);
        if Rec.FindFirst() then;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec."Key"));
    end;

    var
        Log: Codeunit "N55 Log";
        Zone: Code[10];

    local procedure Add(NewKey: Integer)
    begin
        Rec."Key" := NewKey;
        Rec.Insert();
    end;

    local procedure Refill()
    var
        N: Integer;
    begin
        Log.Add('T');
        if not Log.Is('NoRefill') then begin
            if Log.Is('SaveRecord') then
                CurrPage.SaveRecord();
            Rec.Reset();
            case true of
                Log.Is('Kept'), Log.Is('KeptNoUpdate'):
                    begin
                        Rec.DeleteAll();
                        Add(10);
                        Add(20);
                    end;
                Log.Is('Partly'):
                    begin
                        Rec.Get(20);
                        Rec.Delete();
                        Add(30);
                    end;
                Log.Is('OverALoad'):
                    begin
                        Rec.DeleteAll();
                        for N := 101 to 160 do
                            Add(N);
                    end;
                Log.Is('NoneLeft'):
                    Rec.DeleteAll();
                else begin
                    Rec.DeleteAll();
                    Add(101);
                    Add(102);
                end;
            end;
            if Rec.FindFirst() then;
            if Log.Is('MarkedOnly') then begin
                Rec.Mark(true);
                Rec.MarkedOnly(true);
            end;
            if not Log.Is('KeptNoUpdate') and not Log.Is('NoUpdate') then
                CurrPage.Update(false);
        end;
        Log.Add('E');
    end;
}

page 54555 "N55 Locked"
{
    PageType = Worksheet;
    SourceTable = "N55 Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            field(Zone; Zone)
            {
                trigger OnValidate()
                begin
                    Refill();
                end;
            }
            repeater(Lines)
            {
                Editable = false;
                field(RowKey; Rec."Key") { }
            }
        }
    }
    actions { area(Processing) { action(Fill) { trigger OnAction() begin Refill(); end; } } }

    trigger OnOpenPage()
    begin
        Add(10);
        Add(20);
        if Rec.FindFirst() then;
        CurrPage.Editable(false);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec."Key"));
    end;

    var
        Log: Codeunit "N55 Log";
        Zone: Code[10];

    local procedure Add(NewKey: Integer)
    begin
        Rec."Key" := NewKey;
        Rec.Insert();
    end;

    local procedure Refill()
    var
        N: Integer;
    begin
        Log.Add('T');
        if not Log.Is('NoRefill') then begin
            if Log.Is('SaveRecord') then
                CurrPage.SaveRecord();
            Rec.Reset();
            case true of
                Log.Is('Kept'), Log.Is('KeptNoUpdate'):
                    begin
                        Rec.DeleteAll();
                        Add(10);
                        Add(20);
                    end;
                Log.Is('Partly'):
                    begin
                        Rec.Get(20);
                        Rec.Delete();
                        Add(30);
                    end;
                Log.Is('OverALoad'):
                    begin
                        Rec.DeleteAll();
                        for N := 101 to 160 do
                            Add(N);
                    end;
                Log.Is('NoneLeft'):
                    Rec.DeleteAll();
                else begin
                    Rec.DeleteAll();
                    Add(101);
                    Add(102);
                end;
            end;
            if Rec.FindFirst() then;
            if Log.Is('MarkedOnly') then begin
                Rec.Mark(true);
                Rec.MarkedOnly(true);
            end;
            if not Log.Is('KeptNoUpdate') and not Log.Is('NoUpdate') then
                CurrPage.Update(false);
        end;
        Log.Add('E');
    end;
}
