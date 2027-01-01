table 50100 "SWN Row"
{
    fields
    {
        field(1; PK; Code[10]) { }
        field(2; N; Integer) { }
    }
    keys
    {
        key(PK; PK) { Clustered = true; }
    }
}

// A write of the row 'TRIG' runs the stale write of the row 'A' inside its own trigger.
table 50101 "SWN Trig"
{
    fields
    {
        field(1; PK; Code[10]) { }
        field(2; N; Integer) { }
    }
    keys
    {
        key(PK; PK) { Clustered = true; }
    }

    trigger OnModify()
    var
        B: Record "SWN Trig";
        A: Record "SWN Trig";
    begin
        if Rec.PK <> 'TRIG' then
            exit;
        B.Get('A');
        A.Get('A');
        A.N += 1;
        A.Modify();
        B.N += 10;
        B.Modify();
    end;

    trigger OnDelete()
    begin
    end;

    trigger OnRename()
    begin
    end;
}

table 50102 "SWN Sub"
{
    fields
    {
        field(1; PK; Code[10]) { }
        field(2; N; Integer) { }
    }
    keys
    {
        key(PK; PK) { Clustered = true; }
    }
}

table 50103 "SWN Seeded"
{
    fields
    {
        field(1; PK; Code[10]) { }
        field(2; N; Integer) { }
    }
    keys
    {
        key(PK; PK) { Clustered = true; }
    }
}

table 50104 "SWN Inst"
{
    fields
    {
        field(1; PK; Code[10]) { }
        field(2; N; Integer) { }
    }
    keys
    {
        key(PK; PK) { Clustered = true; }
    }
}

codeunit 50110 "SWN Subscribers"
{
    [EventSubscriber(ObjectType::Table, Database::"SWN Sub", 'OnBeforeModifyEvent', '', false, false)]
    local procedure OnBeforeModifySub(var Rec: Record "SWN Sub")
    var
        B: Record "SWN Sub";
        A: Record "SWN Sub";
    begin
        if Rec.PK <> 'TRIG' then
            exit;
        B.Get('A');
        A.Get('A');
        A.N += 1;
        A.Modify();
        B.N += 10;
        B.Modify();
    end;
}

codeunit 50111 "SWN Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Seeded: Record "SWN Seeded";
        Row: Record "SWN Inst";
        B: Record "SWN Inst";
        A: Record "SWN Inst";
    begin
        Seeded.PK := 'A';
        Seeded.N := 1;
        Seeded.Insert();
        Row.PK := 'A';
        Row.N := 1;
        Row.Insert();
        Commit();
        B.Get('A');
        A.Get('A');
        A.N += 1;
        A.Modify();
        B.N += 10;
        B.Modify();
    end;
}

codeunit 50112 "SWN Other Session"
{
    trigger OnRun()
    var
        A: Record "SWN Row";
    begin
        A.Get('A');
        A.N += 1;
        A.Modify();
        Commit();
    end;
}

codeunit 50113 "SWN Cells"
{
    procedure Seed(Rows: Integer)
    var
        Row: Record "SWN Row";
        Trg: Record "SWN Trig";
        Sb: Record "SWN Sub";
        I: Integer;
    begin
        Row.DeleteAll();
        Trg.DeleteAll();
        Sb.DeleteAll();
        Row.PK := 'A';
        Row.N := 1;
        Row.Insert();
        for I := 2 to Rows do begin
            Row.PK := 'B' + Format(100 + I);
            Row.Insert();
        end;
        Trg.PK := 'A';
        Trg.N := 1;
        Trg.Insert();
        Trg.PK := 'TRIG';
        Trg.Insert();
        Sb.PK := 'A';
        Sb.N := 1;
        Sb.Insert();
        Sb.PK := 'TRIG';
        Sb.Insert();
        Commit();
    end;

    procedure AWrite(Name: Code[10])
    var
        A: Record "SWN Row";
    begin
        A.Get(Name);
        A.N += 1;
        A.Modify();
    end;

    procedure BWrite(var B: Record "SWN Row")
    begin
        B.N += 10;
        B.Modify();
    end;

    procedure ExpectChanged(var B: Record "SWN Row")
    begin
        asserterror BWrite(B);
        if GetLastErrorCode() <> 'DB:RecordChanged' then
            Error('code %1: %2', GetLastErrorCode(), GetLastErrorText());
    end;

    // The page's Rec, passed by var.
    procedure ReadAndWriteStale(var P: Record "SWN Row")
    begin
        P.Get('A');
        AWrite('A');
        BWrite(P);
    end;
}

// The measured page: a Card with no code and no part.
page 50121 "SWN Card Plain"
{
    PageType = Card;
    SourceTable = "SWN Row";

    layout
    {
        area(Content)
        {
            field(N; Rec.N) { }
        }
    }
}

page 50116 "SWN List"
{
    PageType = List;
    SourceTable = "SWN Row";

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(PK; Rec.PK) { }
                field(N; Rec.N) { }
            }
        }
    }
}

page 50117 "SWN Part"
{
    PageType = ListPart;
    SourceTable = "SWN Sub";

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(PK; Rec.PK) { }
            }
        }
    }
}

page 50118 "SWN Card Part"
{
    PageType = Card;
    SourceTable = "SWN Row";

    layout
    {
        area(Content)
        {
            field(N; Rec.N) { }
            part(Lines; "SWN Part") { }
        }
    }
}

page 50119 "SWN Card Code"
{
    PageType = Card;
    SourceTable = "SWN Row";

    layout
    {
        area(Content)
        {
            field(N; Rec.N) { }
        }
    }

    trigger OnAfterGetRecord()
    begin
    end;
}

page 50120 "SWN Card Trig"
{
    PageType = Card;
    SourceTable = "SWN Trig";

    layout
    {
        area(Content)
        {
            field(N; Rec.N) { }
        }
    }
}

page 50114 "SWN Card"
{
    PageType = Card;
    SourceTable = "SWN Row";

    layout
    {
        area(Content)
        {
            field(PK; Rec.PK) { }
            field(N; Rec.N) { }
        }
    }

    actions
    {
        area(Processing)
        {
            action(RecGet)
            {
                trigger OnAction()
                var
                    Cells: Codeunit "SWN Cells";
                begin
                    Rec.Get('A');
                    Cells.AWrite('A');
                    Cells.BWrite(Rec);
                end;
            }
            action(LocalStale)
            {
                trigger OnAction()
                var
                    B: Record "SWN Row";
                    Cells: Codeunit "SWN Cells";
                begin
                    B.Get('A');
                    Cells.AWrite('A');
                    Cells.BWrite(B);
                end;
            }
            action(RecPassed)
            {
                trigger OnAction()
                var
                    Cells: Codeunit "SWN Cells";
                begin
                    Cells.ReadAndWriteStale(Rec);
                end;
            }
            action(CopyOfRec)
            {
                trigger OnAction()
                var
                    B: Record "SWN Row";
                    Cells: Codeunit "SWN Cells";
                begin
                    B := Rec;
                    Cells.AWrite('A');
                    Cells.BWrite(B);
                end;
            }
            action(GetRec)
            {
                trigger OnAction()
                var
                    B: Record "SWN Row";
                    Cells: Codeunit "SWN Cells";
                begin
                    CurrPage.SetSelectionFilter(B);
                    B.FindFirst();
                    CurrPage.SetSelectionFilter(B);
                    Cells.AWrite('A');
                    Cells.BWrite(B);
                end;
            }
        }
    }
}

report 50115 "SWN Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "SWN Row")
        {
            DataItemTableView = where(PK = const('A'));

            trigger OnAfterGetRecord()
            var
                B: Record "SWN Row";
                Cells: Codeunit "SWN Cells";
            begin
                B := Row;
                Cells.AWrite('A');
                Cells.BWrite(B);
            end;
        }
    }
}
