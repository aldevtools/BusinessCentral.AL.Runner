table 50940 "PIN Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Note; Text[30]) { }
        field(3; Aux; Integer)
        {
            trigger OnValidate()
            var Log: Codeunit "PIN Log";
            begin
                if Mode = 2 then
                    Get(Id);
                Log.Add(xRec.Note + ' ' + xRec.GetFilters());
            end;
        }
        field(4; Mode; Integer) { }
    }
    keys { key(PK; Id) { } key(ByNote; Note) { } }
    trigger OnDelete()
    begin
        Note := 'TRIG';
        if Mode = 1 then
            Get(Id);
        if (Mode = 4) or (Mode = 6) then
            SetRange(Id, Id);
        if Mode = 5 then
            xRec.Note := 'W';
        if Mode = 7 then
            WriteXRec();
        if Mode = 11 then
            SetFilter(Id, '<>9');
        Validate(Aux, 9);
    end;
    procedure WriteXRec()
    begin
        xRec.Note := 'W';
    end;
}
tableextension 50944 "PIN Ext" extends "PIN Row"
{
    fields { field(50944; Extra; Integer) { } }
}
codeunit 50941 "PIN Log"
{
    SingleInstance = true;
    var Seen: Text;
    procedure Add(T: Text) begin Seen += T + ';'; end;
    procedure Take(): Text var T: Text; begin T := Seen; Seen := ''; exit(T); end;
}
codeunit 50943 "PIN Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"PIN Row", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure S(var Rec: Record "PIN Row")
    begin
        if Rec.Mode = 4 then begin
            Rec.Note := 'SUB';
            Rec.Aux := 1;
        end;
    end;
}
table 50945 "PIN Two"
{
    fields
    {
        field(1; A; Integer) { }
        field(2; B; Integer) { }
        field(3; Aux; Integer)
        {
            trigger OnValidate()
            var Log: Codeunit "PIN Log";
            begin
                Log.Add(xRec.GetFilters());
            end;
        }
    }
    keys { key(PK; A, B) { } }
    trigger OnDelete()
    begin
        SetFilter(A, '1..9');
        Validate(Aux, 9);
    end;
}
codeunit 50942 C
{
    Subtype = Test;
    procedure Rows(Mode: Integer)
    var R: Record "PIN Row"; Log: Codeunit "PIN Log"; i: Integer;
    begin
        R.DeleteAll(false);
        for i := 1 to 2 do begin R.Id := i; R.Note := 'ROW' + Format(i); R.Mode := Mode; R.Insert(false); end;
        R.SetRange(Id, 1, 2);
        Log.Take();
        R.DeleteAll(true);
        if Log.Take() = '' then Error('no log');
    end;
    procedure Marked()
    var R: Record "PIN Row"; Log: Codeunit "PIN Log";
    begin
        R.DeleteAll(false);
        R.Id := 1; R.Note := 'ROW1'; R.Insert(false);
        R.Mark(true);
        R.MarkedOnly(true);
        Log.Take();
        R.DeleteAll(true);
        if Log.Take() = '' then Error('no log');
    end;
    procedure Sorted()
    var R: Record "PIN Row"; Log: Codeunit "PIN Log";
    begin
        R.DeleteAll(false);
        R.Id := 1; R.Note := 'ROW1'; R.Insert(false);
        R.SetCurrentKey(Note);
        Log.Take();
        R.DeleteAll(true);
        if Log.Take() = '' then Error('no log');
    end;
    procedure Temporary()
    var R: Record "PIN Row" temporary; Log: Codeunit "PIN Log";
    begin
        R.Id := 1; R.Note := 'ROW1'; R.Insert(false);
        R.SetRange(Id, 1, 2);
        Log.Take();
        R.DeleteAll(true);
        if Log.Take() = '' then Error('no log');
    end;
    procedure Partial()
    var R: Record "PIN Row"; Log: Codeunit "PIN Log";
    begin
        R.DeleteAll(false);
        R.Id := 1; R.Note := 'ROW1'; R.Insert(false);
        R.SetLoadFields(Note);
        Log.Take();
        R.DeleteAll(true);
        if Log.Take() = '' then Error('no log');
    end;
    procedure Grouped()
    var R: Record "PIN Row"; Log: Codeunit "PIN Log";
    begin
        R.DeleteAll(false);
        R.Id := 1; R.Note := 'ROW1'; R.Insert(false);
        R.FilterGroup(2);
        R.SetRange(Id, 1);
        Log.Take();
        R.DeleteAll(true);
        if Log.Take() = '' then Error('no log');
    end;
    [Test] procedure TemporaryRows() begin Temporary(); end;
    [Test] procedure PartialRows() begin Partial(); end;
    [Test] procedure FilterGroupRows() begin Grouped(); end;
    [Test] procedure OwnSetRange() begin Rows(6); end;
    [Test] procedure XRecWrittenInProcedure() begin Rows(7); end;
    [Test] procedure OwnUnequalSetFilter() begin Rows(11); end;
    procedure SameKeyField()
    var R: Record "PIN Two"; Log: Codeunit "PIN Log"; i: Integer;
    begin
        R.DeleteAll(false);
        for i := 1 to 2 do begin R.A := 1; R.B := i; R.Insert(false); end;
        R.SetRange(A, 1);
        Log.Take();
        R.DeleteAll(true);
        if Log.Take() = '' then Error('no log');
    end;
    [Test] procedure OwnFilterOnTheCallersKeyField() begin SameKeyField(); end;
    [Test] procedure Plain() begin Rows(0); end;
    [Test] procedure SubscriberWritesTwo() begin Rows(4); end;
    [Test] procedure XRecWritten() begin Rows(5); end;
    [Test] procedure MarkedRows() begin Marked(); end;
    [Test] procedure SortedRows() begin Sorted(); end;
    [Test] procedure GetBefore() begin Rows(1); end;
    [Test] procedure GetAfter() begin Rows(2); end;
}
