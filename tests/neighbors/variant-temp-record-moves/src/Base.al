table 50100 "P Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Amount; Decimal) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(K2; Amount) { }
    }
}

table 50101 "P TempType"
{
    TableType = Temporary;
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Amount; Decimal) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

interface "P Src"
{
    procedure Build(N: Integer): Variant;
}

codeunit 50100 "P Builder" implements "P Src"
{
    var
        Held: Variant;
        Glob: Record "P Row" temporary;

    procedure Build(N: Integer): Variant
    var
        Tmp: Record "P Row" temporary;
        i: Integer;
    begin
        for i := 1 to N do begin
            Tmp.Id := i;
            Tmp.Amount := 10 * i;
            Tmp.Insert();
        end;
        Tmp.SetRange(Id, 1, 99);
        Tmp.Get(2);
        exit(Tmp);
    end;

    procedure BuildState(): Variant
    var
        Tmp: Record "P Row" temporary;
        i: Integer;
    begin
        for i := 1 to 4 do begin
            Tmp.Id := i;
            Tmp.Amount := 100 - i;
            Tmp.Insert();
        end;
        Tmp.FilterGroup(2);
        Tmp.SetFilter(Id, '<>4');
        Tmp.FilterGroup(0);
        Tmp.SetCurrentKey(Amount);
        Tmp.Ascending(false);
        Tmp.Get(1);
        Tmp.Mark(true);
        Tmp.Get(3);
        Tmp.Mark(true);
        Tmp.MarkedOnly(true);
        exit(Tmp);
    end;

    procedure BuildTempType(): Variant
    var
        Tmp: Record "P TempType";
    begin
        Tmp.Id := 1;
        Tmp.Insert();
        Tmp.Id := 2;
        Tmp.Insert();
        exit(Tmp);
    end;

    procedure Hold()
    begin
        Held := Build(3);
    end;

    procedure GetHeld(): Variant
    begin
        exit(Held);
    end;

    procedure HeldFacts(): Text
    var
        O: Codeunit "P Obs";
    begin
        exit(O.One(Held));
    end;

    procedure SeedGlob()
    begin
        Glob.Id := 1;
        Glob.Insert();
        Glob.Id := 2;
        Glob.Insert();
    end;

    procedure GetGlob(): Variant
    begin
        exit(Glob);
    end;

    procedure GlobCount(): Text
    begin
        exit(Format(Glob.Count()));
    end;

    procedure Echo(P: Variant): Variant
    begin
        exit(P);
    end;

    procedure EchoVar(var P: Variant): Variant
    begin
        exit(P);
    end;

    procedure ViaLocal(): Variant
    var
        W: Variant;
    begin
        W := Build(3);
        exit(W);
    end;
}

codeunit 50101 "P Obs"
{
    procedure One(V: Variant): Text
    var
        R: RecordRef;
    begin
        if not V.IsRecord() then
            exit('norec');
        R.GetTable(V);
        exit('n=' + Format(R.Count()) + ' t=' + Format(R.IsTemporary()) + ' pos=' + Format(R.Field(1).Value) + ' view=' + R.GetView(false));
    end;

    procedure N(V: Variant): Text
    var
        R: RecordRef;
    begin
        if not V.IsRecord() then
            exit('norec');
        R.GetTable(V);
        exit(Format(R.Count()));
    end;

    procedure Ins(V: Variant; NewId: Integer)
    var
        R: RecordRef;
    begin
        R.GetTable(V);
        R.Init();
        R.Field(1).Value := NewId;
        R.Insert();
    end;

    // New is the target of the move, Old its source. Writes through both, then clears Old.
    procedure Two(var New: Variant; var Old: Variant) T: Text
    begin
        T := 'new[' + One(New) + '] old[' + One(Old) + ']';
        Ins(New, 11);
        T += ' insNew(old=' + N(Old) + ',new=' + N(New) + ')';
        Ins(Old, 12);
        T += ' insOld(new=' + N(New) + ',old=' + N(Old) + ')';
        Clear(Old);
        T += ' clrOld(new=' + N(New) + ')';
    end;
}

codeunit 50102 "P Events"
{
    [IntegrationEvent(false, false)]
    procedure OnRec(var TempRows: Record "P Row" temporary; var T: Text)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnVar(var V: Variant; var T: Text)
    begin
    end;
}

codeunit 50103 "P Sub"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"P Events", OnRec, '', false, false)]
    local procedure HandleRec(var TempRows: Record "P Row" temporary; var T: Text)
    var
        C: Integer;
    begin
        C := TempRows.Count();
        T += 'sub(n=' + Format(C) + ' f=' + TempRows.GetFilters() + ' pos=' + Format(TempRows.Id);
        TempRows.Id := 21;
        TempRows.Insert();
        TempRows.SetRange(Id, 21);
        T += ')';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"P Events", OnVar, '', false, false)]
    local procedure HandleVar(var V: Variant; var T: Text)
    var
        L: Variant;
        O: Codeunit "P Obs";
    begin
        L := V;
        T += 'subvar[' + O.One(L) + ']';
        O.Ins(L, 22);
        T += ' v=' + O.N(V);
    end;
}
