table 58300 "ASS Row"
{
    DataClassification = SystemMetadata;
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { Clustered = true; } }
}

// Install code that writes ASS Row and is then refused: `Evaluate` of `1D` into a Date is not pinned.
codeunit 58300 "ASS Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Row: Record "ASS Row";
        D: Date;
    begin
        Row.Code := 'INST';
        Row.Insert();
        Evaluate(D, '1D');
    end;
}

codeunit 58301 "ASS Single"
{
    SingleInstance = true;

    var
        Value: Text;

    procedure Set(NewValue: Text)
    begin
        Value := NewValue;
    end;

    procedure Get(): Text
    begin
        exit(Value);
    end;
}
