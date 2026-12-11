// Neighbor objects of XApp A: the table, log and subscriber of the probe of corpus PR 1949 with own ids, and the neighbor writers.
table 52100 "XA XIF Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Kind; Code[20])
        {
            trigger OnValidate()
            var
                TmpT: Record "XA XIF Line" temporary;
                TmpN: Record "XA XIF Line";
                Other: Record "XA NFO Other";
                V: Variant;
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
                    'S', 'S2', 'ST':
                        ; // codeunit "XA XIF SetTable Sub" writes Rec in OnAfterValidateEvent
                    'VT':
                        begin
                            TmpT := Rec;
                            TmpT."No." := 'NO-VT';
                            V := TmpT;
                            Rec := V;
                        end;
                    'F0':
                        begin
                            TmpN := Rec;
                            TmpN."No." := 'NO-F0';
                            Rec.TransferFields(TmpN, false);
                        end;
                    'FO':
                        begin
                            Other."Entry No." := "Entry No.";
                            Other."No." := 'NO-FO';
                            Rec.TransferFields(Other);
                        end;
                    'FT':
                        begin
                            TmpT := Rec;
                            TmpT."No." := 'NO-FT';
                            Rec.TransferFields(TmpT);
                        end;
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
        field(7; Outer; Code[20])
        {
            trigger OnValidate()
            begin
                Validate(Kind, Outer);
            end;
        }
        field(5; Description; Text[50]) { }
        field(6; Extra; Text[30]) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    local procedure AssignFromVariant()
    var
        TmpN: Record "XA XIF Line";
        V: Variant;
    begin
        TmpN := Rec;
        TmpN."No." := 'NO-V';
        TmpN.Extra := 'EXTRA';
        V := TmpN;
        Rec := V;
    end;
}

codeunit 52101 "XA XIF Log"
{
    SingleInstance = true;

    var
        Lines: List of [Text];

    procedure Add(Line: Text)
    begin
        Lines.Add(Line);
    end;

    procedure Count(): Integer
    begin
        exit(Lines.Count());
    end;

    procedure Line(Index: Integer): Text
    begin
        exit(Lines.Get(Index));
    end;

    procedure Reset()
    begin
        Clear(Lines);
    end;
}

codeunit 52102 "XA XIF SetTable Sub"
{
    [EventSubscriber(ObjectType::Table, Database::"XA XIF Line", 'OnAfterValidateEvent', 'Kind', false, false)]
    local procedure OnAfterValidateKind(var Rec: Record "XA XIF Line"; var xRec: Record "XA XIF Line"; CurrFieldNo: Integer)
    var
        Tmp: Record "XA XIF Line" temporary;
        RecRef: RecordRef;
    begin
        case Rec.Kind of
            'S':
                ;
            'S2':
                begin
                    RecRef.GetTable(Rec);
                    RecRef.SetTable(Rec, false);
                    exit;
                end;
            'ST':
                begin
                    Tmp := Rec;
                    RecRef.GetTable(Tmp);
                    RecRef.SetTable(Rec);
                    exit;
                end;
            else
                exit;
        end;
        RecRef.GetTable(Rec);
        RecRef.Field(Rec.FieldNo("No.")).Value := 'NO-S';
        RecRef.Field(Rec.FieldNo(Extra)).Value := 'EXTRA';
        RecRef.SetTable(Rec);
    end;
}

table 52103 "XA NFO Other"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(4; "No."; Code[20]) { }
        field(5; Description; Text[50]) { }
        field(6; Extra; Text[30]) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

table 52104 "XA NFO Line2"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Kind; Code[20])
        {
            trigger OnValidate()
            var
                TmpN: Record "XA NFO Line2";
            begin
                TmpN := Rec;
                TmpN."No." := 'NO-' + Kind;
                Rec := TmpN;
            end;
        }
        field(4; "No."; Code[20]) { }
        field(5; Description; Text[50]) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

table 52105 "XA NFO Line3"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Kind; Code[20])
        {
            trigger OnValidate()
            var
                TmpN: Record "XA NFO Line3";
            begin
                TmpN := Rec;
                TmpN."No." := 'NO-' + Kind;
                Rec := TmpN;
            end;
        }
        field(4; "No."; Code[20]) { }
        field(5; Description; Text[50]) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "XA XIF Log";
    begin
        Log.Add('A.I');
        if xRec.Description <> '' then
            Log.Add('A.I read');
    end;

    trigger OnDelete()
    var
        Log: Codeunit "XA XIF Log";
    begin
        Log.Add('A.D');
        if xRec.Description <> '' then
            Log.Add('A.D read');
    end;
}

table 52106 "XA NFO Line4"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Kind; Code[20])
        {
            trigger OnValidate()
            var
                TmpN: Record "XA NFO Line4";
            begin
                TmpN := Rec;
                TmpN."No." := 'NO-' + Kind;
                Rec := TmpN;
            end;
        }
        field(4; "No."; Code[20]) { }
        field(5; Description; Text[50]) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

tableextension 52107 "XA NFO Line4 Ext" extends "XA NFO Line4"
{
    trigger OnInsert()
    var
        Log: Codeunit "XA XIF Log";
    begin
        Log.Add('B.I r=' + Format("Entry No.") + '|' + Kind + '|' + "No." + '|' + Description + ' x=' + Format(xRec."Entry No.") + '|' + xRec.Kind + '|' + xRec."No." + '|' + xRec.Description);
    end;

    trigger OnDelete()
    var
        Log: Codeunit "XA XIF Log";
    begin
        Log.Add('B.D r=' + Format("Entry No.") + '|' + Kind + '|' + "No." + '|' + Description + ' x=' + Format(xRec."Entry No.") + '|' + xRec.Kind + '|' + xRec."No." + '|' + xRec.Description);
    end;
}
