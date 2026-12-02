table 50400 "Repro XRec Line"
{
    DataClassification = CustomerContent;
    InherentPermissions = RIMD;
    InherentEntitlements = RIMD;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; "No."; Code[20])
        {
            trigger OnValidate()
            var
                TempLine: Record "Repro XRec Line" temporary;
            begin
                case "Trigger Mode" of
                    1:
                        begin
                            TempLine := Rec;
                            Init();
                            "No." := TempLine."No.";
                            Route := TempLine.Route;
                            "Trigger Mode" := TempLine."Trigger Mode";
                        end;
                    2:
                        Validate(Qty, 1);
                end;
                "Profile Code" := 'NEW';
            end;
        }
        field(3; "Profile Code"; Code[20]) { }
        field(4; Route; Integer) { }
        field(5; "Seen xRec Profile"; Code[20]) { }
        field(6; "Proc Ran"; Boolean) { }
        field(7; "Trigger Mode"; Integer) { }
        field(8; Qty; Decimal)
        {
            trigger OnValidate()
            begin
                "Qty Validated" := true;
            end;
        }
        field(9; "Qty Validated"; Boolean) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    procedure OwnProc()
    begin
        "Proc Ran" := true;
        "Seen xRec Profile" := xRec."Profile Code";
    end;
}
