// A record handed on by value from an OnValidate that a Validate statement started, with SetLoadFields or SetAutoCalcFields
// (review round 2, HIGH 1). Every expected text is what a local Business Central of the 28 series gave. The four cells of a
// stored row with SetLoadFields are left out: the trigger's read of the validated field loads the whole row here.

table 50160 "BVV Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Txt; Text[30]) { }
        field(3; Qty; Integer) { }
        field(4; Note; Text[30]) { }
        field(5; Total; Integer) { FieldClass = FlowField; CalcFormula = sum("BVV Row".Qty where(Id = field(Id))); }
        field(6; Route; Integer)
        {
            trigger OnValidate()
            var
                Taker: Codeunit "BVV Taker";
            begin
                if Route = 1 then
                    Taker.Take(Rec)
                else
                    TakeHere(Rec);
            end;
        }
    }
    keys { key(PK; Id) { Clustered = true; } }

    procedure TakeHere(R: Record "BVV Row")
    var
        Taker: Codeunit "BVV Taker";
    begin
        Taker.Look(R);
    end;
}

codeunit 50160 "BVV Taker"
{
    SingleInstance = true;

    var
        Seen: Text;

    procedure Take(R: Record "BVV Row")
    begin
        Look(R);
    end;

    /// The loaded fields of the copy, then those and the FlowField after a Get of a row the caller did not read.
    procedure Look(var R: Record "BVV Row")
    begin
        Seen := 'ld=' + Loaded(R) + ' id=' + Format(R.Id);
        if R.Get(3) then
            Seen += ' get:' + Loaded(R) + ' tot=' + Format(R.Total);
    end;

    procedure All(): Text
    begin
        exit(Seen);
    end;

    local procedure Loaded(var R: Record "BVV Row") T: Text
    begin
        if R.AreFieldsLoaded(Txt) then
            T += 'T';
        if R.AreFieldsLoaded(Qty) then
            T += 'Q';
        if R.AreFieldsLoaded(Note) then
            T += 'N';
    end;
}

codeunit 50161 "BVV Validate Tests"
{
    Subtype = Test;

    [Test]
    procedure Validate_Temp_Load_Codeunit()
    var
        Row: Record "BVV Row" temporary;
        Taker: Codeunit "BVV Taker";
    begin
        Start();
        Fill(Row);
        Row.SetLoadFields(Txt);
        Row.Get(1);
        Row.Validate(Route, 1);
        Check('ld=TQN id=1 get:TQN tot=0', Taker.All());
    end;

    [Test]
    procedure Validate_Temp_Load_OwnProc()
    var
        Row: Record "BVV Row" temporary;
        Taker: Codeunit "BVV Taker";
    begin
        Start();
        Fill(Row);
        Row.SetLoadFields(Txt);
        Row.Get(1);
        Row.Validate(Route, 2);
        Check('ld=TQN id=1 get:TQN tot=0', Taker.All());
    end;

    [Test]
    procedure Validate_Temp_AutoCalc_Codeunit()
    var
        Row: Record "BVV Row" temporary;
        Taker: Codeunit "BVV Taker";
    begin
        Start();
        Fill(Row);
        Row.SetAutoCalcFields(Total);
        Row.Get(1);
        Row.Validate(Route, 1);
        Check('ld=TQN id=1 get:TQN tot=0', Taker.All());
    end;

    [Test]
    procedure Validate_Temp_AutoCalc_OwnProc()
    var
        Row: Record "BVV Row" temporary;
        Taker: Codeunit "BVV Taker";
    begin
        Start();
        Fill(Row);
        Row.SetAutoCalcFields(Total);
        Row.Get(1);
        Row.Validate(Route, 2);
        Check('ld=TQN id=1 get:TQN tot=0', Taker.All());
    end;

    [Test]
    procedure Validate_Temp_LoadFiltered_Codeunit()
    var
        Row: Record "BVV Row" temporary;
        Taker: Codeunit "BVV Taker";
    begin
        Start();
        Fill(Row);
        Row.SetLoadFields(Txt);
        Row.SetRange(Id, 1, 2);
        Row.Get(1);
        Row.Validate(Route, 1);
        Check('ld=TQN id=1 get:TQN tot=0', Taker.All());
    end;

    [Test]
    procedure Validate_Temp_LoadFiltered_OwnProc()
    var
        Row: Record "BVV Row" temporary;
        Taker: Codeunit "BVV Taker";
    begin
        Start();
        Fill(Row);
        Row.SetLoadFields(Txt);
        Row.SetRange(Id, 1, 2);
        Row.Get(1);
        Row.Validate(Route, 2);
        Check('ld=TQN id=1 get:TQN tot=0', Taker.All());
    end;

    [Test]
    procedure Validate_Stored_AutoCalc_Codeunit()
    var
        Row: Record "BVV Row";
        Taker: Codeunit "BVV Taker";
    begin
        Start();
        Row.SetAutoCalcFields(Total);
        Row.Get(1);
        Row.Validate(Route, 1);
        Check('ld=TQN id=1 get:TQN tot=0', Taker.All());
    end;

    [Test]
    procedure Validate_Stored_AutoCalc_OwnProc()
    var
        Row: Record "BVV Row";
        Taker: Codeunit "BVV Taker";
    begin
        Start();
        Row.SetAutoCalcFields(Total);
        Row.Get(1);
        Row.Validate(Route, 2);
        Check('ld=TQN id=1 get:TQN tot=0', Taker.All());
    end;

    local procedure Check(Expected: Text; Got: Text)
    begin
        if Expected <> Got then
            Error('expected %1, got %2', Expected, Got);
    end;

    local procedure Start()
    var
        Row: Record "BVV Row";
    begin
        Row.DeleteAll();
        Fill(Row);
        SelectLatestVersion();
    end;

    local procedure Fill(var Row: Record "BVV Row")
    var
        I: Integer;
    begin
        for I := 1 to 3 do begin
            Row.Id := I;
            Row.Txt := 'row' + Format(I);
            Row.Qty := 10 * I;
            Row.Note := 'note' + Format(I);
            Row.Insert();
        end;
    end;
}
