table 50102 "LVF Row"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Info; Text[30]) { }
        field(3; Amt; Integer) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 50103 "LVF Filter Groups"
{
    Subtype = Test;

    [Test]
    procedure SetRange_Group255()
    var
        R: Record "LVF Row";
    begin
        Init();
        R.FilterGroup(255);
        R.SetRange("No.", 'A');
        Check(State(R), 'group 255, rows 1, filters [No.: A]');
    end;

    [Test]
    procedure SetRange_Group256()
    var
        R: Record "LVF Row";
    begin
        Init();
        R.FilterGroup(256);
        R.SetRange("No.", 'A');
        Check(State(R), 'group 256, rows 3, filters []');
    end;

    [Test]
    procedure SetRange_Group300()
    var
        R: Record "LVF Row";
    begin
        Init();
        R.FilterGroup(300);
        R.SetRange("No.", 'A');
        Check(State(R), 'group 300, rows 3, filters []');
    end;

    [Test]
    procedure SetRange_GroupMinus2()
    var
        R: Record "LVF Row";
    begin
        Init();
        R.FilterGroup(-2);
        R.SetRange("No.", 'A');
        Check(State(R), 'group -2, rows 1, filters [No.: A]');
    end;

    [Test]
    procedure SetFilter_Group256()
    var
        R: Record "LVF Row";
    begin
        Init();
        R.FilterGroup(256);
        R.SetFilter("No.", 'A|B');
        Check(State(R), 'group 256, rows 3, filters []');
    end;

    [Test]
    procedure SetView_Group256()
    var
        R: Record "LVF Row";
    begin
        Init();
        R.FilterGroup(256);
        R.SetView('where("No."=filter(A))');
        Check(State(R), 'group 256, rows 3, filters []');
    end;

    [Test]
    procedure SetRecFilter_Group256()
    var
        R: Record "LVF Row";
    begin
        Init();
        R.Get('A');
        R.FilterGroup(256);
        R.SetRecFilter();
        Check(State(R), 'group 256, rows 3, filters []');
    end;

    [Test]
    procedure SetRange_Group256_KeepsGroup0()
    var
        R: Record "LVF Row";
    begin
        Init();
        R.SetRange(Info, 'i');
        R.FilterGroup(256);
        R.SetRange("No.", 'A');
        Check(State(R), 'group 256, rows 2, filters []');
    end;

    [Test]
    procedure SetRange_Group256_Temporary()
    var
        T: Record "LVF Row" temporary;
    begin
        Init();
        T."No." := 'A';
        T.Insert();
        T."No." := 'B';
        T.Insert();
        T.FilterGroup(256);
        T.SetRange("No.", 'A');
        Check(State(T), 'group 256, rows 2, filters []');
    end;

    [Test]
    procedure FieldRef_SetRange_Group256()
    var
        Ref: RecordRef;
        Field: FieldRef;
    begin
        Init();
        Ref.Open(Database::"LVF Row");
        Ref.FilterGroup(256);
        Field := Ref.Field(1);
        Field.SetRange('A');
        Check(Format(Ref.Count()) + Field.GetFilter(), '3');
    end;

    [Test]
    procedure DeleteAll_Group256()
    var
        R: Record "LVF Row";
    begin
        Init();
        R.FilterGroup(256);
        R.SetRange("No.", 'A');
        R.DeleteAll();
        R.FilterGroup(0);
        Check(Format(R.Count()), '0');
    end;

    [Test]
    procedure ModifyAll_Group256()
    var
        R: Record "LVF Row";
    begin
        Init();
        R.FilterGroup(256);
        R.SetRange("No.", 'A');
        R.ModifyAll(Info, 'z');
        R.FilterGroup(0);
        R.SetRange(Info, 'z');
        Check(Format(R.Count()), '3');
    end;

    [Test]
    procedure CopyFilters_Group256_IntoGroup0()
    var
        R, R2: Record "LVF Row";
    begin
        Init();
        R.FilterGroup(256);
        R.SetRange(Info, 'i');
        R2.CopyFilters(R);
        Check(State(R2), 'group 256, rows 3, filters []');
    end;

    local procedure State(var P: Record "LVF Row"): Text
    begin
        exit('group ' + Format(P.FilterGroup()) + ', rows ' + Format(P.Count()) + ', filters [' + P.GetFilters() + ']');
    end;

    local procedure Init()
    begin
        Add('A', 'i');
        Add('B', 'i');
        Add('C', 'k');
    end;

    local procedure Add(No: Code[20]; Info: Text[30])
    var
        P: Record "LVF Row";
    begin
        P."No." := No;
        P.Info := Info;
        P.Insert();
    end;

    local procedure Check(Got: Text; Expected: Text)
    begin
        if Got <> Expected then
            Error('got %1, expected %2', Got, Expected);
    end;
}
