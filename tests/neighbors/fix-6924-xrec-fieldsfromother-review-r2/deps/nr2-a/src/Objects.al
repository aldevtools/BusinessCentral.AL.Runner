// Neighbor objects of runner PR 10478 review round 2: the table of the probe "LT XWR Tests" (corpus PR, al-runner issue 6924) with three
// more writers (PF, OS, SA), the same table once more for the row with an OnModify trigger, and the log.

table 52150 "XA NR2 Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Kind; Code[20])
        {
            trigger OnValidate()
            var
                TmpT: Record "XA NR2 Line" temporary;
                TmpN: Record "XA NR2 Line";
                RecRef: RecordRef;
            begin
                case Kind of
                    'T':
                        begin
                            TmpT := Rec;
                            TmpT."No." := 'NO-' + Kind;
                            TmpT.Extra := 'EXTRA';
                            Rec := TmpT;
                        end;
                    'V':
                        AssignFromVariant();
                    'F':
                        begin
                            TmpN := Rec;
                            TmpN."No." := 'NO-' + Kind;
                            TmpN.Extra := 'EXTRA';
                            Rec.TransferFields(TmpN);
                        end;
                    'PF':
                        TransferInProcedure();
                    'OS':
                        begin
                            RecRef.GetTable(Rec);
                            RecRef.Field(FieldNo("No.")).Value := 'NO-OS';
                            RecRef.Field(FieldNo(Extra)).Value := 'EXTRA';
                            RecRef.SetTable(Rec);
                        end;
                    'S', 'SA':
                        ; // the subscriber writes Rec in OnAfterValidateEvent
                    else begin
                        TmpN := Rec;
                        TmpN."No." := 'NO-' + Kind;
                        TmpN.Extra := 'EXTRA';
                        Rec := TmpN;
                    end;
                end;
            end;
        }
        field(3; Plain; Code[20])
        {
            trigger OnValidate()
            begin
                "No." := 'NO-' + Plain;
                Extra := 'EXTRA';
            end;
        }
        field(4; "No."; Code[20]) { }
        field(5; Description; Text[50]) { }
        field(6; Extra; Text[30]) { }
        field(7; Aux; Code[20])
        {
            trigger OnValidate()
            var
                Log: Codeunit "XA NR2 Log";
            begin
                Log.Add('A.V r=' + Format("Entry No.") + '|' + Kind + '|' + Plain + '|' + "No." + '|' + Description + '|' + Extra + '|' + Aux +
                    ' x=' + Format(xRec."Entry No.") + '|' + xRec.Kind + '|' + xRec.Plain + '|' + xRec."No." + '|' + xRec.Description + '|' + xRec.Extra + '|' + xRec.Aux);
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    procedure ReadX(): Text
    begin
        exit(Format(xRec."Entry No.") + '|' + xRec.Kind + '|' + xRec.Plain + '|' + xRec."No." + '|' + xRec.Description + '|' + xRec.Extra + '|' + xRec.Aux);
    end;

    local procedure AssignFromVariant()
    var
        TmpN: Record "XA NR2 Line";
        V: Variant;
    begin
        TmpN := Rec;
        TmpN."No." := 'NO-V';
        TmpN.Extra := 'EXTRA';
        V := TmpN;
        Rec := V;
    end;

    local procedure TransferInProcedure()
    var
        TmpN: Record "XA NR2 Line";
    begin
        TmpN := Rec;
        TmpN."No." := 'NO-PF';
        TmpN.Extra := 'EXTRA';
        Rec.TransferFields(TmpN);
    end;
}

codeunit 52152 "XA NR2 Line Sub"
{
    [EventSubscriber(ObjectType::Table, Database::"XA NR2 Line", 'OnAfterValidateEvent', 'Kind', false, false)]
    local procedure OnAfterValidateKind(var Rec: Record "XA NR2 Line"; var xRec: Record "XA NR2 Line"; CurrFieldNo: Integer)
    var
        Tmp: Record "XA NR2 Line";
        RecRef: RecordRef;
    begin
        case Rec.Kind of
            'S':
                begin
                    RecRef.GetTable(Rec);
                    RecRef.Field(Rec.FieldNo("No.")).Value := 'NO-S';
                    RecRef.Field(Rec.FieldNo(Extra)).Value := 'EXTRA';
                    RecRef.SetTable(Rec);
                end;
            'SA':
                begin
                    Tmp := Rec;
                    Tmp."No." := 'NO-SA';
                    Tmp.Extra := 'EXTRA';
                    Rec := Tmp;
                end;
        end;
    end;
}

table 52153 "XA NR2 Line M"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Kind; Code[20])
        {
            trigger OnValidate()
            var
                TmpT: Record "XA NR2 Line M" temporary;
                TmpN: Record "XA NR2 Line M";
                RecRef: RecordRef;
            begin
                case Kind of
                    'T':
                        begin
                            TmpT := Rec;
                            TmpT."No." := 'NO-' + Kind;
                            TmpT.Extra := 'EXTRA';
                            Rec := TmpT;
                        end;
                    'V':
                        AssignFromVariant();
                    'F':
                        begin
                            TmpN := Rec;
                            TmpN."No." := 'NO-' + Kind;
                            TmpN.Extra := 'EXTRA';
                            Rec.TransferFields(TmpN);
                        end;
                    'PF':
                        TransferInProcedure();
                    'OS':
                        begin
                            RecRef.GetTable(Rec);
                            RecRef.Field(FieldNo("No.")).Value := 'NO-OS';
                            RecRef.Field(FieldNo(Extra)).Value := 'EXTRA';
                            RecRef.SetTable(Rec);
                        end;
                    'S', 'SA':
                        ; // the subscriber writes Rec in OnAfterValidateEvent
                    else begin
                        TmpN := Rec;
                        TmpN."No." := 'NO-' + Kind;
                        TmpN.Extra := 'EXTRA';
                        Rec := TmpN;
                    end;
                end;
            end;
        }
        field(3; Plain; Code[20])
        {
            trigger OnValidate()
            begin
                "No." := 'NO-' + Plain;
                Extra := 'EXTRA';
            end;
        }
        field(4; "No."; Code[20]) { }
        field(5; Description; Text[50]) { }
        field(6; Extra; Text[30]) { }
        field(7; Aux; Code[20])
        {
            trigger OnValidate()
            var
                Log: Codeunit "XA NR2 Log";
            begin
                Log.Add('A.V r=' + Format("Entry No.") + '|' + Kind + '|' + Plain + '|' + "No." + '|' + Description + '|' + Extra + '|' + Aux +
                    ' x=' + Format(xRec."Entry No.") + '|' + xRec.Kind + '|' + xRec.Plain + '|' + xRec."No." + '|' + xRec.Description + '|' + xRec.Extra + '|' + xRec.Aux);
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    procedure ReadX(): Text
    begin
        exit(Format(xRec."Entry No.") + '|' + xRec.Kind + '|' + xRec.Plain + '|' + xRec."No." + '|' + xRec.Description + '|' + xRec.Extra + '|' + xRec.Aux);
    end;

    local procedure AssignFromVariant()
    var
        TmpN: Record "XA NR2 Line M";
        V: Variant;
    begin
        TmpN := Rec;
        TmpN."No." := 'NO-V';
        TmpN.Extra := 'EXTRA';
        V := TmpN;
        Rec := V;
    end;

    local procedure TransferInProcedure()
    var
        TmpN: Record "XA NR2 Line M";
    begin
        TmpN := Rec;
        TmpN."No." := 'NO-PF';
        TmpN.Extra := 'EXTRA';
        Rec.TransferFields(TmpN);
    end;
}

codeunit 52154 "XA NR2 Line M Sub"
{
    [EventSubscriber(ObjectType::Table, Database::"XA NR2 Line M", 'OnAfterValidateEvent', 'Kind', false, false)]
    local procedure OnAfterValidateKind(var Rec: Record "XA NR2 Line M"; var xRec: Record "XA NR2 Line M"; CurrFieldNo: Integer)
    var
        Tmp: Record "XA NR2 Line M";
        RecRef: RecordRef;
    begin
        case Rec.Kind of
            'S':
                begin
                    RecRef.GetTable(Rec);
                    RecRef.Field(Rec.FieldNo("No.")).Value := 'NO-S';
                    RecRef.Field(Rec.FieldNo(Extra)).Value := 'EXTRA';
                    RecRef.SetTable(Rec);
                end;
            'SA':
                begin
                    Tmp := Rec;
                    Tmp."No." := 'NO-SA';
                    Tmp.Extra := 'EXTRA';
                    Rec := Tmp;
                end;
        end;
    end;
}

codeunit 52151 "XA NR2 Log"
{
    SingleInstance = true;

    var
        Lines: List of [Text];
        CurrentMode: Text;

    procedure Add(Line: Text)
    begin
        Lines.Add(Line);
    end;

    procedure All(): Text
    var
        Line: Text;
        Got: Text;
    begin
        foreach Line in Lines do
            Got += Line + ' ; ';
        exit(Got);
    end;

    procedure Reset()
    begin
        Clear(Lines);
    end;

    procedure SetMode(NewMode: Text)
    begin
        CurrentMode := NewMode;
    end;

    procedure Mode(): Text
    begin
        exit(CurrentMode);
    end;
}
