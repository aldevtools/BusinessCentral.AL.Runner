table 50100 "SVM Row"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; "Customer No."; Code[20]) { }
        field(3; Amount; Integer) { }
        field(4; Region; Code[10]) { Caption = 'Area'; }
        field(5; Note; Text[250]) { }
        field(6; "Unit Cost (LCY)"; Decimal) { }
        field(7; Status; Option) { OptionMembers = Open,Released; }
        field(8; "Posted On"; Date) { }
        field(9; Price; Decimal) { }
        field(10; Open; Boolean) { }
        field(11; Name; Text[30]) { }
        field(12; Qty; Integer) { FieldClass = FlowField; CalcFormula = count("SVM Row" where("Customer No." = field("Customer No."))); }
        field(13; "Row Filter"; Code[20]) { FieldClass = FlowFilter; }
    }
    keys
    {
        key(PK; "Code") { Clustered = true; }
        key(ByCustomer; "Customer No.") { }
    }
}
tableextension 50101 "SVM Row Ext" extends "SVM Row"
{
    fields { field(50101; "Ext Value"; Code[20]) { } }
}
table 50102 "SVM Temp Row"
{
    TableType = Temporary;
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; "Customer No."; Code[20]) { }
        field(3; Amount; Integer) { }
        field(4; Region; Code[10]) { Caption = 'Area'; }
    }
    keys { key(PK; "Code") { Clustered = true; } key(ByCustomer; "Customer No.") { } }
}
codeunit 50103 "SVM Run"
{
    TableNo = "SVM Row";
    trigger OnRun()
    begin
        Rec.SetView(Rec.Note);
    end;
}
codeunit 50104 "SVM Run Ref"
{
    TableNo = "SVM Row";
    trigger OnRun()
    var
        Ref: RecordRef;
    begin
        Ref.GetTable(Rec);
        Ref.SetView(Rec.Note);
    end;
}
page 50105 "SVM Page"
{
    SourceTable = "SVM Row";
    layout { area(Content) { repeater(R) { field(C; Rec.Code) { ApplicationArea = All; } } } }
    actions
    {
        area(Processing)
        {
            action(Go)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Row: Record "SVM Row";
                    Keep: Codeunit "SVM Keep";
                begin
                    Row.SetView(Keep.Get());
                end;
            }
        }
    }
}
codeunit 50106 "SVM Keep"
{
    SingleInstance = true;
    var
        View: Text;

    procedure Put(V: Text)
    begin
        View := V;
    end;

    procedure Get(): Text
    begin
        exit(View);
    end;
}
codeunit 50107 "SVM Helper"
{
    procedure Seed(var Rec: Record "SVM Row")
    begin
        Rec.Reset();
        Rec.DeleteAll();
        Add(Rec, 'A', 'C1', 1, 'N');
        Add(Rec, 'B', 'C2', 2, 'S');
        Add(Rec, 'C', 'C1', 0, 'N');
        Add(Rec, 'D', 'C1', 4, 'S');
        Rec.SetRange("Customer No.", 'C2');
    end;

    local procedure Add(var Rec: Record "SVM Row"; C: Code[20]; No: Code[20]; Amt: Integer; Reg: Code[10])
    begin
        Rec.Init();
        Rec.Code := C;
        Rec."Customer No." := No;
        Rec.Amount := Amt;
        Rec.Region := Reg;
        Rec.Insert();
    end;

    procedure SeedRef(var Ref: RecordRef)
    var
        Rec: Record "SVM Row";
    begin
        Seed(Rec);
        Rec.Reset();
        Rec.FindSet();
        repeat
            Ref.Init();
            Ref.Field(1).Value := Rec.Code;
            Ref.Field(2).Value := Rec."Customer No.";
            Ref.Field(3).Value := Rec.Amount;
            Ref.Field(4).Value := Rec.Region;
            Ref.Insert();
        until Rec.Next() = 0;
        Ref.Field(2).SetRange('C2');
    end;

    procedure SeedT(var Rec: Record "SVM Temp Row")
    var
        I: Integer;
    begin
        for I := 1 to 4 do begin
            Rec.Init();
            Rec.Code := CopyStr('ABCD', I, 1);
            Rec."Customer No." := 'C' + Format(1 + (I mod 2));
            Rec.Amount := I;
            Rec.Insert();
        end;
        Rec.SetRange("Customer No.", 'C2');
    end;

    procedure Obs(var Rec: Record "SVM Row"): Text
    var
        R: Text;
    begin
        R := Rec.GetView() + '|' + Rec.GetFilters() + '|' + Format(Rec.Count());
        if Rec.FindFirst() then
            R += Rec.Code;
        exit(R);
    end;

    procedure ObsRef(var Ref: RecordRef): Text
    var
        R: Text;
    begin
        R := Ref.GetView() + '|' + Ref.GetFilters() + '|' + Format(Ref.Count());
        if Ref.FindFirst() then
            R += Format(Ref.Field(1).Value);
        exit(R);
    end;

    [TryFunction]
    procedure TrySet(var Rec: Record "SVM Row"; V: Text)
    begin
        Rec.SetView(V);
    end;

    [TryFunction]
    procedure TrySetRef(var Ref: RecordRef; V: Text)
    begin
        Ref.SetView(V);
    end;

    [TryFunction]
    procedure TryRun(var Rec: Record "SVM Row")
    begin
        Codeunit.Run(Codeunit::"SVM Run", Rec);
    end;

    [TryFunction]
    procedure TryGo(var P: TestPage "SVM Page")
    begin
        P.Go.Invoke();
    end;

    procedure TryFind(var Rec: Record "SVM Row"): Text
    begin
        exit(Format(Rec.Find()) + Rec.Code);
    end;

    procedure Is(Actual: Text; Expected: Text)
    begin
        Actual := DelChr(Actual, '=', Chr());
        if Actual <> Expected then
            Error('Expected [%1], got [%2]', Expected, Actual);
    end;

    local procedure Chr() R: Text
    var
        C: Char;
    begin
        C := 13;
        R := Format(C);
        C := 10;
        R += Format(C);
    end;

    procedure Err(Ok: Boolean): Text
    begin
        if Ok then
            exit('');
        exit(GetLastErrorCode() + GetLastErrorText());
    end;

    procedure Keep(V: Text)
    var
        K: Codeunit "SVM Keep";
    begin
        K.Put(V);
    end;
}
