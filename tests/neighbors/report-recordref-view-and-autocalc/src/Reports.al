table 50300 "PA Line"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Grp; Code[10]) { }
        field(3; Amt; Integer) { }
    }
    keys
    {
        key(PK; "Code") { }
        key(K2; Amt) { }
    }
}

codeunit 50301 "PA Log"
{
    SingleInstance = true;

    var
        Rows: Text;

    procedure Reset()
    begin
        Rows := '';
    end;

    procedure Add(Value: Text)
    begin
        Rows += Value;
    end;

    procedure Result(): Text
    begin
        exit(Rows);
    end;
}

report 50302 "PA Report"
{
    DefaultLayout = RDLC;
    RDLCLayout = 'src/x.rdlc';

    dataset
    {
        dataitem(Line; "PA Line")
        {
            column(LineCode; "Code") { }

            trigger OnPreDataItem()
            var
                Log: Codeunit "PA Log";
            begin
                Log.Add('{' + Line.GetView(false) + '}');
            end;

            trigger OnAfterGetRecord()
            var
                Log: Codeunit "PA Log";
            begin
                Log.Add("Code");
            end;
        }
    }
}

report 50303 "PA Proc"
{
    ProcessingOnly = true;

    dataset
    {
        dataitem(Line; "PA Line")
        {
            trigger OnPreDataItem()
            var
                Log: Codeunit "PA Log";
            begin
                Log.Add('{' + Line.GetView(false) + '}');
            end;

            trigger OnAfterGetRecord()
            var
                Log: Codeunit "PA Log";
            begin
                Log.Add("Code");
            end;
        }
    }
}

report 50304 "PA View Proc"
{
    ProcessingOnly = true;

    dataset
    {
        dataitem(Line; "PA Line")
        {
            DataItemTableView = sorting(Amt) order(descending) where(Grp = const('X'));

            trigger OnPreDataItem()
            var
                Log: Codeunit "PA Log";
            begin
                Log.Add('{' + Line.GetView(false) + '}');
            end;

            trigger OnAfterGetRecord()
            var
                Log: Codeunit "PA Log";
            begin
                Log.Add("Code");
            end;
        }
    }
}

report 50325 "PD View Rep"
{
    DefaultLayout = RDLC;
    RDLCLayout = 'src/x.rdlc';

    dataset
    {
        dataitem(Line; "PA Line")
        {
            DataItemTableView = sorting(Amt) order(descending) where(Grp = const('X'));
            column(LineCode; "Code") { }

            trigger OnPreDataItem()
            var
                Log: Codeunit "PA Log";
            begin
                Log.Add('{' + Line.GetView(false) + '}');
            end;

            trigger OnAfterGetRecord()
            var
                Log: Codeunit "PA Log";
            begin
                Log.Add("Code");
            end;
        }
    }
}
