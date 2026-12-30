// Filters that leave one value of a primary key field, under a lookup FlowField key. No BC cell is served here: a key that
// ran before the lookup keys were followed gives the result it gave then, and any other key refuses the find and Next.
// Every table has the same fields; only the primary key differs. The looked up numbers lie below, at and above the blank value.

table 75980 "LOK Setup"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(10; T; Text[20]) { }
        field(11; N; Integer) { }
        field(12; D; Decimal) { }
        field(13; B; Boolean) { }
        field(14; W; Date) { }
        field(15; C; Code[20]) { }
        field(16; S; DateTime) { }
    }
    keys { key(PK; "Code") { } }
}

table 75981 "LOK Integer Line"
{
    fields
    {
        field(1; Kind; Integer) { }
        field(2; Doc; Code[20]) { }
        field(3; Line; Integer) { }
        field(4; "Setup Code"; Code[10]) { }
        field(5; Stored; Integer) { }
        field(10; T; Text[20]) { FieldClass = FlowField; CalcFormula = lookup("LOK Setup".T where("Code" = field("Setup Code"))); }
        field(11; N; Integer) { FieldClass = FlowField; CalcFormula = lookup("LOK Setup".N where("Code" = field("Setup Code"))); }
        field(12; D; Decimal) { FieldClass = FlowField; CalcFormula = lookup("LOK Setup".D where("Code" = field("Setup Code"))); }
        field(13; B; Boolean) { FieldClass = FlowField; CalcFormula = lookup("LOK Setup".B where("Code" = field("Setup Code"))); }
        field(14; W; Date) { FieldClass = FlowField; CalcFormula = lookup("LOK Setup".W where("Code" = field("Setup Code"))); }
        field(15; C; Code[20]) { FieldClass = FlowField; CalcFormula = lookup("LOK Setup".C where("Code" = field("Setup Code"))); }
        field(16; S; DateTime) { FieldClass = FlowField; CalcFormula = lookup("LOK Setup".S where("Code" = field("Setup Code"))); }
    }
    keys { key(PK; Line) { } }
}

table 75982 "LOK Code Line"
{
    fields
    {
        field(1; Kind; Integer) { }
        field(2; Doc; Code[20]) { }
        field(3; Line; Integer) { }
        field(4; "Setup Code"; Code[10]) { }
        field(5; Stored; Integer) { }
        field(10; T; Text[20]) { FieldClass = FlowField; CalcFormula = lookup("LOK Setup".T where("Code" = field("Setup Code"))); }
        field(11; N; Integer) { FieldClass = FlowField; CalcFormula = lookup("LOK Setup".N where("Code" = field("Setup Code"))); }
        field(12; D; Decimal) { FieldClass = FlowField; CalcFormula = lookup("LOK Setup".D where("Code" = field("Setup Code"))); }
        field(13; B; Boolean) { FieldClass = FlowField; CalcFormula = lookup("LOK Setup".B where("Code" = field("Setup Code"))); }
        field(14; W; Date) { FieldClass = FlowField; CalcFormula = lookup("LOK Setup".W where("Code" = field("Setup Code"))); }
        field(15; C; Code[20]) { FieldClass = FlowField; CalcFormula = lookup("LOK Setup".C where("Code" = field("Setup Code"))); }
    }
    keys { key(PK; Doc) { } }
}

table 75983 "LOK Two Line"
{
    fields
    {
        field(1; Kind; Integer) { }
        field(2; Doc; Code[20]) { }
        field(3; Line; Integer) { }
        field(4; "Setup Code"; Code[10]) { }
        field(5; Stored; Integer) { }
        field(10; T; Text[20]) { FieldClass = FlowField; CalcFormula = lookup("LOK Setup".T where("Code" = field("Setup Code"))); }
        field(11; N; Integer) { FieldClass = FlowField; CalcFormula = lookup("LOK Setup".N where("Code" = field("Setup Code"))); }
        field(12; D; Decimal) { FieldClass = FlowField; CalcFormula = lookup("LOK Setup".D where("Code" = field("Setup Code"))); }
        field(13; B; Boolean) { FieldClass = FlowField; CalcFormula = lookup("LOK Setup".B where("Code" = field("Setup Code"))); }
        field(14; W; Date) { FieldClass = FlowField; CalcFormula = lookup("LOK Setup".W where("Code" = field("Setup Code"))); }
        field(15; C; Code[20]) { FieldClass = FlowField; CalcFormula = lookup("LOK Setup".C where("Code" = field("Setup Code"))); }
    }
    keys { key(PK; Doc, Line) { } }
}

table 75984 "LOK Three Line"
{
    fields
    {
        field(1; Kind; Integer) { }
        field(2; Doc; Code[20]) { }
        field(3; Line; Integer) { }
        field(4; "Setup Code"; Code[10]) { }
        field(5; Stored; Integer) { }
        field(10; T; Text[20]) { FieldClass = FlowField; CalcFormula = lookup("LOK Setup".T where("Code" = field("Setup Code"))); }
        field(11; N; Integer) { FieldClass = FlowField; CalcFormula = lookup("LOK Setup".N where("Code" = field("Setup Code"))); }
        field(12; D; Decimal) { FieldClass = FlowField; CalcFormula = lookup("LOK Setup".D where("Code" = field("Setup Code"))); }
        field(13; B; Boolean) { FieldClass = FlowField; CalcFormula = lookup("LOK Setup".B where("Code" = field("Setup Code"))); }
        field(14; W; Date) { FieldClass = FlowField; CalcFormula = lookup("LOK Setup".W where("Code" = field("Setup Code"))); }
        field(15; C; Code[20]) { FieldClass = FlowField; CalcFormula = lookup("LOK Setup".C where("Code" = field("Setup Code"))); }
    }
    keys { key(PK; Kind, Doc, Line) { } }
}

codeunit 75985 "LOK Tests"
{
    Subtype = Test;

    // Rows (Kind, Doc, Line, Setup): (1,A,1,LOW) (1,B,2,MID) (1,C,3,HIGH) and, where the primary key has Line, (1,C,4,LOW).
    local procedure Initialize()
    var
        S: Record "LOK Setup";
        Ref: RecordRef;
        TableNo: Integer;
    begin
        S.DeleteAll();
        for TableNo := Database::"LOK Integer Line" to Database::"LOK Three Line" do begin
            Ref.Open(TableNo);
            Ref.DeleteAll();
            Ref.Close();
        end;
        AddSetup('LOW', '', -5, false, 0D, 'A-1');
        AddSetup('MID', 'M', 0, true, 20260101D, 'M');
        AddSetup('HIGH', 'Z', 5, true, 20260201D, 'Z');
        for TableNo := Database::"LOK Integer Line" to Database::"LOK Three Line" do begin
            AddLine(TableNo, 'A', 1, 'LOW');
            AddLine(TableNo, 'B', 2, 'MID');
            AddLine(TableNo, 'C', 3, 'HIGH');
            if TableNo <> Database::"LOK Code Line" then
                AddLine(TableNo, 'C', 4, 'LOW');
        end;
    end;

    local procedure AddSetup(SetupCode: Code[10]; T: Text[20]; N: Integer; B: Boolean; W: Date; C: Code[20])
    var
        S: Record "LOK Setup";
    begin
        S."Code" := SetupCode;
        S.T := T;
        S.N := N;
        S.D := N;
        S.B := B;
        S.W := W;
        S.C := C;
        if W <> 0D then
            S.S := CreateDateTime(W, 120000T);
        S.Insert();
    end;

    local procedure AddLine(TableNo: Integer; Doc: Code[20]; Line: Integer; SetupCode: Code[10])
    var
        Ref: RecordRef;
    begin
        Ref.Open(TableNo);
        Ref.Field(1).Value := 1;
        Ref.Field(2).Value := Doc;
        Ref.Field(3).Value := Line;
        Ref.Field(4).Value := SetupCode;
        Ref.Insert();
    end;

    // Fields: the numbers of the filtered primary key fields. Row: 1 to 4.
    local procedure FilterRow(var Ref: RecordRef; Fields: Text; Row: Integer)
    begin
        if Fields.Contains('1') then
            Ref.Field(1).SetRange(1);
        if Fields.Contains('2') then
            Ref.Field(2).SetRange(CopyStr('ABCC', Row, 1));
        if Fields.Contains('3') then
            Ref.Field(3).SetRange(Row);
    end;

    local procedure FindBy(var Ref: RecordRef; Which: Text)
    begin
        case Which of
            'FindFirst': Ref.FindFirst();
            'FindSet': Ref.FindSet();
            'FindLast': Ref.FindLast();
            'Find-': Ref.Find('-');
            'Find+': Ref.Find('+');
        end;
    end;

    local procedure Between(var Ref: RecordRef; KeyField: Integer; Fields: Text; Row: Integer; Call: Text)
    var
        Ignored: Text;
    begin
        case Call of
            'SetAutoCalcFields': Ref.SetAutoCalcFields(KeyField);
            'GetFilters': Ignored := Ref.GetFilters();
            'Count': Ignored := Format(Ref.Count());
            'SetRange': FilterRow(Ref, Fields, Row);
            'Ascending': Ref.Ascending(true);
            'CalcFields': Ref.Field(KeyField).CalcField();
            'Next': Ref.Next();
        end;
    end;

    local procedure Walk(TableNo: Integer; KeyField: Integer; Fields: Text; Row: Integer; Which: Text; Call: Text; Step: Integer): Text
    var
        Ref: RecordRef;
        Found: Text;
        Steps: Integer;
    begin
        Ref.Open(TableNo);
        Ref.SetView('SORTING(' + Ref.Field(KeyField).Name() + ')');
        FilterRow(Ref, Fields, Row);
        FindBy(Ref, Which);
        Found := Format(Ref.Field(KeyField).Value(), 0, 9);
        Between(Ref, KeyField, Fields, Row, Call);
        Steps := Ref.Next(Step);
        exit(Found + ' ' + Format(Steps) + ' ' + Format(Ref.Field(KeyField).Value(), 0, 9));
    end;

    local procedure Looked(KeyField: Integer; Row: Integer): Text
    var
        S: Record "LOK Setup";
        Ref: RecordRef;
    begin
        S.Get(SelectStr(Row, 'LOW,MID,HIGH'));
        Ref.GetTable(S);
        exit(Format(Ref.Field(KeyField).Value(), 0, 9));
    end;

    // The find reads the looked up value and Next finds no other row, whatever ran in between.
    local procedure RefKeepsTheRow(TableNo: Integer; KeyField: Integer; Fields: Text)
    var
        Which: Text;
        Call: Text;
        Want: Text;
        Got: Text;
        Row: Integer;
        Step: Integer;
    begin
        Initialize();
        for Row := 1 to 3 do begin
            Want := Looked(KeyField, Row) + ' 0 ' + Looked(KeyField, Row);
            foreach Which in 'FindFirst,FindSet,FindLast,Find-,Find+'.Split(',') do
                foreach Call in ',SetAutoCalcFields,GetFilters,Count,SetRange,Ascending,CalcFields,Next'.Split(',') do
                    for Step := 0 to 1 do begin
                        Got := Walk(TableNo, KeyField, Fields, Row, Which, Call, 1 - 2 * Step);
                        if Got <> Want then
                            Error('row %1, %2, %3, Next(%4): %5, not %6', Row, Which, Call, 1 - 2 * Step, Got, Want);
                    end;
        end;
    end;

    [Test]
    procedure Ref_Integer_Text() begin RefKeepsTheRow(Database::"LOK Integer Line", 10, '3'); end;

    [Test]
    procedure Ref_Integer_Integer() begin RefKeepsTheRow(Database::"LOK Integer Line", 11, '3'); end;

    [Test]
    procedure Ref_Integer_Decimal() begin RefKeepsTheRow(Database::"LOK Integer Line", 12, '3'); end;

    [Test]
    procedure Ref_Integer_Boolean() begin RefKeepsTheRow(Database::"LOK Integer Line", 13, '3'); end;

    [Test]
    procedure Ref_Integer_Date() begin RefKeepsTheRow(Database::"LOK Integer Line", 14, '3'); end;

    [Test]
    procedure Ref_Code_Integer() begin RefKeepsTheRow(Database::"LOK Code Line", 11, '2'); end;

    [Test]
    procedure Ref_Two_Integer() begin RefKeepsTheRow(Database::"LOK Two Line", 11, '23'); end;

    [Test]
    procedure Ref_Three_Integer() begin RefKeepsTheRow(Database::"LOK Three Line", 11, '123'); end;

    [Test]
    procedure Ref_Three_Text() begin RefKeepsTheRow(Database::"LOK Three Line", 10, '123'); end;

    // The same for a Record variable.
    local procedure RecKeepsTheRow(KeyField: Integer)
    var
        Row: Integer;
        Way: Integer;
        Call: Text;
        Got: Text;
        Want: Text;
    begin
        Initialize();
        for Row := 1 to 3 do begin
            Want := Looked(KeyField, Row) + ' 0 ' + Looked(KeyField, Row);
            foreach Call in ',SetAutoCalcFields,GetFilters,SetRange,Init key,Next'.Split(',') do
                for Way := 0 to 3 do begin
                    Got := RecWalk(KeyField, Row, Way, Call);
                    if Got <> Want then
                        Error('row %1, way %2, %3: %4, not %5', Row, Way, Call, Got, Want);
                end;
        end;
    end;

    local procedure RecWalk(KeyField: Integer; Row: Integer; Way: Integer; Call: Text): Text
    var
        L: Record "LOK Integer Line";
        Found: Text;
        Steps: Integer;
    begin
        SetKey(L, KeyField);
        L.SetRange(Line, Row);
        if Way < 2 then
            L.FindFirst()
        else
            L.FindSet();
        Found := Show(L, KeyField);
        case Call of
            'SetAutoCalcFields':
                L.SetAutoCalcFields(T, N, D, B, W);
            'GetFilters':
                L.GetFilters();
            'SetRange':
                L.SetRange(Line, Row);
            'Init key':
                SetKey(L, KeyField);
            'Next':
                L.Next();
        end;
        if Way in [0, 2] then
            Steps := L.Next()
        else
            Steps := L.Next(-1);
        exit(Found + ' ' + Format(Steps) + ' ' + Show(L, KeyField));
    end;

    local procedure SetKey(var L: Record "LOK Integer Line"; KeyField: Integer)
    begin
        case KeyField of
            10: L.SetCurrentKey(T);
            11: L.SetCurrentKey(N);
            12: L.SetCurrentKey(D);
            13: L.SetCurrentKey(B);
            14: L.SetCurrentKey(W);
            15: L.SetCurrentKey(C);
            16: L.SetCurrentKey(S);
            5: L.SetCurrentKey(Stored, T);
        end;
    end;

    local procedure Show(L: Record "LOK Integer Line"; KeyField: Integer): Text
    begin
        case KeyField of
            10: exit(Format(L.T, 0, 9));
            11: exit(Format(L.N, 0, 9));
            12: exit(Format(L.D, 0, 9));
            13: exit(Format(L.B, 0, 9));
            14: exit(Format(L.W, 0, 9));
        end;
    end;

    [Test]
    procedure Rec_Text() begin RecKeepsTheRow(10); end;

    [Test]
    procedure Rec_Integer() begin RecKeepsTheRow(11); end;

    [Test]
    procedure Rec_Decimal() begin RecKeepsTheRow(12); end;

    [Test]
    procedure Rec_Boolean() begin RecKeepsTheRow(13); end;

    [Test]
    procedure Rec_Date() begin RecKeepsTheRow(14); end;

    // A composite primary key with a part of its fields filtered: the walk goes over the rows that are left, sorted.
    [Test]
    procedure Ref_Two_Integer_PartFiltered() begin RowsOfC(Database::"LOK Two Line", '2'); end;

    [Test]
    procedure Ref_Three_Integer_PartFiltered() begin RowsOfC(Database::"LOK Three Line", '12'); end;

    local procedure RowsOfC(TableNo: Integer; Fields: Text)
    var
        Got: Text;
    begin
        Initialize();
        Got := Walk(TableNo, 11, Fields, 3, 'FindFirst', '', 1) + '|' + Walk(TableNo, 11, Fields, 3, 'FindLast', '', -1);
        if Got <> '-5 1 5|5 -1 -5' then
            Error(Got);
    end;

    // Refused from here on, with the refusal of the key before it was followed.
    local procedure Refused(TableNo: Integer; KeyField: Integer; Fields: Text; Which: Text)
    begin
        Initialize();
        Error('ran: ' + Walk(TableNo, KeyField, Fields, 3, Which, '', 1));
    end;

    [Test]
    procedure Refused_Integer_Code_FindFirst() begin Refused(Database::"LOK Integer Line", 15, '3', 'FindFirst'); end;

    [Test]
    procedure Refused_Integer_Code_FindSet() begin Refused(Database::"LOK Integer Line", 15, '3', 'FindSet'); end;

    [Test]
    procedure Refused_Integer_DateTime_FindFirst() begin Refused(Database::"LOK Integer Line", 16, '3', 'FindFirst'); end;

    [Test]
    procedure Refused_Code_Code_FindFirst() begin Refused(Database::"LOK Code Line", 15, '2', 'FindFirst'); end;

    [Test]
    procedure Refused_Two_Code_FindFirst() begin Refused(Database::"LOK Two Line", 15, '23', 'FindFirst'); end;

    [Test]
    procedure Refused_Two_Code_FindSet() begin Refused(Database::"LOK Two Line", 15, '23', 'FindSet'); end;

    [Test]
    procedure Refused_Three_Code_FindFirst() begin Refused(Database::"LOK Three Line", 15, '123', 'FindFirst'); end;

    [Test]
    procedure Refused_Two_Code_PartFiltered() begin Refused(Database::"LOK Two Line", 15, '2', 'FindFirst'); end;

    [Test]
    procedure Refused_Three_Code_PartFiltered() begin Refused(Database::"LOK Three Line", 15, '12', 'FindSet'); end;

    [Test]
    procedure Refused_Rec_StoredFirst()
    var
        L: Record "LOK Integer Line";
    begin
        Initialize();
        SetKey(L, 5);
        L.SetRange(Line, 3);
        L.FindFirst();
        Error('ran: ' + L.T);
    end;

    // The filter comes after the find: Next refuses.
    [Test]
    procedure Refused_Rec_Code_FilterAfterTheFind()
    var
        L: Record "LOK Integer Line";
    begin
        Initialize();
        SetKey(L, 15);
        L.FindFirst();
        L.SetRange(Line, L.Line);
        Error('ran: ' + Format(L.Next()));
    end;

    // A write under such a filter keeps the refusal, under a key that ran before too.
    [Test]
    procedure Refused_Rec_Integer_Modify()
    var
        L: Record "LOK Integer Line";
    begin
        Initialize();
        SetKey(L, 11);
        L.SetRange(Line, 3);
        L.FindFirst();
        L.Modify();
        Error('ran: ' + Format(L.Next()));
    end;

    [Test]
    procedure Refused_Rec_Integer_Copy()
    var
        L: Record "LOK Integer Line";
        Other: Record "LOK Integer Line";
    begin
        Initialize();
        SetKey(L, 11);
        L.SetRange(Line, 3);
        Other.Copy(L);
        Other.FindFirst();
        Error('ran: ' + Format(Other.N));
    end;

    // The mark of the key goes with SetTable also when the filter was set on the RecordRef.
    [Test]
    procedure Refused_SetTable_FilteredRef()
    var
        L: Record "LOK Integer Line";
        Ref: RecordRef;
    begin
        Initialize();
        SetKey(L, 11);
        Ref.GetTable(L);
        Ref.Field(3).SetRange(3);
        Ref.SetTable(L);
        L.FindFirst();
        L.Modify();
        Error('ran: ' + Format(L.Next()));
    end;
}
