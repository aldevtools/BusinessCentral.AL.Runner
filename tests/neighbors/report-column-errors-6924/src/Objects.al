// Neighbors of the error in a report column's source expression (issue 6924; the cells of corpus pull request 2404,
// ColumnSourceErrors.al). The objects follow the cells' shape: a report whose column calls a procedure that raises.
table 72700 "NB6924 Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { DataClassification = SystemMetadata; }
        field(2; Mode; Integer) { DataClassification = SystemMetadata; }
        field(3; "Report Id"; Integer) { DataClassification = SystemMetadata; }
    }
    keys { key(PK; Id) { Clustered = true; } }

    procedure Title(Mode: Integer; No: Integer): Text
    var
        Meth: Codeunit "NB6924 Meth";
    begin
        exit(Meth.Title(Rec, Mode, No));
    end;
}

table 72701 "NB6924 Blob"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } field(2; Data; Blob) { } }
    keys { key(PK; Id) { } }
}

codeunit 72701 "NB6924 Meth"
{
    var
        GlobalText: Text;

    procedure Title(var Setup: Record "NB6924 Row"; Mode: Integer; No: Integer): Text
    var
        Other: Record "NB6924 Row";
        ColumnErr: Label 'Column source failed for %1', Comment = '%1 = row';
        Info: ErrorInfo;
        Zero: Integer;
    begin
        case Mode of
            1:
                Setup.TestField("Report Id");
            2:
                Error(ColumnErr, No);
            3:
                Setup.FieldError("Report Id", 'must be set');
            4:
                Other.Get(999);
            5:
                exit(Format(No div Zero));
            6:
                Error('');
            7:
                Setup.TestField("Report Id", 5);
            8:
                Error('Literal text');
            9:
                begin
                    GlobalText := 'Global text';
                    Error(GlobalText);
                end;
            10:
                begin
                    Info.Message := 'Info text';
                    Error(Info);
                end;
            11:
                Setup.FieldError("Report Id");
            12:
                begin
                    Other.Init();
                    Other.Id := 700;
                    Other.Insert();
                    Error('Failed after write');
                end;
            13:
                if No = 2 then
                    Error('Failed on row 2');
        end;
        exit('Title ' + Format(No));
    end;
}

report 72702 "NB6924 Direct"
{
    ProcessingOnly = false;
    DefaultLayout = RDLC;
    UseRequestPage = false;
    dataset
    {
        dataitem(Row; "NB6924 Row")
        {
            column(Id; Row.Id) { }
            column(Val; Value(Row.Mode, Row.Id)) { }
        }
    }
    var
        Setup: Record "NB6924 Row";

    local procedure Value(Mode: Integer; No: Integer): Text
    var
        Meth: Codeunit "NB6924 Meth";
    begin
        exit(Meth.Title(Setup, Mode, No));
    end;
}

report 72703 "NB6924 Via Table"
{
    ProcessingOnly = false;
    DefaultLayout = RDLC;
    UseRequestPage = false;
    dataset
    {
        dataitem(Row; "NB6924 Row")
        {
            column(Id; Row.Id) { }
            dataitem(CopyLoop; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(Title; Setup.Title(Row.Mode, Row.Id)) { }
            }
        }
    }
    var
        Setup: Record "NB6924 Row";
}

// The column's source is an operator, not a call of a procedure.
report 72704 "NB6924 Inline"
{
    ProcessingOnly = false;
    DefaultLayout = RDLC;
    UseRequestPage = false;
    dataset
    {
        dataitem(Row; "NB6924 Row")
        {
            column(Id; Row.Id) { }
            column(Val; Row.Id div Row.Mode) { }
        }
    }
}

// The column's source calls a codeunit variable, and the table procedure of the data item's own record.
report 72705 "NB6924 Codeunit Call"
{
    ProcessingOnly = false;
    DefaultLayout = RDLC;
    UseRequestPage = false;
    dataset
    {
        dataitem(Row; "NB6924 Row")
        {
            column(Id; Row.Id) { }
            column(Val; Meth.Title(Setup, Row.Mode, Row.Id)) { }
        }
    }
    var
        Setup: Record "NB6924 Row";
        Meth: Codeunit "NB6924 Meth";
}

report 72706 "NB6924 Item Record Call"
{
    ProcessingOnly = false;
    DefaultLayout = RDLC;
    UseRequestPage = false;
    dataset
    {
        dataitem(Row; "NB6924 Row")
        {
            column(Id; Row.Id) { }
            column(Val; Row.Title(Row.Mode, Row.Id)) { }
        }
    }
}

// The run writes a row before the column raises.
report 72707 "NB6924 Write First"
{
    ProcessingOnly = false;
    DefaultLayout = RDLC;
    UseRequestPage = false;
    dataset
    {
        dataitem(Row; "NB6924 Row")
        {
            column(Id; Row.Id) { }
            column(Val; Value(Row.Mode, Row.Id)) { }
        }
    }
    var
        Setup: Record "NB6924 Row";

    trigger OnPreReport()
    var
        Other: Record "NB6924 Row";
    begin
        Other.Init();
        Other.Id := 500;
        Other.Insert();
    end;

    local procedure Value(Mode: Integer; No: Integer): Text
    var
        Meth: Codeunit "NB6924 Meth";
    begin
        exit(Meth.Title(Setup, Mode, No));
    end;
}

report 72708 "NB6924 Ext Base"
{
    ProcessingOnly = false;
    DefaultLayout = RDLC;
    UseRequestPage = false;
    dataset
    {
        dataitem(Row; "NB6924 Row")
        {
            column(Id; Row.Id) { }
            column(Val; Value(Row.Mode, Row.Id)) { }
        }
    }
    var
        Setup: Record "NB6924 Row";

    local procedure Value(Mode: Integer; No: Integer): Text
    var
        Meth: Codeunit "NB6924 Meth";
    begin
        exit(Meth.Title(Setup, Mode, No));
    end;
}

reportextension 72709 "NB6924 Ext" extends "NB6924 Ext Base"
{
    dataset
    {
        add(Row) { column(ExtId; Row.Id) { } }
    }
}

// The same column in a report with the column in a processing... no layout: the report has no DefaultLayout.
report 72710 "NB6924 No Layout"
{
    ProcessingOnly = false;
    UseRequestPage = false;
    dataset
    {
        dataitem(Row; "NB6924 Row")
        {
            column(Id; Row.Id) { }
            column(Val; Value(Row.Mode, Row.Id)) { }
        }
    }
    var
        Setup: Record "NB6924 Row";

    local procedure Value(Mode: Integer; No: Integer): Text
    var
        Meth: Codeunit "NB6924 Meth";
    begin
        exit(Meth.Title(Setup, Mode, No));
    end;
}

// A report with no failing column of its own; its extension adds the failing one.
report 72711 "NB6924 Ext Plain"
{
    ProcessingOnly = false;
    DefaultLayout = RDLC;
    UseRequestPage = false;
    dataset
    {
        dataitem(Row; "NB6924 Row")
        {
            column(Id; Row.Id) { }
        }
    }
}

reportextension 72712 "NB6924 Ext Failing" extends "NB6924 Ext Plain"
{
    dataset
    {
        add(Row) { column(ExtVal; Meth.Title(Row, Row.Mode, Row.Id)) { } }
    }
    var
        Meth: Codeunit "NB6924 Meth";
}
