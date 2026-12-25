table 50100 "BVC Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Txt; Text[30]) { }
        field(3; Qty; Integer) { }
        field(4; Total; Integer) { FieldClass = FlowField; CalcFormula = sum("BVC Line".Amt where(RowId = field(Id))); }
    }
    keys { key(PK; Id) { Clustered = true; } key(Q; Qty) { } }

    /// A caller of this kind of object hands the record on by value.
    procedure Hand()
    var
        Taker: Codeunit "BVC Taker";
        Other: Record "BVC Row";
        Take: Interface "BVC Take";
    begin
        Take := Taker;
        Taker.Stored(Rec);
        Take.Stored(Rec);
        Other.TakeStored(Rec);
    end;

    procedure Raise(var Given: Record "BVC Row")
    begin
        OnTab(Given, Given);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnTab(var Given: Record "BVC Row"; Got: Record "BVC Row")
    begin
    end;

    procedure TakeStored(R: Record "BVC Row")
    var
        Log: Codeunit "BVC Log";
    begin
        Log.Add('tab', Log.Describe(R));
    end;

    procedure TakeTemp(R: Record "BVC Row" temporary)
    var
        Log: Codeunit "BVC Log";
    begin
        Log.Add('tab', Log.Describe(R));
    end;
}

table 50101 "BVC Line"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; RowId; Integer) { }
        field(3; Amt; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }

    /// A caller of this kind of object hands the record on by value.
    procedure Hand(var Row: Record "BVC Row")
    var
        Taker: Codeunit "BVC Taker";
        Other: Record "BVC Row";
        Take: Interface "BVC Take";
    begin
        Take := Taker;
        Taker.Stored(Row);
        Take.Stored(Row);
        Other.TakeStored(Row);
    end;
}

table 50102 "BVC Buffer"
{
    TableType = Temporary;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Txt; Text[30]) { }
        field(3; Qty; Integer) { }
        field(4; Total; Integer) { FieldClass = FlowField; CalcFormula = sum("BVC Line".Amt where(RowId = field(Id))); }
    }
    keys { key(PK; Id) { Clustered = true; } key(Q; Qty) { } }
}

codeunit 50100 "BVC Log"
{
    SingleInstance = true;

    var
        Held: Record "BVC Row";
        First: Text;
        Lines: Text;
        Mode: Integer;

    procedure Start(NewMode: Integer)
    begin
        First := '';
        Lines := '';
        Mode := NewMode;
        Clear(Held);
    end;

    procedure GetMode(): Integer
    begin
        exit(Mode);
    end;

    procedure Add(Slot: Text; Value: Text)
    begin
        if First = '' then begin
            First := Value;
            Lines += Slot + ':' + Value;
        end else
            if Value = First then
                Lines += ' ' + Slot + ':='
            else
                Lines += ' ' + Slot + ':' + Value;
    end;

    procedure Raw(Value: Text)
    begin
        Lines += Value + ';';
    end;

    procedure All(): Text
    begin
        exit(Lines);
    end;

    procedure HoldTxt(Value: Text[30])
    begin
        Held.Txt := Value;
    end;

    procedure HeldTxt(): Text[30]
    begin
        exit(Held.Txt);
    end;

    procedure RaiseHeld()
    var
        Events: Codeunit "BVC Events";
    begin
        Events.OnGotOnly(Held);
    end;

    procedure Describe(var R: Record "BVC Row"): Text
    var
        T: TextBuilder;
        Group: Integer;
    begin
        Group := R.FilterGroup();
        // The loaded fields first: a read of Txt loads it.
        T.Append(StrSubstNo('ld=%1 ', R.AreFieldsLoaded(R.Txt)));
        T.Append(StrSubstNo('t=%1 q=%2 tot=%3 tmp=%4 grp=%5', R.Txt, R.Qty, R.Total, R.IsTemporary(), Group));
        T.Append(StrSubstNo(' key=%1 asc=%2 mo=%3 mk=%4', R.CurrentKey(), R.Ascending(), R.MarkedOnly(), R.Mark()));
        T.Append(StrSubstNo(' ses=%1 iso=%2', R.CurrentCompany() = CompanyName(), R.ReadIsolation()));
        R.FilterGroup(0);
        T.Append(StrSubstNo(' f0={%1}', R.GetFilters()));
        R.FilterGroup(2);
        T.Append(StrSubstNo(' f2={%1}', R.GetFilters()));
        R.FilterGroup(4);
        T.Append(StrSubstNo(' f4={%1}', R.GetFilters()));
        R.FilterGroup(0);
        T.Append(StrSubstNo(' n=%1', R.Count()));
        // Which fields the next read loads, and whether it calculates the FlowField.
        if R.IsTemporary() then begin
            R.Reset();
            if not R.Get(1) then begin
                R.Init();
                R.Id := 1;
                R.Txt := 'new';
                R.Insert();
            end;
        end;
        if R.Get(1) then
            T.Append(StrSubstNo(' get=%1/%2/%3', R.Total, R.AreFieldsLoaded(R.Txt), R.Txt));
        exit(T.ToText());
    end;

    procedure DescribeBuffer(var R: Record "BVC Buffer"): Text
    var
        T: TextBuilder;
        Group: Integer;
    begin
        Group := R.FilterGroup();
        T.Append(StrSubstNo('t=%1 tot=%2 grp=%3 key=%4 asc=%5 mo=%6 mk=%7', R.Txt, R.Total, Group, R.CurrentKey(), R.Ascending(), R.MarkedOnly(), R.Mark()));
        T.Append(StrSubstNo(' ses=%1 iso=%2 ld=%3 f0={%4} n=%5', R.CurrentCompany() = CompanyName(), R.ReadIsolation(), R.AreFieldsLoaded(R.Txt), R.GetFilters(), R.Count()));
        R.Reset();
        if not R.Get(1) then begin
            R.Init();
            R.Id := 1;
            R.Insert();
        end;
        R.Get(1);
        T.Append(StrSubstNo(' get=%1/%2', R.Total, R.AreFieldsLoaded(R.Txt)));
        exit(T.ToText());
    end;
}

interface "BVC Take"
{
    procedure Stored(R: Record "BVC Row");
    procedure Temp(R: Record "BVC Row" temporary);
    procedure Pair(var Given: Record "BVC Row"; Got: Record "BVC Row");
}

codeunit 50101 "BVC Taker" implements "BVC Take"
{
    var
        Log: Codeunit "BVC Log";

    procedure Stored(R: Record "BVC Row")
    begin
        Log.Add('oth', Log.Describe(R));
    end;

    procedure Temp(R: Record "BVC Row" temporary)
    begin
        Log.Add('oth', Log.Describe(R));
    end;

    procedure Pair(var Given: Record "BVC Row"; Got: Record "BVC Row")
    begin
        Given.Txt += '+';
        Log.Raw('got=' + Got.Txt);
    end;
}

codeunit 50102 "BVC Events"
{
    [IntegrationEvent(false, false)]
    procedure OnStored(Got: Record "BVC Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnTemp(Got: Record "BVC Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnDeclaredTemp(Got: Record "BVC Row" temporary)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnVarStored(var Got: Record "BVC Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnVarTemp(var Got: Record "BVC Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnBuffer(Got: Record "BVC Buffer")
    begin
    end;

    // The live source: every subscriber adds one '+' to the caller's record and reads its by-value record.
    [IntegrationEvent(false, false)]
    procedure OnPair(var Given: Record "BVC Row"; Got: Record "BVC Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnPairTemp(var Given: Record "BVC Row"; Got: Record "BVC Row")
    begin
    end;

    [BusinessEvent(false)]
    procedure OnPairBusiness(var Given: Record "BVC Row"; Got: Record "BVC Row")
    begin
    end;

    [InternalEvent(false)]
    procedure OnPairInternal(var Given: Record "BVC Row"; Got: Record "BVC Row")
    begin
    end;

    [IntegrationEvent(false, false, true)]
    procedure OnPairIsolated(var Given: Record "BVC Row"; Got: Record "BVC Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnPairManual(var Given: Record "BVC Row"; Got: Record "BVC Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnMode(var Given: Record "BVC Row"; Got: Record "BVC Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnModeTemp(var Given: Record "BVC Row"; Got: Record "BVC Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnGotOnly(Got: Record "BVC Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnOwnCopy(Got: Record "BVC Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnVariant(var Given: Record "BVC Row"; Got: Variant)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnArray(var Given: array[2] of Record "BVC Row"; Got: array[2] of Record "BVC Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnIntArray(var Given: array[2] of Integer; Got: array[2] of Integer)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnInt(var Given: Integer; Got: Integer)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnText(var Given: Text; Got: Text)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnIntVariant(var Given: Integer; Got: Variant)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnVarPublisher(var Given: Record "BVC Row")
    begin
    end;

    procedure Forward(R: Record "BVC Row"): Text
    begin
        OnPair(R, R);
        exit(R.Txt);
    end;
}

codeunit 50103 "BVC Sender"
{
    var
        Own: Record "BVC Row";

    procedure SetTxt(Value: Text[30])
    begin
        Own.Txt := Value;
    end;

    procedure GetTxt(): Text[30]
    begin
        exit(Own.Txt);
    end;

    procedure Raise()
    begin
        OnSender(Own);
    end;

    [IntegrationEvent(true, false)]
    local procedure OnSender(Got: Record "BVC Row")
    begin
    end;
}

report 50100 "BVC Report"
{
    UseRequestPage = false;
    ProcessingOnly = true;

    /// A caller of this kind of object hands the record on by value.
    procedure Hand(var Row: Record "BVC Row")
    var
        Taker: Codeunit "BVC Taker";
        Other: Record "BVC Row";
    begin
        Taker.Stored(Row);
        // Direct, not through the interface as in the other callers: a report procedure that calls an interface is
        // refused (crates/al-vm/src/caller_writes.rs). The callee and its log entry are the same.
        Taker.Stored(Row);
        Other.TakeStored(Row);
    end;

    procedure Raise(var S: Record "BVC Row")
    begin
        OnRep(S, S);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRep(var Given: Record "BVC Row"; Got: Record "BVC Row")
    begin
    end;

    procedure TakeStored(R: Record "BVC Row")
    var
        Log: Codeunit "BVC Log";
    begin
        Log.Add('rep', Log.Describe(R));
    end;

    procedure TakeTemp(R: Record "BVC Row" temporary)
    var
        Log: Codeunit "BVC Log";
    begin
        Log.Add('rep', Log.Describe(R));
    end;
}

page 50100 "BVC Page"
{
    SourceTable = "BVC Row";

    /// A caller of this kind of object hands the record on by value.
    procedure Hand(var Row: Record "BVC Row")
    var
        Taker: Codeunit "BVC Taker";
        Other: Record "BVC Row";
        Take: Interface "BVC Take";
    begin
        Take := Taker;
        Taker.Stored(Row);
        Take.Stored(Row);
        Other.TakeStored(Row);
    end;

    procedure Raise(var S: Record "BVC Row")
    begin
        OnPag(S, S);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPag(var Given: Record "BVC Row"; Got: Record "BVC Row")
    begin
    end;

    procedure TakeStored(R: Record "BVC Row")
    var
        Log: Codeunit "BVC Log";
    begin
        Log.Add('pag', Log.Describe(R));
    end;

    procedure TakeTemp(R: Record "BVC Row" temporary)
    var
        Log: Codeunit "BVC Log";
    begin
        Log.Add('pag', Log.Describe(R));
    end;
}
