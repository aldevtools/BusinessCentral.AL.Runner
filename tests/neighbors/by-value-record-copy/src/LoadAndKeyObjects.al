/// Objects of LoadAndKeyTests.al: the loaded fields and the key of a record handed by value.
table 50130 "BVL Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Txt; Text[30]) { }
        field(3; Qty; Integer) { }
        field(4; Cat; Integer) { }
        field(5; Total; Integer) { FieldClass = FlowField; CalcFormula = count("BVL Row"); }
    }
    keys { key(PK; Id) { Clustered = true; } key(Q; Qty, Cat) { } }

    /// A caller of this kind of object hands the record on by value to a procedure of each kind of object.
    procedure Hand(var Row: Record "BVL Row")
    var
        Log: Codeunit "BVL Log";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Take := Taker;
        if Log.AsksLoad() then begin
            Log.At('cu');
            Taker.TakeLoad(Row);
            Log.At('ifc');
            Take.TakeLoad(Row);
            Log.At('tab');
            Other.TakeLoad(Row);
            Log.At('rep');
            Rep.TakeLoad(Row);
            Log.At('pag');
            Pag.TakeLoad(Row);
        end else begin
            Log.At('cu');
            Taker.TakeLook(Row);
            Log.At('ifc');
            Take.TakeLook(Row);
            Log.At('tab');
            Other.TakeLook(Row);
            Log.At('rep');
            Rep.TakeLook(Row);
            Log.At('pag');
            Pag.TakeLook(Row);
        end;
    end;

    procedure TakeLoad(R: Record "BVL Row")
    var
        Log: Codeunit "BVL Log";
    begin
        Log.Load(R);
    end;

    procedure TakeLook(R: Record "BVL Row")
    var
        Log: Codeunit "BVL Log";
    begin
        Log.Look(R);
    end;
}

table 50131 "BVL Other"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }

    /// A caller of this kind of object hands the record on by value to a procedure of each kind of object.
    procedure Hand(var Row: Record "BVL Row")
    var
        Log: Codeunit "BVL Log";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Take := Taker;
        if Log.AsksLoad() then begin
            Log.At('cu');
            Taker.TakeLoad(Row);
            Log.At('ifc');
            Take.TakeLoad(Row);
            Log.At('tab');
            Other.TakeLoad(Row);
            Log.At('rep');
            Rep.TakeLoad(Row);
            Log.At('pag');
            Pag.TakeLoad(Row);
        end else begin
            Log.At('cu');
            Taker.TakeLook(Row);
            Log.At('ifc');
            Take.TakeLook(Row);
            Log.At('tab');
            Other.TakeLook(Row);
            Log.At('rep');
            Rep.TakeLook(Row);
            Log.At('pag');
            Pag.TakeLook(Row);
        end;
    end;
}

codeunit 50130 "BVL Log"
{
    SingleInstance = true;

    var
        Slot: Text;
        Last: Text;
        Lines: Text;
        Mode: Integer;
        LoadAsked: Boolean;

    procedure Start(NewMode: Integer; NewLoadAsked: Boolean)
    begin
        Slot := '';
        Last := '';
        Lines := '';
        Mode := NewMode;
        LoadAsked := NewLoadAsked;
    end;

    procedure GetMode(): Integer
    begin
        exit(Mode);
    end;

    procedure SetMode(NewMode: Integer)
    begin
        Mode := NewMode;
    end;

    procedure AsksLoad(): Boolean
    begin
        exit(LoadAsked);
    end;

    procedure At(NewSlot: Text)
    begin
        Slot := NewSlot;
    end;

    /// One entry per callee; `=` says that it saw what the callee before it saw.
    procedure Add(Value: Text)
    begin
        if Value = Last then
            Lines += ' ' + Slot + '='
        else
            Lines += ' ' + Slot + ':' + Value;
        Last := Value;
    end;

    procedure Part()
    begin
        Lines += ' |';
        Last := '';
    end;

    procedure All(): Text
    begin
        exit(DelChr(Lines, '<', ' '));
    end;

    /// Whether Txt is loaded: as handed (h), after a Get of another row (g), after FindSet (f) and Next (n). Mode 1 gets last.
    procedure Load(var R: Record "BVL Row")
    var
        T: Text;
    begin
        T := 'h' + YesNo(R);
        if Mode = 0 then begin
            R.Get(2);
            T += ' g' + YesNo(R);
        end;
        if R.FindSet() then;
        T += ' f' + YesNo(R);
        if R.Next() <> 0 then;
        T += ' n' + YesNo(R);
        if Mode = 1 then begin
            R.Get(2);
            T += ' g' + YesNo(R);
        end;
        Add('[' + T + ' ' + R.Txt + ']');
    end;

    local procedure YesNo(var R: Record "BVL Row"): Text
    begin
        if R.AreFieldsLoaded(R.Txt) then
            exit('+');
        exit('-');
    end;

    /// The view of the copy, and the rows it reads in their order.
    procedure Look(var R: Record "BVL Row")
    var
        T: Text;
    begin
        T := StrSubstNo('id=%1 tmp=%2 grp=%3 key=%4', R.Id, R.IsTemporary(), R.FilterGroup(), R.CurrentKey());
        T += StrSubstNo(' asc=%1 mo=%2 mk=%3 iso=%4', R.Ascending(), R.MarkedOnly(), R.Mark(), R.ReadIsolation());
        R.FilterGroup(0);
        T += StrSubstNo(' f0={%1}', R.GetFilters());
        R.FilterGroup(2);
        T += StrSubstNo(' f2={%1}', R.GetFilters());
        R.FilterGroup(4);
        T += StrSubstNo(' f4={%1}', R.GetFilters());
        R.FilterGroup(0);
        T += ' ld' + YesNo(R) + ' rows=';
        if R.FindSet() then
            repeat
                T += Format(R.Id);
            until R.Next() = 0;
        Add('[' + T + YesNo(R) + ']');
    end;
}

interface "BVL Take"
{
    procedure TakeLoad(R: Record "BVL Row");
    procedure TakeLook(R: Record "BVL Row");
}

codeunit 50131 "BVL Taker" implements "BVL Take"
{
    var
        Log: Codeunit "BVL Log";

    procedure TakeLoad(R: Record "BVL Row")
    begin
        Log.Load(R);
    end;

    procedure TakeLook(R: Record "BVL Row")
    begin
        Log.Look(R);
    end;
}

codeunit 50132 "BVL Hander"
{
    /// A caller of this kind of object hands the record on by value to a procedure of each kind of object.
    procedure Hand(var Row: Record "BVL Row")
    var
        Log: Codeunit "BVL Log";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Take := Taker;
        if Log.AsksLoad() then begin
            Log.At('cu');
            Taker.TakeLoad(Row);
            Log.At('ifc');
            Take.TakeLoad(Row);
            Log.At('tab');
            Other.TakeLoad(Row);
            Log.At('rep');
            Rep.TakeLoad(Row);
            Log.At('pag');
            Pag.TakeLoad(Row);
        end else begin
            Log.At('cu');
            Taker.TakeLook(Row);
            Log.At('ifc');
            Take.TakeLook(Row);
            Log.At('tab');
            Other.TakeLook(Row);
            Log.At('rep');
            Rep.TakeLook(Row);
            Log.At('pag');
            Pag.TakeLook(Row);
        end;
    end;
}

report 50130 "BVL Report"
{
    UseRequestPage = false;
    ProcessingOnly = true;

    /// A caller of this kind of object hands the record on by value to a procedure of each kind of object.
    procedure Hand(var Row: Record "BVL Row")
    var
        Log: Codeunit "BVL Log";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
    begin
        if Log.AsksLoad() then begin
            Log.At('cu');
            Taker.TakeLoad(Row);
            Log.At('tab');
            Other.TakeLoad(Row);
            Log.At('rep');
            Rep.TakeLoad(Row);
            Log.At('pag');
            Pag.TakeLoad(Row);
        end else begin
            Log.At('cu');
            Taker.TakeLook(Row);
            Log.At('tab');
            Other.TakeLook(Row);
            Log.At('rep');
            Rep.TakeLook(Row);
            Log.At('pag');
            Pag.TakeLook(Row);
        end;
    end;

    procedure TakeLoad(R: Record "BVL Row")
    var
        Log: Codeunit "BVL Log";
    begin
        Log.Load(R);
    end;

    procedure TakeLook(R: Record "BVL Row")
    var
        Log: Codeunit "BVL Log";
    begin
        Log.Look(R);
    end;
}

page 50130 "BVL Page"
{
    SourceTable = "BVL Row";

    /// A caller of this kind of object hands the record on by value to a procedure of each kind of object.
    procedure Hand(var Row: Record "BVL Row")
    var
        Log: Codeunit "BVL Log";
        Taker: Codeunit "BVL Taker";
        Other: Record "BVL Row";
        Rep: Report "BVL Report";
        Pag: Page "BVL Page";
        Take: Interface "BVL Take";
    begin
        Take := Taker;
        if Log.AsksLoad() then begin
            Log.At('cu');
            Taker.TakeLoad(Row);
            Log.At('ifc');
            Take.TakeLoad(Row);
            Log.At('tab');
            Other.TakeLoad(Row);
            Log.At('rep');
            Rep.TakeLoad(Row);
            Log.At('pag');
            Pag.TakeLoad(Row);
        end else begin
            Log.At('cu');
            Taker.TakeLook(Row);
            Log.At('ifc');
            Take.TakeLook(Row);
            Log.At('tab');
            Other.TakeLook(Row);
            Log.At('rep');
            Rep.TakeLook(Row);
            Log.At('pag');
            Pag.TakeLook(Row);
        end;
    end;

    procedure TakeLoad(R: Record "BVL Row")
    var
        Log: Codeunit "BVL Log";
    begin
        Log.Load(R);
    end;

    procedure TakeLook(R: Record "BVL Row")
    var
        Log: Codeunit "BVL Log";
    begin
        Log.Look(R);
    end;
}

codeunit 50133 "BVL Events"
{
    procedure Raise(var Row: Record "BVL Row")
    begin
        OnRow(Row, Row);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRow(var Given: Record "BVL Row"; Got: Record "BVL Row")
    begin
    end;
}

codeunit 50134 "BVL Sub A"
{
    var
        Log: Codeunit "BVL Log";

    /// Changes which fields of the caller's record are loaded, not their values.
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVL Events", 'OnRow', '', false, false)]
    local procedure Row(var Given: Record "BVL Row"; Got: Record "BVL Row")
    begin
        Log.At('A');
        Report(Got);
        case Log.GetMode() of
            1:
                begin
                    Given.SetLoadFields(Qty);
                    Given.Get(1);
                end;
            2:
                begin
                    Given.SetLoadFields();
                    Given.Get(1);
                end;
            3:
                Given.LoadFields(Txt);
            4:
                Given.SetLoadFields(Qty);
        end;
    end;

    local procedure Report(var Got: Record "BVL Row")
    begin
        if Got.AreFieldsLoaded(Got.Txt) then
            Log.Add('+')
        else
            Log.Add('-');
    end;
}

codeunit 50135 "BVL Sub B"
{
    var
        Log: Codeunit "BVL Log";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVL Events", 'OnRow', '', false, false)]
    local procedure Row(var Given: Record "BVL Row"; Got: Record "BVL Row")
    begin
        Log.At('B');
        Log.Load(Got);
    end;
}
