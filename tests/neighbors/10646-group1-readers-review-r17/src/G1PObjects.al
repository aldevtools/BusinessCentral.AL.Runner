// Rows 1 to 5, Flag on the even ones, Tag = 1 on the even ones. A set stands or not when an export begins, and the trigger of a
// row acts on it.
table 97960 "G1P Row"
{
    fields { field(1; Id; Integer) { } field(2; Flag; Boolean) { } field(3; Tag; Integer) { } field(4; Tm; Time) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 97961 "G1P Other" { fields { field(1; Id; Integer) { } field(2; Tag; Integer) { } } keys { key(PK; Id) { } } }
table 97962 "G1P Blob" { fields { field(1; Id; Integer) { } field(2; Data; Blob) { } } keys { key(PK; Id) { } } }

codeunit 97960 "G1P State"
{
    SingleInstance = true;
    var
        Holder, Copied : Record "G1P Row";
        Steps: Dictionary of [Integer, Text];
        Seen, OnModify : Text;
        Calls: Integer;
        Stopping: Boolean;

    procedure At(Call: Integer; List: Text) begin Steps.Set(Call, List); end;
    procedure WhenModified(List: Text) begin OnModify := List; end;
    procedure Again() begin Calls := 0; Seen := ''; Clear(Steps); end;
    procedure Saw(Expected: Text) begin if Seen <> Expected then Error('saw "%1"', Seen); end;
    procedure ViewXml(var V: XmlPort "G1P Xml") begin V.SetTableView(Holder); end;
    procedure ViewText(var V: XmlPort "G1P Text") begin V.SetTableView(Holder); end;

    /// Whether the export stops at this row.
    procedure Row(var Rows: Record "G1P Row"): Boolean
    var List: Text;
    begin
        Calls += 1;
        Seen += Format(Rows.Id);
        Stopping := false;
        if Steps.Get(Calls, List) then Acts(List, Rows);
        exit(Stopping);
    end;

    procedure Modified()
    var Rows: Record "G1P Row"; List: Text;
    begin
        List := OnModify;
        OnModify := '';
        if List <> '' then Acts(List, Rows);
    end;

    procedure Acts(List: Text; var Rows: Record "G1P Row")
    var Part: Text;
    begin
        foreach Part in List.Split(',') do Act(Part, Rows);
    end;

    local procedure Act(Part: Text; var Rows: Record "G1P Row")
    var R, Reader : Record "G1P Row"; O: Record "G1P Other"; Inner: XmlPort "G1P Inner"; Blob: Record "G1P Blob" temporary; Os: OutStream;
    begin
        R.FilterGroup(1); Holder.FilterGroup(1); O.FilterGroup(1); Copied.FilterGroup(1);
        case Part of
            'other-flag': R.SetRange(Flag, true);
            'other-noflag': R.SetRange(Flag, false);
            'other-unflag': R.SetRange(Flag);
            'other-untag': R.SetRange(Tag);
            'other-count': if Reader.Count() <> 2 then Error('count');
            'hold-flag': Holder.SetRange(Flag, true);
            'hold-noflag': Holder.SetRange(Flag, false);
            'hold-tag': Holder.SetRange(Tag, 1);
            'hold-time': begin Holder.SetRange(Flag); Holder.SetRange(Tm, 0T); end;
            'hold-late': begin Holder.SetRange(Flag); Holder.SetRange(Tm, 010000T); end;
            'hold-none': Holder.SetRange(Flag);
            'hold-nolate': Holder.SetRange(Tm);
            'copy': Copied := Holder;
            'copy-tag': Copied.SetRange(Tag, 0);
            'other-table': O.SetRange(Tag, 1);
            'modify': begin Rows.Tm := 010000T; Rows.Modify(); end;
            'inner': begin Blob.Data.CreateOutStream(Os); Inner.SetDestination(Os); Inner.Export(); end;
            'stop': Stopping := true;
            'fail': Error('fail');
        end;
        R.FilterGroup(0); Holder.FilterGroup(0); O.FilterGroup(0); Copied.FilterGroup(0);
    end;
}

codeunit 97961 "G1P Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"G1P Row", 'OnAfterModifyEvent', '', false, false)]
    local procedure Modified()
    var S: Codeunit "G1P State";
    begin
        S.Modified();
    end;
}

xmlport 97960 "G1P Xml"
{
    Direction = Export; UseRequestPage = false;
    schema { textelement(Root) { tableelement(Rows; "G1P Row") { fieldelement(Id; Rows.Id) { }
        trigger OnAfterGetRecord() var S: Codeunit "G1P State"; begin if S.Row(Rows) then currXMLport.Break(); end; } } }
}

xmlport 97961 "G1P Text"
{
    Direction = Export; UseRequestPage = false; Format = VariableText;
    schema { textelement(Root) { tableelement(Rows; "G1P Row") { fieldelement(Id; Rows.Id) { }
        trigger OnAfterGetRecord() var S: Codeunit "G1P State"; begin if S.Row(Rows) then currXMLport.Break(); end; } } }
}

xmlport 97962 "G1P Fixed"
{
    Direction = Export; UseRequestPage = false; Format = FixedText;
    schema { textelement(Root) { tableelement(Rows; "G1P Row") { fieldelement(Id; Rows.Id) { Width = 5; }
        trigger OnAfterGetRecord() var S: Codeunit "G1P State"; begin if S.Row(Rows) then; end; } } }
}

xmlport 97963 "G1P Once"
{
    Direction = Export; UseRequestPage = false;
    schema { textelement(Root) { tableelement(Rows; "G1P Row") { MaxOccurs = Once; fieldelement(Id; Rows.Id) { }
        trigger OnAfterGetRecord() var S: Codeunit "G1P State"; begin if S.Row(Rows) then; end; } } }
}

xmlport 97964 "G1P Pre Item"
{
    Direction = Export; UseRequestPage = false;
    schema { textelement(Root) { tableelement(Rows; "G1P Row") { fieldelement(Id; Rows.Id) { }
        trigger OnPreXmlItem() var S: Codeunit "G1P State"; begin S.Acts('hold-flag', Rows); end;
        trigger OnAfterGetRecord() var S: Codeunit "G1P State"; begin if S.Row(Rows) then; end; } } }
}

xmlport 97965 "G1P Inner"
{
    Direction = Export; UseRequestPage = false;
    schema { textelement(Root) { tableelement(Rows; "G1P Row") { fieldelement(Id; Rows.Id) { }
        trigger OnAfterGetRecord() var S: Codeunit "G1P State"; begin S.Acts('hold-noflag', Rows); end; } } }
}

codeunit 97965 "G1P Run"
{
    var S: Codeunit "G1P State"; Blob: Record "G1P Blob" temporary; None: Record "G1P Row";

    local procedure Start(Before: Text; First: Text; Second: Text)
    var R: Record "G1P Row"; I: Integer;
    begin
        for I := 1 to 5 do begin
            R.Id := I; R.Flag := I mod 2 = 0; R.Tag := (I + 1) mod 2; if R.Insert() then;
        end;
        Commit();
        S.Again(); S.At(1, First); S.At(2, Second);
        S.Acts(Before, None);
    end;

    procedure Rows(Before: Text; First: Text; Second: Text; Port: Integer; Expected: Text)
    var Os: OutStream;
    begin
        Start(Before, First, Second);
        Blob.Data.CreateOutStream(Os);
        Xmlport.Export(Port, Os);
        S.Saw(Expected);
    end;

    // Rows, and After when the export has ended.
    procedure RowsThen(Before: Text; First: Text; After: Text; Port: Integer; Expected: Text)
    var Os: OutStream;
    begin
        Start(Before, First, '');
        Blob.Data.CreateOutStream(Os);
        Xmlport.Export(Port, Os);
        S.Acts(After, None);
        S.Saw(Expected);
    end;

    // The part of an earlier test: Acts, with no export.
    procedure Earlier(Acts: Text) begin Start('', '', ''); S.Acts(Acts, None); end;

    // An export over the set on the even rows, then one over no set, whose trigger sets it.
    procedure RowsTwice(Port: Integer; Expected: Text)
    var Os: OutStream;
    begin
        S.Acts('hold-none', None);
        Start('hold-flag', '', '');
        Blob.Data.CreateOutStream(Os); Xmlport.Export(Port, Os);
        S.Acts('hold-none', None); S.Again(); S.At(1, 'hold-flag');
        Clear(Os); Blob.Data.CreateOutStream(Os); Xmlport.Export(Port, Os);
        S.Saw(Expected);
    end;

    // The set stands on the even rows for the first export, whose trigger does First. With Own the instance has a view with the
    // filter Flag = true and the set is Flag = false.
    procedure AgainXml(First: Text; Own: Boolean; Expected: Text)
    var V: XmlPort "G1P Xml"; Os: OutStream;
    begin
        Start('hold-flag', First, '');
        if Own then begin S.ViewXml(V); S.Acts('hold-noflag', None); end;
        Blob.Data.CreateOutStream(Os); V.SetDestination(Os);
        if First = 'fail' then asserterror V.Export() else V.Export();
        S.Again(); S.Acts('hold-time', None);
        V.Export(); S.Saw(Expected);
    end;

    procedure AgainText(First: Text; Own: Boolean; Expected: Text)
    var V: XmlPort "G1P Text"; Os: OutStream;
    begin
        Start('hold-flag', First, '');
        if Own then begin S.ViewText(V); S.Acts('hold-noflag', None); end;
        Blob.Data.CreateOutStream(Os); V.SetDestination(Os);
        if First = 'fail' then asserterror V.Export() else V.Export();
        S.Again(); S.Acts('hold-time', None);
        V.Export(); S.Saw(Expected);
    end;
}
