table 50100 "NG1 Row"
{
    fields { field(1; Id; Integer) { } field(2; Flag; Boolean) { } }
    keys { key(PK; Id) { } }
}

table 50101 "NG1 Host"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Cnt; Integer) { FieldClass = FlowField; CalcFormula = count("NG1 Row"); }
    }
    keys { key(PK; Id) { } }
}

table 50102 "NG1 Own"
{
    fields { field(1; Id; Integer) { } field(2; Flag; Boolean) { } }
    keys { key(PK; Id) { } }
}

codeunit 50100 "NG1 Lib"
{
    procedure Fill()
    var
        R: Record "NG1 Own";
        I: Integer;
    begin
        for I := 1 to 5 do begin
            R.Id := I;
            R.Flag := I mod 2 = 0;
            if not R.Insert() then;
        end;
    end;

    procedure ReadPastTheSet(): Integer
    var
        R, Holder : Record "NG1 Row";
        H: Record "NG1 Host";
        I: Integer;
    begin
        for I := 1 to 5 do begin
            R.Id := I;
            R.Flag := I mod 2 = 0;
            if not R.Insert() then;
        end;
        Holder.FilterGroup(1);
        Holder.SetRange(Flag, true);
        Holder.FilterGroup(0);
        H.Id := 1;
        if not H.Insert() then;
        H.CalcFields(Cnt);
        exit(H.Cnt);
    end;

    procedure SetAndCount()
    var
        Holder, Other : Record "NG1 Own";
    begin
        Fill();
        Holder.FilterGroup(1);
        Holder.SetRange(Flag, true);
        Holder.FilterGroup(0);
        if Other.Count() <> 2 then
            Error('count %1', Other.Count());
    end;
}

codeunit 50101 "NG1 Keeper"
{
    SingleInstance = true;

    var
        N: Integer;

    procedure Set(V: Integer)
    begin
        N := V;
    end;

    procedure Get(): Integer
    begin
        exit(N);
    end;
}

codeunit 50110 "NG1 A Reads"
{
    Subtype = Test;

    // The set of this codeunit's table stands when the next codeunit begins, and the single instance holds the value.
    [Test]
    procedure ReadsPastTheSet()
    var
        Lib: Codeunit "NG1 Lib";
        Keeper: Codeunit "NG1 Keeper";
    begin
        Keeper.Set(Lib.ReadPastTheSet());
    end;

    // One codeunit: refused on both sides.
    [Test]
    procedure CallInTheSameCodeunit()
    var
        Lib: Codeunit "NG1 Lib";
    begin
        Lib.SetAndCount();
    end;
}

codeunit 50111 "NG1 B Calls"
{
    Subtype = Test;

    [Test]
    procedure CallOnAnotherTable()
    var
        Lib: Codeunit "NG1 Lib";
    begin
        Lib.SetAndCount();
    end;

    [Test]
    procedure UsesTheKeptValueWithoutACall()
    var
        Keeper: Codeunit "NG1 Keeper";
    begin
        if Keeper.Get() = 0 then
            Error('nothing kept');
    end;

    // The filter set of the codeunit before still moves: another variable reads it.
    [Test]
    procedure ReadsTheMovedSet()
    var
        R, Other : Record "NG1 Row";
    begin
        R.Id := 1;
        R.Insert();
        R.Id := 2;
        R.Flag := true;
        R.Insert();
        if Other.Count() <> 1 then
            Error('count %1', Other.Count());
    end;

    // A read past the set after the call, in one test.
    [Test]
    procedure CallThenReadPastTheSet()
    var
        Lib: Codeunit "NG1 Lib";
    begin
        Lib.SetAndCount();
        Lib.ReadPastTheSet();
    end;

    // The read counts for the rest of this codeunit.
    [Test]
    procedure ReadPastTheSetAgain()
    var
        Lib: Codeunit "NG1 Lib";
    begin
        Lib.ReadPastTheSet();
    end;

    [Test]
    procedure XCallAfterTheReadOfThisCodeunit()
    var
        Lib: Codeunit "NG1 Lib";
    begin
        Lib.SetAndCount();
    end;
}

codeunit 50112 "NG1 C Calls"
{
    Subtype = Test;

    [Test]
    procedure CallTwoCodeunitsLater()
    var
        Lib: Codeunit "NG1 Lib";
    begin
        Lib.SetAndCount();
    end;
}
