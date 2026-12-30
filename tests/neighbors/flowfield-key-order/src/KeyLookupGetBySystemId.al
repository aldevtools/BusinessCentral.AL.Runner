// RecordRef.GetBySystemId, then Next, on a ref keyed on a lookup FlowField (runner PR 12237, review round 4).

table 71594 "REC GBS Source"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; "Group Code"; Code[20]) { }
        field(3; "Group Text"; Text[20]) { }
        field(4; "Group No."; Integer) { }
        field(5; "Group Amount"; Decimal) { }
        field(6; "Group Flag"; Boolean) { }
        field(7; "Group Date"; Date) { }
        field(8; "Group Time"; DateTime) { }
    }

    keys { key(PK; "Line No.") { Clustered = true; } }
}

table 71595 "REC GBS Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; "Source Line No."; Integer) { }
        field(10; "Group Code"; Code[20])
        {
            FieldClass = FlowField;
            CalcFormula = lookup("REC GBS Source"."Group Code" where("Line No." = field("Source Line No.")));
            Editable = false;
        }
        field(11; "Group Text"; Text[20])
        {
            FieldClass = FlowField;
            CalcFormula = lookup("REC GBS Source"."Group Text" where("Line No." = field("Source Line No.")));
            Editable = false;
        }
        field(12; "Group No."; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = lookup("REC GBS Source"."Group No." where("Line No." = field("Source Line No.")));
            Editable = false;
        }
        field(13; "Group Amount"; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = lookup("REC GBS Source"."Group Amount" where("Line No." = field("Source Line No.")));
            Editable = false;
        }
        field(14; "Group Flag"; Boolean)
        {
            FieldClass = FlowField;
            CalcFormula = lookup("REC GBS Source"."Group Flag" where("Line No." = field("Source Line No.")));
            Editable = false;
        }
        field(15; "Group Date"; Date)
        {
            FieldClass = FlowField;
            CalcFormula = lookup("REC GBS Source"."Group Date" where("Line No." = field("Source Line No.")));
            Editable = false;
        }
        field(16; "Group Time"; DateTime)
        {
            FieldClass = FlowField;
            CalcFormula = lookup("REC GBS Source"."Group Time" where("Line No." = field("Source Line No.")));
            Editable = false;
        }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 71596 "REC GBS Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Initialize()
    var
        S: Record "REC GBS Source";
        L: Record "REC GBS Line";
    begin
        S.DeleteAll();
        L.DeleteAll();
        AddRow(1, 'G2', 2);
        AddRow(2, '10', 10);
        AddRow(3, 'G2', 2);
        AddRow(4, '', 0);
        AddRow(5, 'G10', 30);
        AddRow(6, '9', 9);
        AddRow(7, 'G2', 2);
    end;

    local procedure AddRow(Id: Integer; Group: Text[20]; GroupNo: Integer)
    var
        S: Record "REC GBS Source";
        L: Record "REC GBS Line";
    begin
        S."Line No." := Id * 10;
        S."Group Code" := Group;
        S."Group Text" := Group;
        S."Group No." := GroupNo;
        S."Group Amount" := GroupNo + 0.5;
        S."Group Flag" := GroupNo > 9;
        S."Group Date" := DMY2Date(1, 1, 2026) + GroupNo;
        S."Group Time" := CreateDateTime(S."Group Date", 120000T);
        S.Insert();
        L.Id := Id;
        L."Source Line No." := Id * 10;
        L.Insert();
    end;

    // FieldNo 10 is the Code lookup, 11 the Text lookup, 12 the Integer lookup.
    local procedure KeyByGetTable(var Ref: RecordRef; FieldNo: Integer; Filtered: Boolean)
    var
        L: Record "REC GBS Line";
    begin
        case FieldNo of
            10:
                begin
                    L.SetCurrentKey("Group Code");
                    if Filtered then
                        L.SetRange("Group Code", 'G2');
                end;
            11:
                begin
                    L.SetCurrentKey("Group Text");
                    if Filtered then
                        L.SetRange("Group Text", 'G2');
                end;
            12:
                begin
                    L.SetCurrentKey("Group No.");
                    if Filtered then
                        L.SetRange("Group No.", 2);
                end;
        end;
        Ref.GetTable(L);
    end;

    local procedure KeyBySetView(var Ref: RecordRef; FieldNo: Integer; Filtered: Boolean)
    var
        Name: Text;
        Wanted: Text;
    begin
        Ref.Open(Database::"REC GBS Line");
        Name := Ref.Field(FieldNo).Name();
        Wanted := 'G2';
        if FieldNo = 12 then
            Wanted := '2';
        if Filtered then
            Ref.SetView('SORTING("' + Name + '") WHERE("' + Name + '"=FILTER(' + Wanted + '))')
        else
            Ref.SetView('SORTING("' + Name + '")');
    end;

    local procedure IdOf(var Ref: RecordRef): Text
    begin
        exit(Format(Ref.Field(1).Value()));
    end;

    local procedure Rest(var Ref: RecordRef; Step: Integer) Result: Text
    begin
        while Ref.Next(Step) <> 0 do
            Result += IdOf(Ref) + ' ';
    end;

    // Reads row 3 by its SystemId and walks on from it, forward and then backward.
    local procedure Walk(var Observer: Codeunit "Probe Observer"; var Ref: RecordRef; FieldNo: Integer)
    var
        Other: Record "REC GBS Line";
        Found: Boolean;
    begin
        Other.Get(3);
        Ref.FindSet();
        Found := Ref.GetBySystemId(Other.SystemId);
        Observer.Observe('read', Format(Found, 0, 9) + ' ' + IdOf(Ref) + ' value=' + Format(Ref.Field(FieldNo).Value(), 0, 9));
        Observer.Observe('next', Rest(Ref, 1));
        Ref.GetBySystemId(Other.SystemId);
        Observer.Observe('previous', Rest(Ref, -1));
    end;

    local procedure ByGetTable(FieldNo: Integer; Filtered: Boolean; ReadText: Text; NextText: Text; PreviousText: Text)
    var
        Observer: Codeunit "Probe Observer";
        Ref: RecordRef;
    begin
        Initialize();
        KeyByGetTable(Ref, FieldNo, Filtered);
        Walk(Observer, Ref, FieldNo);
        Observer.Expect('read', ReadText);
        Observer.Expect('next', NextText);
        Observer.Expect('previous', PreviousText);
        Observer.Verify();
    end;

    local procedure BySetView(FieldNo: Integer; Filtered: Boolean; ReadText: Text; NextText: Text; PreviousText: Text)
    var
        Observer: Codeunit "Probe Observer";
        Ref: RecordRef;
    begin
        Initialize();
        KeyBySetView(Ref, FieldNo, Filtered);
        Walk(Observer, Ref, FieldNo);
        Observer.Expect('read', ReadText);
        Observer.Expect('next', NextText);
        Observer.Expect('previous', PreviousText);
        Observer.Verify();
    end;

    [Test]
    procedure GetBySystemId_RefByGetTable_CodeLookupFiltered()
    begin
        ByGetTable(10, true, 'true 3 value=G2', '7 ', '1 ');
    end;

    [Test]
    procedure GetBySystemId_RefByGetTable_CodeLookup()
    begin
        ByGetTable(10, false, 'true 3 value=G2', '7 ', '1 5 6 2 4 ');
    end;

    [Test]
    procedure GetBySystemId_RefBySetView_CodeLookupFiltered()
    begin
        BySetView(10, true, 'true 3 value=G2', '7 ', '1 ');
    end;

    [Test]
    procedure GetBySystemId_RefBySetView_CodeLookup()
    begin
        BySetView(10, false, 'true 3 value=G2', '7 ', '1 5 6 2 4 ');
    end;

    [Test]
    procedure GetBySystemId_RefByGetTable_TextLookup()
    begin
        ByGetTable(11, false, 'true 3 value=G2', '7 ', '1 5 6 2 4 ');
    end;

    [Test]
    procedure GetBySystemId_RefBySetView_TextLookup()
    begin
        BySetView(11, false, 'true 3 value=G2', '7 ', '1 5 6 2 4 ');
    end;

    [Test]
    procedure GetBySystemId_RefByGetTable_TextLookupFiltered()
    begin
        ByGetTable(11, true, 'true 3 value=G2', '7 ', '1 ');
    end;

    [Test]
    procedure GetBySystemId_RefByGetTable_IntegerLookup()
    begin
        ByGetTable(12, false, 'true 3 value=2', '7 6 2 5 ', '1 4 ');
    end;

    [Test]
    procedure GetBySystemId_RefBySetView_IntegerLookup()
    begin
        BySetView(12, false, 'true 3 value=2', '7 6 2 5 ', '1 4 ');
    end;

    [Test]
    procedure GetBySystemId_RefByGetTable_IntegerLookupFiltered()
    begin
        ByGetTable(12, true, 'true 3 value=2', '7 ', '1 ');
    end;

    [Test]
    procedure GetBySystemId_RefBySetView_DecimalLookup()
    begin
        BySetView(13, false, 'true 3 value=2.5', '7 6 2 5 ', '1 4 ');
    end;

    [Test]
    procedure GetBySystemId_RefBySetView_BooleanLookup()
    begin
        BySetView(14, false, 'true 3 value=false', '4 6 7 2 5 ', '1 ');
    end;

    [Test]
    procedure GetBySystemId_RefBySetView_DateLookup()
    begin
        BySetView(15, false, 'true 3 value=2026-01-03', '7 6 2 5 ', '1 4 ');
    end;

    [Test]
    procedure GetBySystemId_RefBySetView_DateTimeLookup()
    begin
        BySetView(16, false, 'true 3 value=2026-01-03T12:00:00Z', '7 6 2 5 ', '1 4 ');
    end;
}
