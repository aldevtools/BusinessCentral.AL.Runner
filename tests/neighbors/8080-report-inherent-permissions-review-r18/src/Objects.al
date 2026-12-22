// Facts of a declaring report that a gate has to read by value: a property stated with its default, a view with a blank before the
// parenthesis, a start form only another structure ran, a procedure with an attribute or a bounded parameter. The cells are in corpus PR
// 2136 (ReportInherentTwins10Tests.al). Every report states InherentPermissions = X, except the control.
table 51600 "RI8 Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Val; Text[10]) { }
        field(3; Data; Blob) { }
    }
    keys { key(PK; Id) { Clustered = true; } key(ByVal; Val) { } }
}

report 51600 "RI8 Plain"
{
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = './src/Layout.rdlc';

    dataset
    {
        dataitem(Row; "RI8 Row") { column(Id; Id) { } }
    }

    trigger OnPreReport()
    begin
        Count += 1;
    end;

    var
        Count: Integer;
}

report 51601 "RI8 Order X"
{
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = './src/Layout.rdlc';
    InherentPermissions = X;

    dataset
    {
        dataitem(Row; "RI8 Row") { DataItemTableView = sorting(Id) order(descending); column(Id; Id) { } }
    }

    trigger OnPreReport()
    begin
        Count += 1;
    end;

    var
        Count: Integer;
}

report 51602 "RI8 Order Blank X"
{
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = './src/Layout.rdlc';
    InherentPermissions = X;

    dataset
    {
        dataitem(Row; "RI8 Row") { DataItemTableView = sorting(Id) order (descending); column(Id; Id) { } }
    }

    trigger OnPreReport()
    begin
        Count += 1;
    end;

    var
        Count: Integer;
}

report 51603 "RI8 Filter X"
{
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = './src/Layout.rdlc';
    InherentPermissions = X;

    dataset
    {
        dataitem(Row; "RI8 Row") { DataItemTableView = sorting(Val) where(Val = filter('a' | 'b')); column(Id; Id) { } }
    }

    trigger OnPreReport()
    begin
        Count += 1;
    end;

    var
        Count: Integer;
}

report 51604 "RI8 Filter Blank X"
{
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = './src/Layout.rdlc';
    InherentPermissions = X;

    dataset
    {
        dataitem(Row; "RI8 Row") { DataItemTableView = sorting(Val) where(Val = filter ('a' | 'b')); column(Id; Id) { } }
    }

    trigger OnPreReport()
    begin
        Count += 1;
    end;

    var
        Count: Integer;
}

report 51605 "RI8 Order Section X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;

    dataset
    {
        dataitem(Row; "RI8 Row") { DataItemTableView = sorting(Id) order(descending); column(Id; Id) { } }
    }

    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Layout.rdlc'; } }

    trigger OnPreReport()
    begin
        Count += 1;
    end;

    var
        Count: Integer;
}

report 51606 "RI8 Temporary X"
{
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = './src/Layout.rdlc';
    InherentPermissions = X;

    dataset
    {
        dataitem(Row; "RI8 Row") { column(Id; Id) { } dataitem(Inner; "RI8 Row") { UseTemporary = true; column(InnerId; Id) { } } }
    }
}

report 51607 "RI8 Not Temporary X"
{
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = './src/Layout.rdlc';
    InherentPermissions = X;

    dataset
    {
        dataitem(Row; "RI8 Row") { column(Id; Id) { } dataitem(Inner; "RI8 Row") { UseTemporary = false; column(InnerId; Id) { } } }
    }
}

report 51608 "RI8 Include Caption X"
{
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = './src/Layout.rdlc';
    InherentPermissions = X;

    dataset
    {
        dataitem(Row; "RI8 Row") { column(Id; Id) { IncludeCaption = true; } }
    }
}

report 51609 "RI8 No Include Caption X"
{
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = './src/Layout.rdlc';
    InherentPermissions = X;

    dataset
    {
        dataitem(Row; "RI8 Row") { column(Id; Id) { IncludeCaption = false; } }
    }
}

report 51610 "RI8 Proc X"
{
    ProcessingOnly = true;
    InherentPermissions = X;

    trigger OnPreReport()
    begin
        Count += 1;
    end;

    procedure SetGlobal(NewValue: Text)
    begin
        if NewValue = 'boom' then
            Error('boom');
        Gl := NewValue;
    end;

    var
        Count: Integer;
        Gl: Text;
}

report 51611 "RI8 Try Proc X"
{
    ProcessingOnly = true;
    InherentPermissions = X;

    trigger OnPreReport()
    begin
        Count += 1;
    end;

    [TryFunction] procedure SetGlobal(NewValue: Text)
    begin
        if NewValue = 'boom' then
            Error('boom');
        Gl := NewValue;
    end;

    var
        Count: Integer;
        Gl: Text;
}

report 51612 "RI8 Bounded Proc X"
{
    ProcessingOnly = true;
    InherentPermissions = X;

    trigger OnPreReport()
    begin
        Count += 1;
    end;

    procedure SetGlobal(NewValue: Text[3])
    begin
        if NewValue = 'boom' then
            Error('boom');
        Gl := NewValue;
    end;

    var
        Count: Integer;
        Gl: Text;
}
