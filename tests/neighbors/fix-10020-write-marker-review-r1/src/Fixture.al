// Review of runner pull request 10036, round 1 (H1): rows an earlier test codeunit wrote reach the next test codeunit's
// session (TestIsolation Disabled carries the database; a SingleInstance codeunit's temporary table moves with it). The
// new session's write clock starts again, so page code must not read those rows as written since one of its marks.
// Shape 1 is the page-with-code new line of ListNewLineWritesOtherTable.al (corpus pull requests 1527 and 1536, as the
// neighbor app 8735-new-line-writes-other-table writes it), with rows of the page's table install code wrote (a test codeunit with
// handlers runs apart from the Disabled carry, so the install baseline is the carry it can read).
// Shape 2 is a temporary List page without writes sharing the SingleInstance codeunit's table, and an action that writes
// nothing. The tests compare the runner's main and head binaries; they are not pins.
table 98220 "LT WR Line"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Group Code"; Code[10]) { }
        field(2; "Entry No."; Integer) { AutoIncrement = true; }
        field(3; Name; Text[30])
        {
            trigger OnValidate()
            begin
                if "Entry No." = 0 then
                    Insert(true);
                CopyDefaults();
            end;
        }
        field(4; Value; Text[30]) { }
    }

    keys
    {
        key(PK; "Group Code", "Entry No.") { Clustered = true; }
    }

    local procedure CopyDefaults()
    var
        Detail: Record "LT WR Detail";
        Index: Integer;
    begin
        for Index := 1 to 2 do begin
            Detail.Init();
            Detail."Entry No." := 0;
            Detail."Line Entry No." := "Entry No.";
            Detail.Text := Name + Format(Index);
            Detail.Insert();
        end;
    end;
}

table 98221 "LT WR Detail"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Entry No."; Integer) { AutoIncrement = true; }
        field(2; "Line Entry No."; Integer) { }
        field(3; Text; Text[30]) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

page 98222 "LT WR Lines"
{
    PageType = List;
    SourceTable = "LT WR Line";
    AutoSplitKey = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Name; Rec.Name)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.SaveRecord();
                        CurrPage.Update(false);
                    end;
                }
                field(Value; Rec.Value) { ApplicationArea = All; }
            }
        }
    }
}

codeunit 98223 "LT WR Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT WR Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT WR Lines", Line);
    end;
}

table 98224 "LT WR Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[50]) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

codeunit 98225 "LT WR Keeper"
{
    SingleInstance = true;

    var
        TempRow: Record "LT WR Row" temporary;
        Reads: Integer;

    procedure Fill()
    var
        i: Integer;
    begin
        TempRow.DeleteAll();
        for i := 1 to 3 do begin
            TempRow.Init();
            TempRow."Entry No." := i;
            TempRow.Name := StrSubstNo('R%1', i);
            TempRow.Insert();
        end;
    end;

    procedure Share(var Rec: Record "LT WR Row" temporary)
    begin
        Rec.Copy(TempRow, true);
    end;

    procedure RowCount(): Integer
    begin
        exit(TempRow.Count());
    end;

    procedure CountRead()
    begin
        Reads += 1;
    end;

    procedure ReadCount(): Integer
    begin
        exit(Reads);
    end;
}

page 98226 "LT WR Temp Rows"
{
    PageType = List;
    SourceTable = "LT WR Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Name; Rec.Name) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Nothing)
            {
                trigger OnAction()
                begin
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        Keeper: Codeunit "LT WR Keeper";
    begin
        Keeper.Share(Rec);
    end;

    trigger OnAfterGetRecord()
    var
        Keeper: Codeunit "LT WR Keeper";
    begin
        Keeper.CountRead();
    end;
}
