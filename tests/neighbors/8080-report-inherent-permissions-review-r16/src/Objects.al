// Round 16 of corpus PR 2136 (ReportInherentTwins.al): the OnInitReport bodies the cells ran (empty `LT RIT FIM`, `Log.Add('init')` of
// `LT RIT PO` and 100 more reports) and the ProcessingOnly reports with a public procedure (P2, C1, Twin10 P2: none has a data item).
// Every report states InherentPermissions = X; the same report without the property is main's.
table 51500 "RI3 Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Val; Text[10]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 51501 "RI3 Other"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Val; Text[10]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 51502 "RI3 Log"
{
    fields
    {
        field(1; Name; Text[50]) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; Name) { Clustered = true; } }
}

// The logging codeunit of the cells (`LT RIT Log`): appends its Text parameter to a global.
codeunit 51500 "RI3 Log"
{
    SingleInstance = true;

    procedure Add(Tag: Text)
    begin
        Entries += Tag + ';';
    end;

    var
        Entries: Text;
}

// The logging call with a bounded Text parameter, and with a bounded global: BC raises a length error in OnInitReport; no cell did.
codeunit 51502 "RI3 Bounded Log"
{
    procedure Add(Tag: Text[3])
    begin
        Entries += Tag + ';';
    end;

    var
        Entries: Text;
}

codeunit 51503 "RI3 Bounded Global"
{
    procedure Add(Tag: Text)
    begin
        Entries += Tag + ';';
    end;

    var
        Entries: Text[2];
}

// The same call with a body that writes: no cell ran it from OnInitReport.
codeunit 51501 "RI3 Writer"
{
    procedure Add(Tag: Text)
    var
        Other: Record "RI3 Other";
    begin
        Other.Id := 1;
        if Other.Insert() then;
    end;
}

// `LT RIT PO` (:14252): an Integer item and an OnPreReport; the OnInitReport differs per report.
report 51510 "RI3 Init Empty X"
{
    ProcessingOnly = true;
    InherentPermissions = X;
    dataset { dataitem(AmRow; Integer) { DataItemTableView = sorting(Number) where(Number = filter(1 .. 3)); } }
    trigger OnInitReport() begin end;
    trigger OnPreReport() begin Log.Add('pre'); end;
    var Log: Codeunit "RI3 Log";
}

report 51511 "RI3 Init Log X"
{
    ProcessingOnly = true;
    InherentPermissions = X;
    dataset { dataitem(AmRow; Integer) { DataItemTableView = sorting(Number) where(Number = filter(1 .. 3)); } }
    trigger OnInitReport() begin Log.Add('init'); end;
    trigger OnPreReport() begin Log.Add('pre'); end;
    var Log: Codeunit "RI3 Log";
}

report 51512 "RI3 Init Reads Other X"
{
    ProcessingOnly = true;
    InherentPermissions = X;
    dataset { dataitem(AmRow; Integer) { DataItemTableView = sorting(Number) where(Number = filter(1 .. 3)); } }
    trigger OnInitReport() var Other: Record "RI3 Other"; begin if Other.FindFirst() then; end;
    trigger OnPreReport() begin Log.Add('pre'); end;
    var Log: Codeunit "RI3 Log";
}

report 51513 "RI3 Init Writes X"
{
    ProcessingOnly = true;
    InherentPermissions = X;
    dataset { dataitem(AmRow; Integer) { DataItemTableView = sorting(Number) where(Number = filter(1 .. 3)); } }
    trigger OnInitReport() var Other: Record "RI3 Other"; begin Other.Id := 1; if Other.Insert() then; end;
    trigger OnPreReport() begin Log.Add('pre'); end;
    var Log: Codeunit "RI3 Log";
}

report 51514 "RI3 Init Error X"
{
    ProcessingOnly = true;
    InherentPermissions = X;
    dataset { dataitem(AmRow; Integer) { DataItemTableView = sorting(Number) where(Number = filter(1 .. 3)); } }
    trigger OnInitReport() begin Error('init failed'); end;
    trigger OnPreReport() begin Log.Add('pre'); end;
    var Log: Codeunit "RI3 Log";
}

report 51515 "RI3 Init Writer X"
{
    ProcessingOnly = true;
    InherentPermissions = X;
    dataset { dataitem(AmRow; Integer) { DataItemTableView = sorting(Number) where(Number = filter(1 .. 3)); } }
    trigger OnInitReport() begin Writer.Add('init'); end;
    trigger OnPreReport() begin Log.Add('pre'); end;
    var
        Writer: Codeunit "RI3 Writer";
        Log: Codeunit "RI3 Log";
}

report 51517 "RI3 Init Bounded Log X"
{
    ProcessingOnly = true;
    InherentPermissions = X;
    dataset { dataitem(AmRow; Integer) { DataItemTableView = sorting(Number) where(Number = filter(1 .. 3)); } }
    trigger OnInitReport() begin Log.Add('init'); end;
    trigger OnPreReport() begin end;
    var Log: Codeunit "RI3 Bounded Log";
}

report 51518 "RI3 Init Bounded Global X"
{
    ProcessingOnly = true;
    InherentPermissions = X;
    dataset { dataitem(AmRow; Integer) { DataItemTableView = sorting(Number) where(Number = filter(1 .. 3)); } }
    trigger OnInitReport() begin Log.Add('init'); end;
    trigger OnPreReport() begin end;
    var Log: Codeunit "RI3 Bounded Global";
}

// The cells call `Add` on a global codeunit variable of the report. A receiver that is any other expression can run code first: a
// procedure of the report or of another codeunit that writes and returns the log, or one that picks an array element. No cell ran one.
codeunit 51504 "RI3 Log Source"
{
    procedure GetLog(): Codeunit "RI3 Log"
    var
        Other: Record "RI3 Other";
        Log: Codeunit "RI3 Log";
    begin
        Other.Id := 1;
        if Other.Insert() then;
        exit(Log);
    end;
}

report 51522 "RI3 Init Own Proc Log X"
{
    ProcessingOnly = true;
    InherentPermissions = X;
    dataset { dataitem(AmRow; Integer) { DataItemTableView = sorting(Number) where(Number = filter(1 .. 3)); } }
    trigger OnInitReport() begin GetLog().Add('init'); end;

    local procedure GetLog(): Codeunit "RI3 Log"
    var
        Other: Record "RI3 Other";
        Log: Codeunit "RI3 Log";
    begin
        Other.Id := 1;
        if Other.Insert() then;
        exit(Log);
    end;
}

report 51523 "RI3 Init Other Proc Log X"
{
    ProcessingOnly = true;
    InherentPermissions = X;
    dataset { dataitem(AmRow; Integer) { DataItemTableView = sorting(Number) where(Number = filter(1 .. 3)); } }
    trigger OnInitReport() begin Source.GetLog().Add('init'); end;
    var Source: Codeunit "RI3 Log Source";
}

report 51524 "RI3 Init Indexed Log X"
{
    ProcessingOnly = true;
    InherentPermissions = X;
    dataset { dataitem(AmRow; Integer) { DataItemTableView = sorting(Number) where(Number = filter(1 .. 3)); } }
    trigger OnInitReport() begin Logs[PickIndex()].Add('init'); end;

    local procedure PickIndex(): Integer
    var
        Other: Record "RI3 Other";
    begin
        Other.Id := 1;
        if Other.Insert() then;
        exit(1);
    end;

    var Logs: array[2] of Codeunit "RI3 Log";
}

report 51525 "RI3 Init Local Log X"
{
    ProcessingOnly = true;
    InherentPermissions = X;
    dataset { dataitem(AmRow; Integer) { DataItemTableView = sorting(Number) where(Number = filter(1 .. 3)); } }
    trigger OnInitReport() var Log: Codeunit "RI3 Log"; begin Log.Add('init'); end;
}

// A `with` around the logging call, around nothing, and in the logging procedure: the lowering keeps only the statement inside it, so
// the gate must not take it for the bare call or the empty body. The record expression can run code; no cell has a `with`.
codeunit 51505 "RI3 With Log"
{
    procedure Add(Tag: Text)
    var
        Others: array[2] of Record "RI3 Other";
    begin
        with Others[PickIndex()] do Entries += Tag + ';';
    end;

    local procedure PickIndex(): Integer
    begin
        Error('PickIndex ran');
    end;

    var
        Entries: Text;
}

report 51526 "RI3 Init With Log X"
{
    ProcessingOnly = true;
    InherentPermissions = X;
    dataset { dataitem(AmRow; Integer) { DataItemTableView = sorting(Number) where(Number = filter(1 .. 3)); } }
    trigger OnInitReport() begin with Others[PickIndex()] do Log.Add('init'); end;

    local procedure PickIndex(): Integer
    begin
        Error('PickIndex ran');
    end;

    var
        Others: array[2] of Record "RI3 Other";
        Log: Codeunit "RI3 Log";
}

report 51527 "RI3 Init With Empty X"
{
    ProcessingOnly = true;
    InherentPermissions = X;
    dataset { dataitem(AmRow; Integer) { DataItemTableView = sorting(Number) where(Number = filter(1 .. 3)); } }
    trigger OnInitReport() begin with Others[Idx] do; end;
    var
        Others: array[2] of Record "RI3 Other";
        Idx: Integer;
}

report 51528 "RI3 Init Log With X"
{
    ProcessingOnly = true;
    InherentPermissions = X;
    dataset { dataitem(AmRow; Integer) { DataItemTableView = sorting(Number) where(Number = filter(1 .. 3)); } }
    trigger OnInitReport() begin Log.Add('init'); end;
    var Log: Codeunit "RI3 With Log";
}

// `LT RIT FIQ` ran the logging call and then CurrReport.Quit(): no gate serves a Quit, on main and on head.
report 51516 "RI3 Init Quit X"
{
    ProcessingOnly = true;
    InherentPermissions = X;
    dataset { dataitem(AmRow; Integer) { DataItemTableView = sorting(Number) where(Number = filter(1 .. 3)); } }
    trigger OnInitReport() begin Log.Add('init'); CurrReport.Quit(); end;
    trigger OnPreReport() begin Log.Add('pre'); end;
    var Log: Codeunit "RI3 Log";
}

// An RDLC report (`LT RIT FIM`, :14739): the same OnInitReport bodies on the SaveAs form.
report 51520 "RI3 Rdlc Init Log X"
{
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = './src/Ri3.rdlc';
    InherentPermissions = X;
    dataset { dataitem(A; "RI3 Row") { column(CA; Id) { } } }
    trigger OnInitReport() begin Log.Add('init'); end;
    trigger OnPreReport() begin Log.Add('pre'); end;
    var Log: Codeunit "RI3 Log";
}

report 51521 "RI3 Rdlc Init Writes X"
{
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = './src/Ri3.rdlc';
    InherentPermissions = X;
    dataset { dataitem(A; "RI3 Row") { column(CA; Id) { } } }
    trigger OnInitReport() var Other: Record "RI3 Other"; begin Other.Id := 1; if Other.Insert() then; end;
    trigger OnPreReport() begin Log.Add('pre'); end;
    var Log: Codeunit "RI3 Log";
}

// P2 (:21124): a public procedure, no data item.
report 51530 "RI3 Proc No Item X"
{
    ProcessingOnly = true;
    InherentPermissions = X;
    trigger OnPreReport() begin Log.Add('pre ' + Gl); end;
    procedure SetGlobal(NewValue: Text) begin Gl := NewValue; end;
    var
        Gl: Text;
        Log: Codeunit "RI3 Log";
}

// The same with one data item, then with three: no cell has a public procedure and an item, so the number of items decides nothing.
report 51531 "RI3 Proc One Item X"
{
    ProcessingOnly = true;
    InherentPermissions = X;
    dataset { dataitem(AmRow; Integer) { DataItemTableView = sorting(Number) where(Number = filter(1 .. 3)); } }
    trigger OnPreReport() begin Log.Add('pre ' + Gl); end;
    procedure SetGlobal(NewValue: Text) begin Gl := NewValue; end;
    var
        Gl: Text;
        Log: Codeunit "RI3 Log";
}

report 51532 "RI3 Proc Three Items X"
{
    ProcessingOnly = true;
    InherentPermissions = X;
    dataset
    {
        dataitem(A; Integer) { DataItemTableView = sorting(Number) where(Number = filter(1 .. 3)); }
        dataitem(B; Integer) { DataItemTableView = sorting(Number) where(Number = filter(1 .. 3)); }
        dataitem(C; Integer) { DataItemTableView = sorting(Number) where(Number = filter(1 .. 3)); }
    }
    trigger OnPreReport() begin Log.Add('pre ' + Gl); end;
    procedure SetGlobal(NewValue: Text) begin Gl := NewValue; end;
    var
        Gl: Text;
        Log: Codeunit "RI3 Log";
}

// P5 (:21566): four sibling items, no procedure: served as before.
report 51533 "RI3 Four Items X"
{
    ProcessingOnly = true;
    InherentPermissions = X;
    dataset
    {
        dataitem(A; Integer) { DataItemTableView = sorting(Number) where(Number = filter(1 .. 3)); }
        dataitem(B; Integer) { DataItemTableView = sorting(Number) where(Number = filter(1 .. 3)); }
        dataitem(C; Integer) { DataItemTableView = sorting(Number) where(Number = filter(1 .. 3)); }
        dataitem(D; Integer) { DataItemTableView = sorting(Number) where(Number = filter(1 .. 3)); }
    }
    trigger OnPreReport() begin Log.Add('pre'); end;
    var Log: Codeunit "RI3 Log";
}

// The control: a report without either property runs on every version, as on main.
report 51540 "RI3 Plain"
{
    ProcessingOnly = true;
    dataset { dataitem(AmRow; Integer) { DataItemTableView = sorting(Number) where(Number = filter(1 .. 3)); } }
    trigger OnInitReport() begin Log.Add('init'); end;
    trigger OnPreReport() begin Log.Add('pre'); end;
    var Log: Codeunit "RI3 Log";
}
